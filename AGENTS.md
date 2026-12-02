# Tachy

A lite, security-first macOS menu-bar launcher, forked from Tinycast (AGPL-3.0) and cut down: fuzzy
app launcher, global and per-app hotkeys with a Hyper Key, an opt-in text/image clipboard history, an
inline calculator, snippets, system actions, quick actions, and AI chat (Apple Intelligence on device,
or an HTTP endpoint the user configures: OpenAI-compatible such as LiteLLM or Ollama first, https or
localhost only, the key in Keychain). No extensions, sync, updater or URL schemes.
SwiftUI + AppKit, running as an accessory with no Dock icon (`LSUIElement`). Zero third-party
dependencies. Repo: github.com/cyruspastelero/tachy.

## Posture: modern-first, always

**Tachy supports macOS 26 and later, with macOS 27 strongly preferred.** Swift 6+ with complete
strict concurrency is required. Prefer the latest Swift patterns and modern Apple APIs.

Prefer current APIs and language features:

- **Prefer the modern Apple API**, always. Observation over `ObservableObject`. `SMAppService` over
  login-item shims.
- **Prefer synchronous code.** Keep short UI and state operations synchronous on `@MainActor`.
  Introduce concurrency only for genuinely asynchronous operations or blocking work that must leave
  the main actor. Shared state alone does not justify `async`, a `Task`, or an actor. Preserve
  synchronous callback returns and event ordering. When concurrency is needed, prefer structured
  concurrency with clear ownership and cancellation. Strict concurrency checking enforces safety;
  it does not require making operations asynchronous.
- **Migrate, never wrap.** Adopt modern replacements directly and delete obsolete call sites. Do not
  keep wrappers that only preserve an old spelling.
- **A deprecated API is a defect**, not a warning to live with.
- **Verify API and language-feature availability** against the SDK and compiler used by the build
  and CI. Use direct availability checks where macOS 27+ APIs require them to preserve macOS 26 support.
- **No compatibility layers, legacy workarounds or obsolete patterns.** No support below macOS 26 or
  speculative fallbacks. Keep the implementation direct. Migration code lives only in
  `Tachy/Migrations/` and is deleted after one stable release ([migrations.md](docs/migrations.md)).

