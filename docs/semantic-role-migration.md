# Semantic role migration — draft validation handoff

Baseline: main `a1c75423482fb1a5f9b44a985f5b7fd6b058b552` (v2.1.3, 2026-10-20). At start there were no open PRs in the repository.

## Verified baseline failure chain (source inspection)

* `GestureConfig.isForceGesture`, threshold extraction/writes and historical Force upgrades matched the current editable node title. `BasicGestureSettingsView` also matched haptic titles independently. A renamed node could still execute the same wiring yet cease to receive its Basic setting; a renamed Force module could make its gesture switch to the wrong Basic card.
* `ConfigStore` filled missing Force/seek gestures and regions by display name, so renaming a default could produce an unintended second default at the next load.
* `NodeConfig.id`, graph edges and region/event binding IDs already existed. They remain the authority for graph instances, wiring and event/region reference selection. No new evaluator or execution mechanism is introduced.

## Candidate

Role values are stable wire IDs, independent of names, with explicitly custom records. Known legacy nodes infer from exact NodeType + canonical Chinese/English label only when the field was absent. Known default gestures/regions infer from exact previous default labels. All new stock templates/defaults explicitly assign roles; newly created arbitrary objects don't infer identity from names. Existing UUIDs, edges, coordinates, parameter blobs and old top-level version are not changed by the role decoder. Unknown string roles can round-trip. The current engine/evaluator/executors are unchanged. The existing old graph structure upgrades still run when their original detection predicates require them; role migration does not create a new graph rebuild path.

The default graph-generation and persisted name changes are separate. Semantic controls read/write the role, while binding edits use the same actual root reference the engine already reads. Waveform restoration keys by role. On language changes the stock role's recognition label is localized for display without mutating stored title. User labels (and non-role labels) remain editable and unmodified. Copy/paste into a graph which already contains that role gives the copied node a custom role; importing into an empty graph retains the role. Existing duplicates in pre-role data remain as they were, with no arbitrary deletion.

Limits: old records that were already arbitrarily renamed before the role field existed have no reliable previous identity; do not guess. New writes include a role field. A previous app can decode the legacy fields but may discard the extra role field on resave, so a downgrade/re-save after a rename is **not** a safe supported round trip. No new preset sharing transport is introduced; the existing Codable/default-config path is preserved.

## Checks actually run in the cloud

The cloud work environment was read-only, Swift was not installed, and the native package is macOS/AppKit dependent. No user device or live configuration was read or written. No native Swift compile, XCTest execution, UI snapshot, or physical trackpad test is claimed.

The repository source was inspected at exact baseline; 130 source-contract assertions passed, including 58 unique typed/name aliases across 19 node roles, six gesture roles and four region roles, all referenced role identifiers, explicit creation/default roles, absence of runtime title equality in the three prior hot spots, preserved original test counts, and unchanged `GraphEvaluator.swift`, `NodeExecutors.swift` and `GestureEngine.swift`. These checks inspect files; they are **not** evidence of runtime behavior.

11 new XCTest cases in `SemanticRoleTests.swift` exercise old v3 JSON with absent role keys, localized labels, UUID/graph/layout/parameter equality, real ConfigStore migration with an isolated temp URL and repeat load, renamed Force module recognition, same-label custom haptic separation, copy ownership, unknown roles, presentation-language byte identity, actual GraphEvaluator trace/MockEffects comparison, and a source regression guard. Historical v7/v8 fixture constructors now explicitly round-trip pre-role JSON rather than pretending a newly-created custom node was a legacy node; the existing waveform regression edits its actual semantic node rather than appending a duplicate-label node. Prior assertions/test counts retained.

## Native acceptance still required before merge

From an isolated macOS checkout (not the user's installed app/config):

```sh
swift test --filter SemanticRoleTests
swift test
```

Run existing i18n render tests and compare captured settings/canvas frames in both languages. Then, only if authorized on a real test Mac, check actual Force/tap/seek recognition, one renamed stock display label and duplicate custom node, and confirm old preferences/UUID bindings are preserved. Do not merge or ship before all applicable checks have actual results.
