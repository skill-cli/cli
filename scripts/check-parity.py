#!/usr/bin/env python3
"""Compare shared skill operations with a Facet executable."""

import argparse
import json
import re
from pathlib import Path
import shutil
import subprocess
import tempfile

PACKAGE = Path(__file__).resolve().parents[1]
STATE_FILES = ("facet.yaml", "facet.lock")


def execute(command, directory, environment=None):
    result = subprocess.run(
        [str(value) for value in command], cwd=directory, env=environment,
        stdin=subprocess.DEVNULL, capture_output=True, text=True,
    )
    return result


def run(command, directory, environment=None):
    result = execute(command, directory, environment)
    result.check_returncode()
    return result.stdout


def environment(root):
    for name in ("home", "project", "tmp"):
        (root / name).mkdir(parents=True)
    return {
        "HOME": str(root / "home"), "TMPDIR": str(root / "tmp"),
        "PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "LC_ALL": "C", "TERM": "dumb",
        "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null",
        "GIT_TERMINAL_PROMPT": "0", "GIT_CONFIG_COUNT": "2",
        "GIT_CONFIG_KEY_0": "gc.auto", "GIT_CONFIG_VALUE_0": "0",
        "GIT_CONFIG_KEY_1": "maintenance.auto", "GIT_CONFIG_VALUE_1": "false",
    }


def write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content)


def skill(source, name, body):
    write(source / "skills" / name / "SKILL.md",
          f"---\nname: {name}\ndescription: Parity fixture\n---\n\n{body}\n")


def rules(source, body):
    write(source / "instructions/rules.md",
          f"---\ndescription: Parity fixture\n---\n\n# Rules\n\n{body}\n")


def scenario(root, scope, mode, skill_command, facet_command):
    roots = [root / "skill", root / "facet"]
    environments = [environment(client) for client in roots]
    source = root / "source"
    source.mkdir()

    def git(*arguments):
        return run(["/usr/bin/git", *arguments], source, environments[0]).strip()

    def commit():
        git("add", ".")
        git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
            "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null",
            "commit", "-m", "fixture")

    def command(index, arguments, skills=False):
        prefix = skill_command if index == 0 else facet_command
        group = ["skill"] if index == 1 and skills else []
        scope_arguments = [] if arguments[0] == "init" else ["--scope", scope]
        return execute([*prefix, *group, *arguments, *scope_arguments],
                       roots[index] / "project", environments[index])

    def normalize(value, index):
        value = value.replace(str(roots[index]), "/client")
        if index == 1:
            value = value.replace("facet skill", "skill")
            for suffix in (" --help", " doctor"):
                value = value.replace("facet" + suffix, "skill" + suffix)
        return value

    def both(arguments, skills=False, report=False, status=0):
        results = [command(index, arguments, skills) for index in range(2)]
        assert all(result.returncode == status for result in results), (
            arguments, [(result.returncode, result.stderr) for result in results])
        errors = [normalize(result.stderr, index) for index, result in enumerate(results)]
        assert errors[0] == errors[1], (arguments, errors)
        results = [result.stdout for result in results]
        if report:
            results = [json.loads(value) for value in results]
            if arguments[0] == "install":
                assert results[1].pop("components") == []
                instructions = results[1].pop("instructions")
                assert not instructions["changed"], instructions
            results = [json.dumps(value, sort_keys=True) for value in results]
        elif arguments[0] == "install":
            # Top-level facet install also reports its separate instruction operation.
            suffix = "No locked instruction targets to restore.\n"
            assert results[1].endswith(suffix), results[1]
            results[1] = results[1][:-len(suffix)]
        normalized = [normalize(value, index) for index, value in enumerate(results)]
        assert normalized[0] == normalized[1], (arguments, normalized)
        return json.loads(results[0]) if report else results[0]

    state_directories = [
        client / ("home/.config/kagome" if scope == "user" else "project")
        for client in roots
    ]

    def state():
        snapshots = []
        for directory in state_directories:
            snapshots.append({name: (directory / name).read_bytes()
                              if (directory / name).exists() else None
                              for name in STATE_FILES})
        assert snapshots[0] == snapshots[1], f"State differs: {scope}/{mode}"
        return snapshots[0]

    git("init", "--initial-branch=main")
    skill(source, "demo", "Original")
    skill(source, "legacy", "Original")
    skill(source, "repinned", "Unchanged")
    write(source / "skills/demo/run.sh", "echo parity\n")
    write(source / "skills/demo/old-empty", "")
    write(source / "skills/demo/controls", "Old\ttext\r\n\x1b[31m\0\n")
    (source / "skills/demo/data.bin").write_bytes(bytes([0, 254]))
    (source / "skills/demo/link").symlink_to("SKILL.md")
    commit()
    both(["init", "local-skill"], skills=True)
    both(["list", str(source)], skills=True)
    both(["add", str(source)], skills=True)
    both(["add", str(source), "--all", "--mode", mode,
          "--branch", "main"], skills=True)
    both(["list", "--json"], skills=True, report=True)
    both(["list"], skills=True)
    state()
    for index in range(2):
        rows = json.loads(command(index, ["list", "--json"], skills=True).stdout)["skills"]
        for row in rows:
            target = Path(row["path"])
            if target.is_symlink():
                target.unlink()
            else:
                shutil.rmtree(target)
    both(["install", "--json"], report=True)
    both(["install"])
    state()
    skill(source, "demo", "Updated")
    skill(source, "new", "Added")
    shutil.rmtree(source / "skills/legacy")
    write(source / "skills/demo/run.sh", "echo parity\n")
    (source / "skills/demo/run.sh").chmod(0o755)
    (source / "skills/demo/old-empty").unlink()
    write(source / "skills/demo/new-empty", "")
    write(source / "skills/demo/controls", "New\ttext\n\x1b[32m\0\n")
    (source / "skills/demo/data.bin").write_bytes(bytes([0, 255]))
    (source / "skills/demo/link").unlink()
    (source / "skills/demo/link").symlink_to("run.sh")
    commit()
    skill(source, "uncommitted", "Ignored")
    both(["update", "--json"], skills=True, report=True)
    preview = both(["update"], skills=True)
    assert preview.count("--- a/demo/SKILL.md\n") == 1, preview
    assert "= repinned  repinned  " in preview, preview
    assert "link demo:" not in preview, preview
    assert "empty file demo/new-empty added\n" in preview, preview
    assert "empty file demo/old-empty removed\n" in preview, preview
    both(["update", "--apply"], skills=True)
    state()
    for arguments in (["update"], ["update", "--apply"],
                      ["update", "demo"], ["update", "demo", "--apply"]):
        assert both(arguments, skills=True) == "No skill changes.\n", arguments
    state()
    both(["list"], skills=True)
    both(["remove", "demo", "--agent", "claude-code"], skills=True)
    state()
    both(["remove", "demo", "new", "repinned"], skills=True)
    state()
    both(["list"], skills=True)
    both(["remove", "missing\nname"], skills=True, status=1)
    both(["update", "--apply", "--json"], skills=True, status=64)
    both(["list", "--unknown\x1b[31m"], skills=True, status=64)
    print(f"PASS {scope}/{mode}: skill stdout, stderr, JSON, and state bytes", flush=True)


