import Foundation
import XCTest
@testable import GestureEngine
import mt_bridge

final class SemanticRoleTests: XCTestCase {
    private func jsonBeforeRoles<T: Encodable>(_ value: T) throws -> Data {
        func strip(_ value: Any) -> Any {
            if let object = value as? [String: Any] {
                return object.filter { $0.key != "role" }.mapValues { strip($0) }
            }
            if let array = value as? [Any] { return array.map { strip($0) } }
            return value
        }
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
        return try JSONSerialization.data(withJSONObject: strip(json))
    }

    func testLegacyDefaultRoundTripPreservesAllIDsLayoutParamsAndBindings() throws {
        let original = AppConfig()
        let before = try jsonBeforeRoles(original)
        let migrated = try JSONDecoder().decode(AppConfig.self, from: before)
        XCTAssertEqual(migrated, original)
        let first = try JSONEncoder().encode(migrated)
        let again = try JSONDecoder().decode(AppConfig.self, from: first)
        XCTAssertEqual(again, migrated)
        XCTAssertEqual(again.gestures.map(\.id), original.gestures.map(\.id))
        XCTAssertEqual(again.regions.map(\.id), original.regions.map(\.id))
    }

    func testLocalizedLegacyRecordsAreRecognizedWithoutChangingStoredLabels() throws {
        let node = NodeConfig(type: .compare, params: NodeParams(comparator: .gt, threshold: 1.7),
                              x: 42, y: 11, title: "Enough Pressure?")
        let migrated = try JSONDecoder().decode(NodeConfig.self, from: jsonBeforeRoles(node))
        XCTAssertEqual(migrated.role, .forcePressure)
        XCTAssertEqual(migrated.title, node.title)
        XCTAssertEqual(migrated.id, node.id)
        XCTAssertEqual(migrated.params, node.params)
        XCTAssertEqual(migrated.x, node.x)
        XCTAssertEqual(migrated.y, node.y)
        let region = RegionConfig(name: "Top Edge", xMin: 0.25, xMax: 0.7, yMin: 0, yMax: 0.2)
        let upgraded = try JSONDecoder().decode(RegionConfig.self, from: jsonBeforeRoles(region))
        XCTAssertEqual(upgraded.role, .top)
        XCTAssertEqual(upgraded.name, "Top Edge")
        XCTAssertEqual(upgraded.id, region.id)
        let gesture = GestureConfig(name: "Top Edge", regionID: region.id, eventID: UUID())
        let decoded = try JSONDecoder().decode(GestureConfig.self, from: jsonBeforeRoles(gesture))
        XCTAssertEqual(decoded.role, .topSeek)
        XCTAssertEqual(decoded.id, gesture.id)
    }

    func testRenamedRoleAndDuplicateCustomTitleDoNotAlias() throws {
        var gesture = GestureConfig(name: "Custom gesture", regionID: UUID(), eventID: UUID())
        let i = try XCTUnwrap(gesture.timeline.nodes.firstIndex { $0.hasRole(.hapticEnter) })
        let id = gesture.timeline.nodes[i].id
        gesture.timeline.nodes[i].title = "my entrance"
        // A new arbitrary node may have exactly a reserved-looking title, but not its role.
        let duplicate = NodeConfig(type: .haptic, params: NodeParams(waveform: 4), title: "进入震动")
        gesture.timeline.nodes.append(duplicate)
        gesture.setHaptic(.hapticEnter, waveform: 3)
        XCTAssertEqual(gesture.timeline.nodes.first { $0.id == id }?.params.waveform, 3)
        XCTAssertEqual(gesture.timeline.nodes.first { $0.id == duplicate.id }?.params.waveform, 4)
        let decoded = try JSONDecoder().decode(GestureConfig.self, from: JSONEncoder().encode(gesture))
        XCTAssertEqual(decoded.timeline.nodes.first { $0.id == duplicate.id }?.role, .custom)
        XCTAssertEqual(decoded.timeline.nodes.first { $0.id == id }?.title, "my entrance")
        XCTAssertEqual(decoded.timeline.nodes.first { $0.id == id }?.role, .hapticEnter)
    }

    func testForceRecognitionAndNestedRoleEditsSurviveRename() throws {
        let event = EventConfig.defaultVolume
        var gesture = GestureConfig(name: "renamed", regionID: UUID(), eventID: event.id,
                                    forcePipeline: LegacyPipelineConfig(), event: event,
                                    pressureThreshold: 1.7, holdMinDuration: 0.3)
        let i = try XCTUnwrap(gesture.timeline.nodes.firstIndex { $0.hasRole(.forceRecognizer) })
        gesture.timeline.nodes[i].title = "My Press Model"
        var sub = try XCTUnwrap(gesture.timeline.nodes[i].subgraph)
        let p = try XCTUnwrap(sub.nodes.firstIndex { $0.hasRole(.forcePressure) })
        sub.nodes[p].title = "custom pressure"
        gesture.timeline.nodes[i].subgraph = sub
        gesture.setRecognizeThreshold(.forcePressure, 2.2)
        let decoded = try JSONDecoder().decode(GestureConfig.self, from: JSONEncoder().encode(gesture))
        XCTAssertTrue(decoded.isForceGesture)
        XCTAssertEqual(decoded.recognizeParams.pressureThreshold, 2.2)
        XCTAssertEqual(decoded.timeline.nodes[i].subgraph?.nodes[p].title, "custom pressure")
    }

