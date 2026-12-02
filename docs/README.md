# Tachy documentation

Start with [`AGENTS.md`](../AGENTS.md) at the repo root. It is the short version, and it links here for
anything that needs more than a line.

Each document below has one job and one trigger: the change that obliges you to edit it. A document that
contradicts the code is a defect, so fix it in the commit that made it wrong.

| Document                           | Covers                                                                                                  | Edit it when                                    |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------- | ----------------------------------------------- |
| [architecture.md](architecture.md) | How the app is wired: the layers, who owns what, the windows, the Observation model, the folder tree    | a layer boundary, an owner, or the tree changes |
| [standards.md](standards.md)       | How code here is written: posture, naming, style, concurrency, performance budgets, comments            | a convention changes, or a check is added       |
| [testing.md](testing.md)           | How to verify a change: the definition of done, the harnesses, purity checks, budgets, the manual sweep | a harness moves, or a budget changes            |
| [development.md](development.md)   | The local loop: setup, build, dev channel, editor, format/lint, generated data                          | the local toolchain changes                     |
| [release.md](release.md)           | Local DMG packaging, what CI does, and the fact that releases are not set up yet                        | the pipeline changes                            |
| [signing.md](signing.md)           | The self-signed identity every build uses, the hardened runtime and its entitlements                    | the signing setup changes                       |
| [ui.md](ui.md)                     | The design system: tokens, panel chrome, row grammar, glass, dialogs and HUDs                           | a token or a presentation rule changes          |
| [migrations.md](migrations.md)     | One-shot repairs of persisted state, and when each is deleted                                           | a migration is added or deleted                 |
| [not-planned.md](not-planned.md)   | Requests declined on purpose, and why                                                                   | a request is declined, or a decision reverses   |

## Features

One document per feature, covering its invariants and internals. A few span more than one source
folder, such as `palette.md`, which covers `Tachy/Palette/`. Every one of them **must**
open with an `## Invariants` section; read it before changing anything in that area.

[palette](features/palette.md) ·
[launcher](features/launcher.md) ·
[AI providers and chat](features/ai.md) ·
[quick actions](features/quick-actions.md) ·
[clipboard](features/clipboard.md) ·
[calculator](features/calculator.md) ·
[snippets](features/snippets.md) ·
[hotkeys](features/hotkeys.md) ·
[settings file](features/settings-file.md)

## Contributing

[`CONTRIBUTING.md`](../CONTRIBUTING.md) covers the workflow: what to open, what to test, what a PR needs.
[`SECURITY.md`](../SECURITY.md) covers vulnerability reports.
