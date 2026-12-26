import Foundation
import KagomeCore
import Testing

struct ManifestBoundaryTests {
  @Test(arguments: ["project", "user"])
  func noOpCommandsPreserveDeclarationCommentsAndLock(_ scope: String) throws {
    let fixture = try CLIFixture()
    try fixture.skill()
    try fixture.commit()
    let options = ["--scope", scope]
    try fixture.success(["add", fixture.source.path, "demo", "--agent", "codex"] + options)
    try fixture.success(["add", fixture.source.path, "demo", "--agent", "codex"] + options)
    let url = fixture.state("facet.yaml", scope: scope)
    let text = try String(contentsOf: url, encoding: .utf8)
    try fixture.writeManifest(
      "# Project choices\n"
        + text.split(separator: "\n", omittingEmptySubsequences: false).map { line in
          line.contains("skills") && line.contains("kind")
            ? String(line) + " # Skill ownership" : String(line)
        }.joined(separator: "\n"), scope: scope)

    let commented = try String(contentsOf: url, encoding: .utf8)
    #expect(commented.contains("# Project choices"))
    #expect(commented.contains("# Skill ownership"))
    let declaration = try Data(contentsOf: url)
    let lock = try Data(contentsOf: fixture.state("facet.lock", scope: scope))
    for command in [
      ["add", fixture.source.path, "demo", "--agent", "codex"],
      ["install"], ["update", "--apply"], ["remove", "demo", "--agent", "cursor"],
      ["list", "--json"],
    ] {
      try fixture.success(command + options)
      #expect(try Data(contentsOf: url) == declaration)
      #expect(try Data(contentsOf: fixture.state("facet.lock", scope: scope)) == lock)
    }
  }

  @Test(arguments: ["project", "user"])
  func missingDeclarationExplainsFailureWithoutWriting(_ scope: String) throws {
    let fixture = try CLIFixture()
    let store = fixture.store(scope: scope)
    try FileManager.default.createDirectory(
      at: store.configDirectory, withIntermediateDirectories: true)
    let bytes = try JSONEncoder().encode(ResolvedLedger())
    try bytes.write(to: store.resolvedURL)
    for command in [
      ["list", "--json"], ["update", "--json"], ["install"],
    ] {
      let result = try fixture.run(command + ["--scope", scope])
      #expect(result.status == 1 && result.stdout.isEmpty)
      #expect(result.stderr.contains("Missing declaration at"))
      #expect(result.stderr.contains("facet.yaml"))
      #expect(result.stderr.contains("Restore facet.yaml from version control"))
      #expect(
        try FileManager.default.contentsOfDirectory(atPath: store.configDirectory.path) == [
          "facet.lock"
        ])
      #expect(try Data(contentsOf: store.resolvedURL) == bytes)
    }
  }

  @Test(arguments: ["project", "user"], ["transaction.new", "transaction.json"])
  func inspectionsLeavePendingRecoveryUnchanged(scope: String, journal: String) throws {
    let fixture = try CLIFixture()
    try fixture.skill()
    try fixture.commit()
    let options = ["--scope", scope]
    try fixture.success(["add", fixture.source.path, "demo", "--agent", "codex"] + options)
    let files = ["facet.yaml", "facet.lock", journal]
    let bytes =
      journal == "transaction.new"
      ? CLIFixture.unstartedJournal : Data("unfinished journal".utf8)
    try bytes.write(to: fixture.state(journal, scope: scope))
    let before = try files.map { try Data(contentsOf: fixture.state($0, scope: scope)) }
    let directory = fixture.state("", scope: scope)
    let paths = try FileManager.default.subpathsOfDirectory(atPath: directory.path).sorted()
    for command in [
      ["list", "--json"], ["list", fixture.source.path, "--json"], ["update", "--json"],
    ] {
      let result = try fixture.run(command + options)
      #expect(result.status == 1 && result.stdout.isEmpty)
      if journal == "transaction.new" {
        #expect(result.stderr.contains("recovery is pending"))
        #expect(result.stderr.contains("skill install"))
      } else {
        #expect(result.stderr.contains("Unresolved transaction conflict"))
        #expect(result.stderr.contains("Retained locations:"))
        #expect(result.stderr.contains("resolve the transaction conflict before retrying"))
      }
      #expect(try files.map { try Data(contentsOf: fixture.state($0, scope: scope)) } == before)
      #expect(try FileManager.default.subpathsOfDirectory(atPath: directory.path).sorted() == paths)
    }
  }

  @Test(
    arguments: ["project", "user"],
    [
      "components: []\n",
      "version: 2\n",
      "version: 1\nunexpectedField: true\n",
      "version: 1\ncomponents: [\n",
      "version: 1\ndefaultAgents: [codex]\ndefaultAgents: [cursor]\n",
    ])
  func malformedYAMLHasLocatedDiagnostics(scope: String, source: String) throws {
    let fixture = try CLIFixture()
    let directory = fixture.store(scope: scope).configDirectory
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let url = fixture.state("facet.yaml", scope: scope)
    let bytes = Data(source.utf8)
    try bytes.write(to: url)
    for command in [["list", "--json"], ["update", "--json"]] {
      let result = try fixture.run(command + ["--scope", scope])
      #expect(result.status == 1 && result.stdout.isEmpty)
      #expect(
        result.stderr.range(
          of: #"facet\.yaml:[0-9]+:[0-9]+: error \[manifest\.[A-Za-z0-9_.]+\]:"#,
          options: .regularExpression) != nil)
      #expect(result.stderr.hasSuffix("\n  Fix the reported facet.yaml diagnostics and retry.\n"))
      if source.contains("unexpectedField") {
        #expect(result.stderr.contains("unexpectedField"))
      }
      if source.contains("defaultAgents") {
        #expect(result.stderr.contains("facet.yaml:2:1: error [manifest.key.duplicate]:"))
        #expect(!result.stderr.contains("related location"))
      }
      #expect(try Data(contentsOf: url) == bytes)
      #expect(
        try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["facet.yaml"])
    }
  }

  @Test(arguments: ["project", "user"])
  func ambiguousSkillSelectionRejectsMutation(_ scope: String) throws {
    let fixture = try CLIFixture()
    try fixture.skill()
    try fixture.commit()
    try fixture.success(["add", fixture.source.path, "demo", "--scope", scope])
    let url = fixture.state("facet.yaml", scope: scope)
    let text = try String(contentsOf: url, encoding: .utf8)
    let component = try #require(
      text.split(separator: "\n").first { $0.contains("kind") && $0.contains("skills") })
    try fixture.writeManifest(text + String(component) + "\n", scope: scope)
    let before = try Data(contentsOf: url)
    let lock = try Data(contentsOf: fixture.state("facet.lock", scope: scope))
    let result = try fixture.run(["add", fixture.source.path, "demo", "--scope", scope])
    #expect(result.status == 1 && result.stdout.isEmpty)
    #expect(result.stderr.contains("skill selection is ambiguous"))
    #expect(try Data(contentsOf: url) == before)
    #expect(try Data(contentsOf: fixture.state("facet.lock", scope: scope)) == lock)
  }
}
