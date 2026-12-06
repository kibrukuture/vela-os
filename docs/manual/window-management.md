# Window management

Windows are modeled, hit-tested, moved and resized entirely in Vela.

## Code

```
vela-os/desktop/lib/wm.vela           window list, focus, stacking, workspaces
vela-os/desktop/lib/interaction.vela  hit tests, press/drag/release, resize, snap
vela-os/desktop/lib/decorations.vela  rounded frame, title bar, traffic lights
```

## The model

- `ManagedWindow` carries id, title, geometry, minimized and workspace.
- `WindowManager` holds `Vec<ManagedWindow>`, the focused id, the next id, the
  current workspace and drag state.
- Windows are drawn per workspace; the focused window is painted last so it
  stacks on top.

## Interaction

`pressWindow` resolves the topmost window, runs the traffic-light action
(close/minimize/maximize), focuses it and starts a drag or resize.
`updateDrag` moves the window (snapping to halves at the screen edges) or
resizes it from the grabbed edge or corner with a 120x80 minimum.
`releaseWindow` ends the gesture.

## Verifying

```sh
bun run vela/src/cli.ts run vela-os/desktop/tests/window_test.vela
vela-os/desktop/render-test.sh
```