def shared_state(root, scope, mode, skill_command, facet_command):
    env = environment(root)
    project = root / "project"
    source = root / "source"
    source.mkdir()
    state = root / ("home/.config/kagome" if scope == "user" else "project")
    target = root / ("home/.codex/AGENTS.md" if scope == "user" else "project/AGENTS.md")

    def git(*args):
        return run(["/usr/bin/git", *args], source, env).strip()

    def commit():
        git("add", ".")
        git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
            "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null",
            "commit", "-m", "fixture")

    def call(client, *args):
        result = execute([*client, *args, "--scope", scope], project, env)
        assert result.returncode == 0, (args, result.returncode, result.stderr)
        return result.stdout

    git("init", "--initial-branch=main")
    rules(source, "Original instructions")
    skill(source, "demo", "Original skill")
    commit()
    call(facet_command, "instruction", "add", str(source), "rules", "--agent", "codex",
         "--branch", "main")
    call(facet_command, "skill", "add", str(source), "demo", "--agent", "codex",
         "--mode", mode, "--branch", "main")
    manifest = state / "facet.yaml"
    text = manifest.read_text()
    text = "# Keep this instruction context\n" + text
    text = "\n".join(line + " # Preserve instruction selection"
                     if "kind" in line and "instructions" in line else line
                     for line in text.split("\n"))
    assert "# Preserve instruction selection" in text
    manifest.write_text(text)

    def instruction_declaration():
        report = json.loads(call(facet_command, "manifest", "inspect", "--json"))
        assert (report["schemaVersion"], report["kind"], report["format"],
                report["manifestVersion"]) == (1, "manifest", "yaml", 1), report
        declaration = report["declaration"]
        components = [item for item in declaration["components"] if item["kind"] == "instructions"]
        sources = {section["source"] for item in components for section in item["sections"]}
        return components, [item for item in declaration["sources"] if item["name"] in sources]

    instruction_meaning = instruction_declaration()
    assert instruction_meaning[0] and instruction_meaning[1]
    instruction_list = json.loads(call(facet_command, "instruction", "list", "--json"))
    assert instruction_list["sections"] and instruction_list["targets"]
    def locked_components(kind):
        ledger = json.loads((state / "facet.lock").read_text())
        return {key: value for key, value in ledger["components"].items()
                if value["kind"] == kind}

    lock = locked_components("instructions")
    assert lock
    deployed = target.read_bytes()
    assert b"Original instructions" in deployed
    skill_before = json.loads(call(skill_command, "list", "--json"))
    skill_lock_before = locked_components("skills")
    assert skill_lock_before and len(skill_before["skills"]) == 1

    def preserved():
        declaration = manifest.read_text()
        assert "# Keep this instruction context" in declaration
        assert "# Preserve instruction selection" in declaration
        assert instruction_declaration() == instruction_meaning
        assert json.loads(call(facet_command, "instruction", "list", "--json")) == instruction_list
        assert locked_components("instructions") == lock
        assert target.read_bytes() == deployed

    skill(source, "demo", "Updated skill")
    commit()
    call(skill_command, "update", "demo", "--apply")
    updated = json.loads(call(skill_command, "list", "--json"))
    assert locked_components("skills") != skill_lock_before
    skill_target = Path(updated["skills"][0]["path"]) / "SKILL.md"
    assert "Updated skill" in skill_target.read_text()
    preserved()
    preserved()
    call(skill_command, "remove", "demo")
    assert not json.loads(call(skill_command, "list", "--json"))["skills"]
    assert not skill_target.exists()
    preserved()
    target.unlink()
    call(facet_command, "install")
    assert target.read_bytes() == deployed
    preserved()
    print(f"PASS {scope}/{mode}: alternating clients preserve actual instruction state", flush=True)


