# Contributing

Thanks for wanting to help. Tachy stays small on purpose, so please open an issue before you build a
new feature. A clean patch can still be turned down if the feature isn't worth what it adds.

## The bar for a change

- **Security first.** No network code, no third-party code at runtime, and no new permission without a
  very good reason written in the pull request.
- **It builds and the tests pass.** CI builds every push on macOS 26 with Xcode 27. Locally:
  `./Scripts/run-tests.sh`, `./Scripts/lint.sh` and a Debug build.
- **New logic comes with a test** in `Tests/`.
- **Visual changes come with a before and after** recording.
- **You understand every line**, and you say if an AI tool helped.

## Code style

Read [AGENTS.md](AGENTS.md) and [docs/standards.md](docs/standards.md). Commit messages follow
`type: what changed`, for example `fix: skip concealed clipboard items`.

## Security issues

Not in the issue tracker. See [SECURITY.md](SECURITY.md).

## License

AGPL-3.0. By contributing you agree your work is released under the same license.
