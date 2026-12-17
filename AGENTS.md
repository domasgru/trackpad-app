# Trackpad App

`docs/architecture.md` holds the core decisions, and `make` lists the project's commands.

- **Quick gate**: `make test`, the per-change check. It builds and tests the `LauncherKit` package only.
- **Full gate**: `make gate`: the quick gate, then a build of the app target, without opening it. The final line says "gate: all green" only when both pass.

## Tests

- **No test registers an app with Launch Services**, the database behind Open With, System Settings and iCloud Drive: macOS never takes a test's entry out, and on 2026-12-16 such tests in another project broke the whole database. Opening an app, trashing it, replacing it with `replaceItemAt` (as the administrator's script does), and asking its icon or content type all register an `.app`, and only an `.app`. So a test mounts no disk image, and one that does any of these names its bundle `BundleFixture.unregisteredName`, and starts a program with `BundleFixture.launch`, never `open`. A script that builds or unpacks an app runs `Scripts/unregister.sh` on it as it ends, in a `trap`. `SourcePolicyTests` fails on either; add a newly found API to its `keptOutOfTests`.