    func testRenamedDefaultRegionAndGestureNeverTriggerDuplicateSeekInsertion() throws {
        var cfg = AppConfig()
        let top = try XCTUnwrap(cfg.gestures.firstIndex { $0.role == .topSeek })
        let region = try XCTUnwrap(cfg.regions.firstIndex { $0.role == .top })
        let id = cfg.gestures[top].id
        let rid = cfg.regions[region].id
        cfg.gestures[top].name = "Scrub"
        cfg.regions[region].name = "My upper strip"
        // Same display name can exist on unrelated custom objects.
        cfg.regions.append(RegionConfig(name: "上边缘", xMin: 0.4, xMax: 0.6, yMin: 0.4, yMax: 0.6))
        cfg.gestures.append(GestureConfig(name: "上边缘", regionID: rid, eventID: cfg.events[0].id))
        var loaded = try JSONDecoder().decode(AppConfig.self, from: JSONEncoder().encode(cfg))
        let before = loaded
        XCTAssertFalse(ConfigStore.ensureEdgeSeekGestures(&loaded))
        XCTAssertEqual(loaded, before)
        XCTAssertEqual(loaded.gestures.first { $0.role == .topSeek }?.id, id)
        XCTAssertEqual(loaded.regions.first { $0.role == .top }?.id, rid)
    }

    func testConfigStorePersistsRoleMigrationAndKeepsRenamedForceDefault() throws {
        var cfg = AppConfig()
        let left = try XCTUnwrap(cfg.regions.first { $0.role == .left })
        let event = try XCTUnwrap(cfg.events.first { $0.actionType == .brightness })
        var pipe = LegacyPipelineConfig()
        pipe.hapticEnter = HapticEvent(enabled: true, waveform: 3, count: 1, intervalUs: 0)
        let force = GestureConfig(name: "左侧Force", regionID: left.id, eventID: event.id,
                                  forcePipeline: pipe, event: event,
                                  pressureThreshold: 2, holdMinDuration: 0.3, role: .leftForce)
        cfg.gestures.append(force)

        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("role_migration_\(UUID().uuidString).json")
        let oldURL = ConfigStore.overrideConfigURL
        ConfigStore.overrideConfigURL = url
        defer {
            try? FileManager.default.removeItem(at: url)
            ConfigStore.overrideConfigURL = oldURL
        }
        // Exercise the real loader on old wire bytes, then verify that the file now
        // contains the role rather than merely inferring it again on every launch.
        try jsonBeforeRoles(cfg).write(to: url)
        var first = ConfigStore.load()
        let i = try XCTUnwrap(first.gestures.firstIndex { $0.id == force.id })
        XCTAssertEqual(first.gestures[i].role, .leftForce)
        let disk = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let rows = try XCTUnwrap(disk?["gestures"] as? [[String: Any]])
        XCTAssertTrue(rows.contains { $0["role"] as? String == "leftForce" })
        let module = try XCTUnwrap(first.gestures[i].timeline.nodes.firstIndex { $0.hasRole(.forceRecognizer) })
        first.gestures[i].timeline.nodes[module].title = "Personal force module"
        first.gestures[i].name = "Personal force gesture"
        let waveform = UUID()
        first.gestures[i].setHapticCustomWaveform(.hapticEnter, id: waveform)
        XCTAssertTrue(ConfigStore.save(first))
        let second = ConfigStore.load()
        let third = ConfigStore.load()
        XCTAssertEqual(second, third)
        XCTAssertEqual(second.gestures.filter { $0.role == .leftForce }.count, 1)
        let loaded = try XCTUnwrap(second.gestures.first { $0.id == force.id })
        XCTAssertEqual(loaded.name, "Personal force gesture")
        XCTAssertTrue(loaded.isForceGesture)
        XCTAssertEqual(loaded.timeline.nodes.first { $0.hasRole(.forceRecognizer) }?.title, "Personal force module")
        XCTAssertEqual(loaded.timeline.nodes.first { $0.hasRole(.hapticEnter) }?.params.customWaveformID, waveform)
    }

    func testUnknownRolesRoundTripAndWrongTypeCannotActivateRole() throws {
        let future = NodeRole(rawValue: "future-role")
        let node = NodeConfig(type: .compare, title: "Enough Pressure?", role: future)
        let decoded = try JSONDecoder().decode(NodeConfig.self, from: JSONEncoder().encode(node))
        XCTAssertEqual(decoded.role, future)
        XCTAssertFalse(decoded.hasRole(.forcePressure))
        XCTAssertFalse(NodeConfig(type: .haptic, role: .forcePressure).hasRole(.forcePressure))
    }