def diagnostic_parity(root, scope, skill_command, facet_command):
    roots = [root / "skill", root / "facet"]
    envs = [environment(client) for client in roots]
    states = [client / ("home/.config/kagome" if scope == "user" else "project")
              for client in roots]
    source = root / "source"
    source.mkdir()
    skill(source, "demo", "Original skill")
    run(["/usr/bin/git", "init", "--initial-branch=main"], source, envs[0])
    run(["/usr/bin/git", "add", "."], source, envs[0])
    run(["/usr/bin/git", "-c", "user.name=Fixture", "-c",
         "user.email=fixture@example.invalid", "-c", "commit.gpgsign=false", "-c",
         "core.hooksPath=/dev/null", "commit", "-m", "fixture"], source, envs[0])
    for index, client in enumerate((skill_command, facet_command)):
        prefix = ["skill"] if index == 1 else []
        arguments = [*prefix, "add", str(source), "demo", "--agent", "codex"]
        result = execute([*client, *arguments, "--scope", scope],
                         roots[index] / "project", envs[index])
        assert result.returncode == 0, (arguments, result.stderr)

    def snapshot(client):
        return {str(path.relative_to(client)): ("link", str(path.readlink())) if path.is_symlink()
                else ("file", path.read_bytes()) for base in (client / "home", client / "project")
                for path in base.rglob("*") if path.is_file() or path.is_symlink()}

    malformed = [
        "components: []\n",
        "version: 2\n",
        "version: 1\nunexpectedField: true\n",
        "version: 1\ncomponents: [\n",
        "version: 1\ndefaultAgents: [codex]\ndefaultAgents: [cursor]\n",
    ]
    commands = [["list", "--json"], ["update", "--apply"]]
    for source in malformed:
        for state in states:
            state.mkdir(parents=True, exist_ok=True)
            (state / "facet.yaml").write_text(source)
        for arguments in commands:
            results = []
            for index, client in enumerate((skill_command, facet_command)):
                before = snapshot(roots[index])
                prefix = ["skill"] if index == 1 else []
                result = execute([*client, *prefix, *arguments, "--scope", scope],
                                 roots[index] / "project", envs[index])
                assert result.returncode == 1 and not result.stdout, (arguments, result.stderr)
                error = result.stderr.replace(str(roots[index]), "/client")
                error = error.replace("facet skill", "skill")
                assert re.search(r"facet\.yaml:\d+:\d+: error \[manifest\.[A-Za-z0-9_.]+\]:", error), error
                assert "Fix the reported facet.yaml diagnostics and retry." in error, error
                after = snapshot(roots[index])
                assert before == after, (arguments, before, after)
                results.append(error)
            assert results[0] == results[1], (arguments, results)
    print(f"PASS {scope}: malformed manifest diagnostics match", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--facet", type=Path, required=True,
                        help="Facet executable built against the same core revision as skill")
    parser.add_argument("--skill", type=Path, default=PACKAGE / ".build/debug/skill")
    args = parser.parse_args()
    facet = [str(args.facet.resolve())]
    skill_command = [str(args.skill.resolve())]
    build = PACKAGE / ".build"
    build.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="skill-parity-", dir=build) as directory:
        root = Path(directory)
        for scope in ("project", "user"):
            for mode in ("link", "copy"):
                scenario(root / f"{scope}-{mode}", scope, mode, skill_command, facet)
                shared_state(root / f"shared-{scope}-{mode}", scope, mode, skill_command, facet)
            diagnostic_parity(root / f"diagnostic-{scope}", scope, skill_command, facet)


if __name__ == "__main__":
    main()
