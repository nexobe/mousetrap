# Releasing MouseTrap

How a signed, notarized MouseTrap DMG is built and published. Everything runs on the release Mac.
Nothing in the repository holds a secret, and GitHub Actions only builds; it signs nothing.

| Piece | Where it lives |
| --- | --- |
| Developer ID Application certificate and private key | Login keychain of the release Mac |
| Notary credentials (App Store Connect API key) | The `asc` CLI's keychain profile (default), or a `notarytool` keychain profile |

## 1. One-time setup

You need the Xcode Command Line Tools and a Developer ID Application certificate. Check it:

```sh
security find-identity -v -p codesigning
#   "Developer ID Application: NEXOBE INC (TV289JZ58M)"
```

`release.sh` uses this identity by default. Set `SIGN_ID` to release under another one.

### Notary credentials

**Default: the `asc` CLI.** If `~/.local/asc5/asc` exists (or `ASC` points to another binary), `release.sh` runs

```sh
asc notarization submit --file <file> --wait --timeout 30m --output json
```

for the zipped app and then for the DMG, and requires `"status": "Accepted"`.

**Fallback: `xcrun notarytool`.** Store credentials once, typing the app-specific password at the prompt so it
is not saved in shell history:

```sh
xcrun notarytool store-credentials mousetrap-notary --apple-id "<Apple ID>" --team-id TV289JZ58M
```

## 2. Making a release

From a clean, committed checkout:

```sh
VERSION=1.0.1 ./release.sh --notarize
```

It does, in order:

1. Builds a universal app (Apple silicon and Intel, macOS 12 or later).
2. Signs it with the hardened runtime and a secure timestamp.
3. Zips it, notarizes the zip, and staples the ticket to the app.
4. Builds the styled DMG (`scripts/dmg/make-dmg.sh`), signs it, notarizes it, and staples it.
5. Checks both with `spctl` and prints the DMG's SHA-256.

Without `--notarize`, it builds and signs only, and sends nothing to Apple.

The first run of `make-dmg.sh` asks to let the terminal control Finder, to save the DMG window layout.
Without that permission the DMG still works, only without the layout.

## 3. Publishing

1. Tag the commit: `git tag v1.0.1 && git push origin v1.0.1`.
2. Create a GitHub Release for the tag. Attach `dist/MouseTrap-1.0.1.dmg` and put its SHA-256 in the notes.
