# Security

## Reporting a problem

Please report privately: go to the **Security** tab of this repository and choose **Report a
vulnerability**. Don't open a public issue for it.

Include your macOS version, the Tachy commit or version, the steps to reproduce it and what an
attacker could do with it. If an AI tool found the problem, say so, and check it yourself first.

We'll reply as soon as we can and keep you posted until it's fixed.

## What we care about most

- **Clipboard history**: anything that saves a copy it shouldn't, or exposes history on disk.
- **Network**: Tachy should never reach the network. Any path that does is high severity.
- **Accessibility and keyboard access**: anything that widens what the paste or snippet permissions
  allow, or captures keystrokes it shouldn't.
- **Settings file**: a settings change that grants a capability or runs a command.

Out of scope: attacks that already need code execution or admin rights on the Mac.

## Supported versions

Only the latest commit on `main` until the first release.
