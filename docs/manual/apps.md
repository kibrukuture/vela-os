# Apps and the app registry

Apps are Vela code, registered in one place and drawn through `drawAppContent`.

## Code

```
vela-os/desktop/lib/apps.vela          AppInfo registry, window→app map, views
vela-os/desktop/lib/calculator.vela    calculator state and view
vela-os/desktop/lib/editor.vela        editor buffer, find and view
vela-os/desktop/lib/files.vela         file manager model and view
vela-os/desktop/lib/settings_app.vela  settings model and view
vela-os/desktop/lib/terminal_ui.vela   PTY terminal, tabs and scrollback
vela-os/desktop/lib/package_center.vela  apk package center
vela-os/desktop/lib/palette.vela       command palette
```

## The registry

`defaultApps()` lists the 14 dock apps (terminal, calculator, editor, files,
settings, clock, browser, mail, player, images, PDF, archive, screenshot,
code) with their title, icon color and launch command. `appPackage(appId)`
names the apk package for the installable ones. `AppWindow` entries map window
ids to apps so the session knows what to draw inside each window.

## Installable apps

Checked in the Alpine repos: thunderbird, mpv, loupe, zathura, file-roller,
grim and helix are packaged; VS Code OSS is not, so the Code entry uses
helix. The root is read-only, so installing them at runtime does not work and
does not survive a reboot (see the README); add them to the ISO rootfs instead.

## Verifying

```sh
bun run vela/src/cli.ts run vela-os/desktop/tests/calculator_test.vela
bun run vela/src/cli.ts run vela-os/desktop/tests/editor_test.vela
bun run vela/src/cli.ts run vela-os/desktop/tests/files_test.vela
vela-os/vm/apps-test.sh
```