Carbon is a deliberate capability-gap dependency rather than inertia: nothing modern registers a
system-wide chord, and HIToolbox's TIS APIs remain the public input-source mechanism. Full reasoning in
[standards.md](docs/standards.md#posture).

## Where things are

| Folder                | Holds                                                                                         |
| --------------------- | --------------------------------------------------------------------------------------------- |
| `Tachy/App/`          | `@main`, the process roles, `AppDelegate`, `AppCore` (the composition root)                   |
| `Tachy/DesignSystem/` | shared visual primitives; `Theme.swift` is the only design-token source                       |
| `Tachy/Platform/`     | system shims: `Permissions`, `AppPaths`, `Signposts`, `NotificationToken`, …                  |
| `Tachy/Palette/`      | the palette shell: panel, window controller, `RootPaletteView`, `PaletteScreen`               |
| `Tachy/Windows/`      | the non-palette AppKit surfaces: `Dialog/`, `HUD/`, `About/`, `AppWindowController`           |
| `Tachy/Features/`     | one folder per feature; larger ones split `Model/` `Service/` `UI/` `Settings/`               |
| `Tachy/Migrations/`   | one-shot repairs of persisted state, each deleted after one release; absent when none is live |
| `Tests/`              | the standalone harnesses: one Swift file each, no XCTest target                               |
| `Scripts/`            | every executable script: test runner, data generators, packaging, linting, editor setup       |
| `Config/`             | `Tachy.xcconfig`, which includes an optional, git-ignored `Local.xcconfig` for Debug signing  |
| `.github/workflows/`  | `ci.yml`: ad-hoc signed Debug build, helper sandbox check, harnesses and the purity grep      |

| Read it before you                                         | Doc                                                          |
| ---------------------------------------------------------- | ------------------------------------------------------------ |
| change how anything is wired or owned                      | [architecture.md](docs/architecture.md)                      |
| write Swift: naming, style, concurrency, budgets, comments | [standards.md](docs/standards.md)                            |
| claim a change is done                                     | [testing.md](docs/testing.md)                                |
| build, run or regenerate data                              | [development.md](docs/development.md)                        |
| add or restyle any view                                    | [ui.md](docs/ui.md)                                          |
| touch one feature's internals                              | [features/](docs/features/) (each opens with its invariants) |
| remove or rename anything persisted                        | [migrations.md](docs/migrations.md)                          |
| package a build, or touch CI or signing                    | [release.md](docs/release.md), [signing.md](docs/signing.md) |

## Non-negotiables

Never break these without an explicit task to do so. Anything feature-specific lives in that
feature's doc, under its own `## Invariants`.

- **`AppCore` is the sole owner.** New long-lived state goes on `AppCore`, wired in `load()` when
  Settings' own process needs it too and in `start()` otherwise, never a competing singleton. Views
  reach a feature's **coordinator** through `@Environment`, not `AppCore`.
- **A role is Tachy, and the main app is the hub.** A `ProcessRole` runs this executable with
  Tachy's privacy grants, Keychain items and preferences, so only Tachy's own code runs in one,
  never anyone else's. Every other process links to the main app and to no other. A store a Settings
  pane writes outside `UserDefaults` is a `SharedDomain`, or the main app writes its stale copy back.
  See [architecture.md](docs/architecture.md#processes).
- **A file under `Features/*/Model/` may not import AppKit or SwiftUI**, and takes every environment
  fact (clock, filesystem, home directory) as an injected parameter. The harnesses compile the
  shipped sources, so this is enforced by compilation rather than convention.
- **Swift 6 language mode: data-race violations are hard errors.** `@MainActor` is the default,
  model values shared across isolation boundaries are `Sendable`, and exclusive ownership transfer
  uses `sending`. Heavy or IO-bound work goes off-main. Prefer `@concurrent` async functions when work
  must leave the caller's actor; use `Task.detached` when an independent task is needed. Do not add a
  custom actor.
- **Async results can become stale across suspension.** Before applying them, validate cancellation,
  operation identity and destination where they can change. Long-lived work has an owner and teardown;
  detached or callback-backed work owned by a caller follows that caller's cancellation.
- **Dark is the baseline, and a colour's dark branch is the literal it always was.** `Theme.Colors`
  resolves per appearance through `ramp`/`adaptive`; every dark value is the `Color.white.opacity(…)`
  the forced-dark build shipped, restated rather than re-derived. Retune a light branch freely; change
  a dark one only when the task is to change Dark. `AppAppearance` drives `NSApp.appearance`, and
  `.system` maps to `nil` so AppKit follows macOS on its own.
- **Tachy presents its own dialogs, never `NSAlert` or a system popover.** A question
  goes through `DialogController`, a report through a HUD via `HUDPresenter`. The Settings window is
  the one exception: a stock titled window, its panes ask with SwiftUI's `confirmationDialog` or
  `alert`, which present as a sheet on it.
- **AI chat is the only networked feature.** It talks only to the endpoint the user configured, which
  `AIEndpointPolicy` holds to https, or plain http to localhost; the key lives in Keychain, sealed to
  the endpoint origin it was saved for, and a redirect never leaves that origin. It fetches
  on a private `.ephemeral`, `urlCache = nil` session, never `URLSession.shared`, so nothing is cached
  on disk. `HTTPAIProvider` is the reference: copy it rather than inventing a second shape. A flag that grants a capability is never
  carried by `settings.json`: `snippetsEnabled` has no key there, so an import cannot grant keystroke
  listening. A privacy key the file does carry can only tighten from it (`SettingsFilePrivacyPolicy`).
- **Process, AppleScript, network, loader and URL-opening APIs stay on an allow-list.**
  `SecurityBoundaryTests` fails when `NSAppleScript`, `Process(`, `URLSession`, `NWConnection`,
  `dlopen(`, `NSAttributedString(html:`, `WKWebView` or `NSWorkspace.shared.open(` appears in a file
  it does not name, each with its reason. Adding an entry is a security review.
- **`AppEntry.Kind` is the only thing that says what an entry is.** One case per launcher section and
  per `VisibilityStore` category; never re-derive a category by sniffing an entry ID. Which _pane_
  lists a command is a separate fact, and `SettingsTab.ownedCommands` is the only place that states it.
- **Generated files are never hand-edited.** `CurrencyData.generated.swift` comes from
  `node Scripts/gen-currencies.js <rates.json>`, and `CountryZoneData.generated.swift` from
  `node Scripts/gen-countries.js`. The currency table only names currencies; nothing converts them.
- **`DesignSystem/Scrolling/EdgeDissolve.swift` and `ThinScrollbar.swift` are off-limits.** Both are
  tuned by eye against the palette's floating bars, so any edit is a visual regression. Needing to touch
  one to fix a scroll bug means the real fix belongs elsewhere.

## Conventions worth knowing up front

- **User-facing text is localized through `Localizable.xcstrings`**: SwiftUI literals as they are,
  `String(localized:)` wherever text travels as a `String`, one literal per sentence. Run
  `./Scripts/sync-strings.sh` after changing any, and translate all eight languages in the same change.
  See [standards.md](docs/standards.md#localization).
- **Every symbol icon comes from the icon pack.** Settings tabs, system actions and built-in commands
  pair an SF Symbol with an `IconTint` in their catalog; a user-made item keeps its symbol and takes its
  feature tab's tint. All draw as `IconTile`. To add one, follow
  [ui.md#adding-an-icon](docs/ui.md#adding-an-icon).
- **A new preference also gets a `SettingsFileKey`** and its binding in `SettingsFileSchema`, so the
  opt-in `settings.json` mirror carries it; the exhaustive switch fails the build until it is bound.
  See [settings-file.md](docs/features/settings-file.md).
- **A type's suffix says what it _is_**: `Store`, `Coordinator`, `Controller`, `Manager`, `Engine`,
  `Policy` and the rest each name a specific responsibility. **Semantic correctness always wins over
  suffix consistency:** pick the suffix that describes the type honestly, add a new one when none fits,
  and never rename a well-named type just to match the table.
  Full table: [standards.md#naming](docs/standards.md#naming).
- **Comments are rare, one line, and explain the _why_**: the gotcha or invariant, never the what.
  **Never two in a row, never extended into a block**: if one line can't carry it, name a function,
  constant or type instead. Cap 100 characters, delete rather than update, and never comment a change
  you just made. Nothing lints this; get it right the first time.
  Full rules: [standards.md#comments](docs/standards.md#comments).
- **Debug builds are their own channel** (`Tachy Dev.app` / `ph.pastelero.tachy.dev`), so a
  local run never shares prefs, caches, TCC grants or the login item with an installed copy. Anything
  newly persisted must stay keyed by `Bundle.main.bundleIdentifier`.
- **XcodeGen owns the project.** `Tachy.xcodeproj` is committed but generated from `project.yml`;
  after editing it, run `xcodegen generate` and commit both. No SwiftPM, and never `Bundle.module`.

## Before you finish

Each item is explained in [testing.md](docs/testing.md#definition-of-done).

- `./Scripts/run-tests.sh` passes.
- The Debug build compiles with **no new warnings**.
- `./Scripts/lint.sh` is clean.
- `grep -rln 'import AppKit\|import SwiftUI\|import Cocoa' Tachy/Features/*/Model/` returns nothing.
- Any doc your change made wrong is fixed in the same commit.
