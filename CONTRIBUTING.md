# Contributing to MouseTrap

Thanks for helping. Read this before you open a pull request.

## Build

You need macOS 12 or later and the Xcode Command Line Tools (`xcode-select --install`).

```sh
./build.sh          # builds MouseTrap.app (Apple silicon + Intel), ad hoc signed
open MouseTrap.app
```

The app is one file, `main.swift`. The icon is drawn by `icon/make-icon.swift`.

## Rules

- **Keep it small.** No third-party dependencies.
- **No new permissions.** MouseTrap needs no Accessibility, Input Monitoring or Screen Recording permission.
  Do not add one unless it was discussed in an issue first.
- **No network and no data collection.** The app must not open a connection, log input, or store anything
  except its own settings.
- **Accessibility first.** Changes must keep the ring and lines high contrast and easy to see.
- Work on a branch and open a pull request against `main`. Keep each pull request to one change.

## License of contributions

By contributing, you agree that your contribution is licensed under the project's [MIT License](LICENSE).

## Security

Report vulnerabilities privately. See [`SECURITY.md`](SECURITY.md).
