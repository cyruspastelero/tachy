<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/banner-dark.png">
    <img src="docs/brand/banner-light.png" alt="Tachy. A small macOS launcher that keeps to itself." width="100%">
  </picture>
</p>

<p align="center">
  <a href="https://github.com/cyruspastelero/tachy/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/cyruspastelero/tachy/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 26 or later" src="https://img.shields.io/badge/macOS-26%2B-555">
  <a href="LICENSE"><img alt="License: AGPL-3.0" src="https://img.shields.io/badge/license-AGPL--3.0-555"></a>
</p>

Press a shortcut, type a few letters, and open what you need. Tachy does the everyday launcher jobs
and leaves out the rest, because every feature a launcher carries is one more thing that can read
your clipboard, talk to the internet or run someone else's code.

> **Status: in progress.** There is no release yet. Tachy is being cut down and hardened in the open.
> Screenshots come with the first build.

## What it does

- Finds and opens apps and commands with fuzzy search
- Does maths inline as you type
- Keeps a clipboard history you can search
- Expands text snippets
- Runs system actions such as lock, sleep and empty trash, and asks before the destructive ones
- Lets you bind your own global shortcuts
- Optional AI chat and quick actions through your own endpoint: any OpenAI-compatible server, such as
  a LiteLLM proxy or a local Ollama, with your own key

## What it leaves out

Extensions, plugins and MCP servers, AI tools that run programs on your Mac, dictation, iCloud sync,
calendar, camera, window management, file search, notes, quicklinks, the emoji picker and the
auto-updater. All of it is gone, not just switched off.

## Security

This is the reason Tachy exists, so it comes before features.

- **No network unless you ask for it.** The only connection Tachy makes is to the AI endpoint you add
  yourself. It must be HTTPS, or a server on your own Mac, and your key stays in the Keychain. Removing
  every other network call is the work in progress right now.
- **No third-party code.** No extension runtime and no JavaScript engine, so nothing you install can
  run inside Tachy.
- **Fewer permissions.** No camera, microphone, calendar or iCloud access.
- **Clipboard care.** Copies that password managers mark as secret are never saved. Encrypting
  history and making it opt-in are next on the list.

Found a problem? Please report it privately. See [SECURITY.md](SECURITY.md).

## Build

You need macOS 26 and Xcode 27.

```sh
xcodebuild -project Tinycast.xcodeproj -scheme Tinycast -configuration Debug CODE_SIGNING_ALLOWED=NO build
./Scripts/run-tests.sh
```

The project and scheme still carry their old names until the rename lands. Every push is built and
tested on GitHub's macOS 26 runner.

## Credits

Tachy is built on [Tinycast](https://github.com/abue-ammar/tinycast) by
[Abue Ammar](https://github.com/abue-ammar) and its contributors. The launcher, calculator,
clipboard, snippets, hotkeys, settings and design system all come from their work. Tachy trims it
down and hardens it. Thank you to everyone who built it.

Tachy also carries code and assets from other open-source projects, each listed with its license in
[NOTICE.md](NOTICE.md).

## License

[AGPL-3.0](LICENSE), the same license as Tinycast. Copyright notices for both projects are in
[NOTICE.md](NOTICE.md). Tachy is a separate project and isn't affiliated with or endorsed by Tinycast.
