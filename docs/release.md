# Release

How a build leaves this repo. The local development loop is in [development.md](development.md);
the signing identity is in [signing.md](signing.md).

**Releases are not set up yet.** There is no release workflow, no tag or GitHub Release, no
Developer ID signing, no notarization, no Homebrew cask and no update channel. A build reaches a Mac
only by being built on it.

## Packaging a DMG locally

```sh
./Scripts/build-dmg.sh            # -> build/Tachy-<version>.dmg (version from project.yml)
./Scripts/build-dmg.sh 0.1.1      # -> build/Tachy-0.1.1.dmg
```

It builds a Release `Tachy.app` (bundle id `ph.pastelero.tachy`) signed with `Tachy Self-Signed`
and packs it with `Scripts/make-dmg.sh`. The script stops if that identity is missing; create it
first ([signing.md](signing.md#1-create-the-tachy-self-signed-identity-once)).

The DMG opens as a styled install window: the Applications folder on the left, the app on the right
and an arrow between them. `make-dmg.sh` mounts a writable image, and `Scripts/dmg-layout.swift`
draws the background and writes the volume's `.DS_Store` directly, so packaging never scripts
Finder and runs the same on a headless machine. Finder picks the label colour from the pixels behind
each name, so the light pills under the labels make it draw dark text. The `.DS_Store` bookmark to
the background names the image's own volume, so the layout must happen on the mounted image, not
on the staging folder.

A self-signed DMG is never notarized, so Gatekeeper warns on any other Mac. It is for testing on the
Mac that built it, not for sharing.

## CI

`.github/workflows/ci.yml` runs on pushes to `main` and on pull requests from this repo, on the
`xcode-27` runner. It builds Debug with `CODE_SIGNING_ALLOWED=NO`, runs `./Scripts/run-tests.sh`
with `TACHY_TEST_SKIP="ClipboardTextTests FormInputTests"` (the hosted VM has no Vision OCR or window
server), runs the pure-layer grep, and uploads the build log. Changes that touch only Markdown,
`docs/` or `LICENSE` do not trigger it. It publishes nothing. The rest of the bar in
[testing.md](testing.md#definition-of-done), `lint.sh` included, runs locally.

## Scripts kept for a future pipeline

These came with the fork and are not wired to anything. Each assumes a Developer ID identity and
notary credentials this repo does not have:

- `Scripts/import-signing-identity.sh`: imports a `.p12` into a throwaway CI keychain.
- `Scripts/verify-signature.sh <app>`: asserts the hardened runtime and a timestamped Developer ID
  signature on the app and `ClipboardTextHelper`, no `get-task-allow`, and an entitlement for every
  usage string `Info.plist` declares. A self-signed build fails the Developer ID check by design.
- `Scripts/package-release.sh <app> <dmg>`: packs, signs, notarizes and staples a DMG.
- `Scripts/release-notes.sh`: composes a release body from GitHub's generated notes; it still
  writes a Discord variant and assumes beta and stable tags.

Setting up releases means adding a workflow and updating this page and [signing.md](signing.md) in
the same change. A channel build overrides `TACHY_BUNDLE_IDENTIFIER`, not the target-wide
`PRODUCT_BUNDLE_IDENTIFIER`, and `ClipboardTextHelper`'s `EXECUTABLE_NAME` is pinned so a renamed
product still finds its helper.
