import Foundation
import KagomeCore
import Testing

struct InteropTests {
  @Test func projectFilesAreReadableBySharedStore() throws {
    let fixture = try CLIFixture()
    try fixture.skill()
    try fixture.commit()
    try fixture.success(["add", fixture.source.path, "demo", "--agent", "codex"])
    let store = fixture.store()
    let declaration = try store.loadDeclaration()
    let resolved = try store.loadResolved()
    #expect(try declaration.skills?.count == 1)
    #expect(resolved.skills["demo"] != nil)
    let list = try fixture.success(["list", "--json"]).json()
    let rows = try #require(list["skills"] as? [[String: Any]])
    #expect(rows.count == 1 && rows.first?["name"] as? String == "demo")
    for path in [
      "facet.yaml", "facet.lock", ".agents/skills/demo/SKILL.md", ".agents/.facet/installed.json",
    ] {
      #expect(
        FileManager.default.fileExists(atPath: fixture.project.appendingPathComponent(path).path))
    }
    for path in [".agent", "agents.yaml", "agents.resolved"] {
      #expect(
        !FileManager.default.fileExists(atPath: fixture.project.appendingPathComponent(path).path))
    }
  }

  @Test(arguments: ["KAGOME", "XDG"])
  func userSplitRootsAndCacheRemoval(_ prefix: String) throws {
    let fixture = try CLIFixture()
    var roots: [String: URL] = [:]
    for role in ["CONFIG", "DATA", "STATE", "CACHE"] {
      let base = fixture.root.appendingPathComponent("\(prefix.lowercased())-\(role.lowercased())")
      fixture.environment["\(prefix)_\(role)_HOME"] = base.path
      roots[role] = prefix == "XDG" ? base.appendingPathComponent("kagome") : base
    }
    try fixture.skill()
    try fixture.commit()
    try fixture.success(["add", fixture.source.path, "demo", "--scope", "user", "--agent", "codex"])
    let config = try #require(roots["CONFIG"])
    let data = try #require(roots["DATA"])
    let state = try #require(roots["STATE"])
    let cache = try #require(roots["CACHE"])
    for name in ["facet.yaml", "facet.lock"] {
      #expect(FileManager.default.fileExists(atPath: config.appendingPathComponent(name).path))
    }
    for name in ["installed.json", "scope.lock"] {
      #expect(FileManager.default.fileExists(atPath: state.appendingPathComponent(name).path))
    }
    let store = fixture.store(scope: "user")
    #expect(store.stateDirectory.path == state.path)
    #expect(store.packagesDirectory == data.appendingPathComponent("packages"))
    #expect(store.deploymentDirectory == data.appendingPathComponent("deployed"))
    #expect(store.cacheDirectory.path == cache.path)
    #expect(FileManager.default.fileExists(atPath: store.deploymentDirectory.path))
    #expect(FileManager.default.fileExists(atPath: cache.path))
    let installed = fixture.home.appendingPathComponent(".codex/skills/demo/SKILL.md")
    let before = try Data(contentsOf: installed)
    let list = try fixture.success(["list", "--scope", "user", "--json"]).json()
    try FileManager.default.removeItem(at: cache)
    #expect(try Data(contentsOf: installed) == before)
    let after = try fixture.success(["list", "--scope", "user", "--json"]).json()
    #expect(NSDictionary(dictionary: list).isEqual(to: after))
    let doctor = try fixture.success(["doctor", "--scope", "user", "--json"]).json()
    #expect(doctor["ok"] as? Bool == true)
    #expect(try Data(contentsOf: installed) == before)
  }

  @Test func watchIsUnknown() throws {
    let result = try CLIFixture().run(["watch"])
    #expect(result.status != 0)
    #expect(result.stderr.lowercased().contains("unknown command"))
    #expect(result.stderr.contains("watch"))
  }

  @Test func facetBinaryRoundTrip() throws {
    guard let path = ProcessInfo.processInfo.environment["FACET_BIN"], !path.isEmpty else {
      return
    }
    let executable = URL(fileURLWithPath: path)
    try #require(FileManager.default.isExecutableFile(atPath: path))
    let fixture = try CLIFixture()

    func runFacet(_ arguments: [String]) throws -> CLIResult {
      let result = try fixture.process(executable, arguments, directory: fixture.project)
      try #require(result.status == 0, "\(arguments): \(result.stderr)")
      return result
    }

    try fixture.skill()
    try fixture.skill("second")
    try fixture.commit()

    _ = try runFacet(["skill", "add", fixture.source.path, "demo", "--agent", "codex"])
    let skillList = try fixture.success(["list", "--json"]).json()
    let skillRows = try #require(skillList["skills"] as? [[String: Any]])
    #expect(skillRows.map { $0["name"] as? String } == ["demo"])
    #expect(skillRows.map { $0["installed"] as? Bool } == [true])
    #expect(try fixture.success(["doctor", "--json"]).json()["ok"] as? Bool == true)

    try fixture.success(["add", fixture.source.path, "second", "--agent", "codex"])
    let facetList = try runFacet(["skill", "list", "--json"]).json()
    let facetRows = try #require(facetList["skills"] as? [[String: Any]])
    #expect(Set(facetRows.map { $0["name"] as? String }) == ["demo", "second"])
    #expect(facetRows.map { $0["installed"] as? Bool } == [true, true])
    #expect(try runFacet(["doctor", "--json"]).json()["ok"] as? Bool == true)
  }
}
