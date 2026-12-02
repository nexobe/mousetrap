# Security policy

MouseTrap draws a ring around the mouse pointer. It does not use the network, collect data, or ask for any
macOS permission. We still treat security reports seriously.

## Report a problem

Do not open a public issue. Use GitHub's private reporting instead:
[report a vulnerability](https://github.com/nexobe/mousetrap/security/advisories/new)
(**Security → Report a vulnerability** on this repository).

Include the MouseTrap version, your macOS version, the steps to reproduce, and what an attacker can do.
We reply within 3 working days and keep you informed until a fix ships.

## Supported versions

Only the latest release gets security fixes. Release builds are signed with the NEXOBE INC Developer ID and
notarized by Apple. Check a download with:

```sh
spctl -a -vv -t open --context context:primary-signature MouseTrap-<version>.dmg
shasum -a 256 MouseTrap-<version>.dmg   # compare with the SHA-256 on the release page
```

## Scope

In scope: the app (`main.swift`), the build and release scripts, and the release DMG.
Out of scope: a Mac that is already compromised.
