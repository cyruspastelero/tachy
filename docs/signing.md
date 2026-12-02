# Signing

Every build signs with a **stable self-signed identity** called `Tachy Self-Signed`. Keeping the
_same_ identity on every build is what makes macOS remember the Accessibility permission across
rebuilds; ad-hoc signing changes every build and macOS forgets the grant. Each contributor creates
their own, once (§1). CI builds with `CODE_SIGNING_ALLOWED=NO` and needs none.

There is no Developer ID identity, no notarization and no signing secret in this repo. See
[release.md](release.md).

## 1. Create the `Tachy Self-Signed` identity (once)

Run these in a terminal. They generate a self-signed code-signing certificate and import it into your
login keychain:

```sh
# Generate a self-signed code-signing cert (10-year, codeSigning use).
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -keyout /tmp/tc-key.pem -out /tmp/tc-cert.pem \
  -subj "/CN=Tachy Self-Signed" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning"

# Bundle it as a .p12 (the non-empty password keeps `security import` happy).
openssl pkcs12 -export -inkey /tmp/tc-key.pem -in /tmp/tc-cert.pem \
  -name "Tachy Self-Signed" -out /tmp/tc.p12 -passout pass:tachy

# Import into the login keychain so codesign can use it without prompting.
security import /tmp/tc.p12 -k ~/Library/Keychains/login.keychain-db \
  -P tachy -A -T /usr/bin/codesign

rm -f /tmp/tc-key.pem /tmp/tc-cert.pem /tmp/tc.p12
```

Verify it's there:

```sh
security find-identity -p codesigning | grep "Tachy Self-Signed"
```

Now local builds (Xcode, VS Code F5, `xcodebuild`) sign with it, and you grant Accessibility once.

## 2. Using a different identity for Debug

`project.yml` names `Tachy Self-Signed` with manual signing. Debug builds of both targets also read
`Config/Tachy.xcconfig`, which includes an optional, git-ignored `Config/Local.xcconfig`: set
`CODE_SIGN_IDENTITY` (and a `DEVELOPMENT_TEAM`, if the identity has one) there to sign your local
builds with your own certificate without touching the project. Release builds ignore it.

## Hardened runtime

**Release only**, on both targets: `ENABLE_HARDENED_RUNTIME: YES` (notarization would require it). Debug
must stay without it: hardened runtime turns on library validation, and Xcode's
`Tachy Dev.debug.dylib` is refused at launch because a self-signed identity carries no Team ID for
the loader to match. The flag is not part of the designated requirement, so turning it on costs no
Accessibility grant. Each entitlement in `Tachy/Tachy.entitlements` earns its place:

| Entitlement                                         | Without it                                                                                                                                                               |
| --------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `com.apple.security.automation.apple-events`        | Every Apple event is refused with `-1743` and no prompt; the System Events–driven system actions die silently                                                         |

**A usage string is not enough under the hardened runtime.** `tccd` checks the matching entitlement
_before_ it prompts, and without it logs "requires entitlement … but it is missing" and denies on the
spot: no dialog, no error, status still `.notDetermined`. A grant saved before the hardened runtime
arrived keeps working, since `tccd` does not re-check it, which is why this surfaces only on fresh
installs. Adding a protected resource therefore means adding its usage string _and_ its entitlement.

`RESOURCE_ENTITLEMENTS` in `Scripts/verify-signature.sh` maps every protected resource's usage string
to its entitlement, including resources Tachy does not use. That grants nothing; only
`Tachy.entitlements` does, and a row whose usage string `Info.plist` doesn't declare is skipped.

Nothing else is needed: every `dlopen` loads an Apple system framework (IOKit, SkyLight,
IOBluetooth and the like), which library validation accepts, so it is left on. Bluetooth has no
hardened-runtime entitlement.

`./Scripts/verify-signature.sh <path-to-.app>` checks the runtime flag on the app _and_
`ClipboardTextHelper`, an intact nested seal, no `get-task-allow`, and an entitlement for every
usage string `Info.plist` declares. It also demands a timestamped Developer ID signature, so on a
self-signed build that one check fails by design; nothing runs the script today
([release.md](release.md#scripts-kept-for-a-future-pipeline)).

## Quarantine

Nothing Tachy builds is notarized. A `build-dmg.sh` DMG or an app copied to another Mac opens only
after the user overrides Gatekeeper, so share source, not builds, until releases exist.