    func testRoleCopyLeavesOriginalOwnerAndAllowsTransferToEmptyGraph() throws {
        let n = NodeConfig(type: .compare, title: "my threshold", role: .forcePressure)
        let t = TimelineConfig(trigger: .onTick, nodes: [n])
        let copied = try XCTUnwrap(t.pasteClip([n], [], dx: 25, dy: 0).nodes.first)
        XCTAssertEqual(copied.role, .custom)
        XCTAssertEqual(copied.title, n.title)
        XCTAssertNotEqual(copied.id, n.id)
        let empty = TimelineConfig(trigger: .onTick)
        XCTAssertEqual(empty.pasteClip([n], [], dx: 0, dy: 0).nodes.first?.role, .forcePressure)
    }

    func testPresentationLanguageSwitchDoesNotChangeSerializedSemantics() throws {
        let previous = L10n.currentLanguage
        defer { L10n.currentLanguage = previous }
        let node = NodeConfig(type: .compare, title: "压力足够?", role: .forcePressure)
        let renamed = NodeConfig(type: .compare, title: "User label", role: .forcePressure)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        L10n.currentLanguage = .zh
        let bytes = try encoder.encode(node)
        XCTAssertEqual(node.displayTitle, "压力足够?")
        L10n.currentLanguage = .en
        XCTAssertEqual(node.displayTitle, "Enough Pressure?")
        XCTAssertEqual(renamed.displayTitle, "User label")
        XCTAssertEqual(try encoder.encode(node), bytes)
    }

    func testSourceGuardNoTitleAsRuntimeLookupKey() throws {
        let root = try SourceScanner.repositoryRoot()
        let sources = try SourceScanner.swiftSources(under: root)
        let selected = sources.filter { path, _ in
            path.hasSuffix("/GestureConfig.swift") || path.hasSuffix("/ConfigStore.swift")
                || path.hasSuffix("/BasicGestureSettingsView.swift")
        }
        XCTAssertEqual(selected.count, 3)
        let pattern = #"\.title\s*==|\.gestures\.contains[^\n]*\.name\s*==|\.regions\.first[^\n]*\.name\s*=="#
        let regex = try NSRegularExpression(pattern: pattern)
        for (file, source) in selected {
            XCTAssertNil(regex.firstMatch(in: source, range: NSRange(location: 0, length: (source as NSString).length)),
                         "Display-name lookup returned in \(file)")
        }
    }

    func testGraphFramesRemainEquivalentAfterMigrationAndRenames() throws {
        let event = EventConfig.defaultVolume
        let original = TimelineMigrator.migrate(pipeline: LegacyPipelineConfig(), event: event)
        var decoded = try JSONDecoder().decode(TimelineConfig.self, from: jsonBeforeRoles(original))
        func rename(_ graph: inout TimelineConfig) {
            for i in graph.nodes.indices {
                if graph.nodes[i].role != .custom { graph.nodes[i].title = "shared editable label" }
                if var sub = graph.nodes[i].subgraph {
                    rename(&sub)
                    graph.nodes[i].subgraph = sub
                }
            }
        }
        rename(&decoded)
        decoded = try JSONDecoder().decode(TimelineConfig.self, from: JSONEncoder().encode(decoded))
        // Use the actual GraphEvaluator and MockEffects, not a role-model simulation.
        func replay(_ graph: TimelineConfig) throws -> ([Int32], [GestureOutput], [Int32], Int, Int) {
            NodeExecutors.resetRuntime()
            let eval = try XCTUnwrap(GraphEvaluator(timeline: graph))
            let effects = MockEffects()
            var state: StateStore = [:]
            var phases: [Int32] = []
            for frame in 1...48 {
                var touches: [mt_touch_t] = []
                var y: Float = 0.5
                if frame <= 10 || (19...42).contains(frame) {
                    if frame > 30 { y += Float(frame - 30) * 0.025 }
                    var t = mt_touch_t()
                    t.frame = Int32(frame); t.state = 4; t.pathIndex = 7
                    t.norm_x = 0.5; t.norm_y = y; t.size = 0.4
                    t.timestamp = Double(frame) * 0.02
                    touches = [t]
                }
                let context = FrameContext(rawSignals: [.normX: 0.5, .normY: y, .size: 0.4, .pressure: 0],
                                           now: Double(frame) * 0.02, touches: touches)
                eval.evaluate(frame: context, state: &state, effects: effects)
                phases.append(state["phase"]?.intValue ?? -1)
            }
            return (phases, effects.consumeOutputs, effects.hapticCalls.map { $0.waveform },
                    effects.lockCount, effects.unlockCount)
        }
        let a = try replay(original), b = try replay(decoded)
        XCTAssertTrue(a.0.contains(4), "non-vacuous: reaches holding")
        XCTAssertFalse(a.1.isEmpty, "non-vacuous: actual consume outputs")
        XCTAssertEqual(a.0, b.0)
        XCTAssertEqual(a.1, b.1)
        XCTAssertEqual(a.2, b.2)
        XCTAssertEqual(a.3, b.3)
        XCTAssertEqual(a.4, b.4)
    }
}
