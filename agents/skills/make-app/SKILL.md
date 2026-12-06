# Skill: make a Vela OS app

Use this when adding an app to the Vela OS desktop.

## Where things live

```
vela-os/desktop/lib/<app>.vela      the app model and view
vela-os/desktop/tests/<app>_test.vela   a Vela test program for the pure logic
vela-os/desktop/examples/<app>.vela     a render example (asserts pixels, saves a PNG)
vela-os/desktop/render-test.ts          add the example here to run it in the suite
```

## The shape of an app

1. A state interface, e.g. `interface Editor { text: string; found: number; }`.
2. Pure transitions that take the state and return a new one:
   `fn insertText(editor: Editor, text: string): Editor { ... }`.
3. A view that takes plain values (numbers, strings, small enums) and draws
   through `vela-ui` / the `ui` shim:
   `fn drawEditor(w: Window, x: number, y: number, width: number, height: number, ...)`.
4. Register it in `vela-os/desktop/lib/apps.vela` (`defaultApps`) if it belongs
   in the dock, and (when the desktop session should open it) in the session.
   The dock has 14 slots; the session passes that count to `drawDesktop` and
   `dockHit`, so changing it means updating `vela-os/vm/qmp-drive.ts` click
   coordinates too.

## Vela ownership rules that shape UI code

- Interfaces, enums, strings, `Vec`, `Map` and `Set` are move-only: a function
  that takes one consumes it. Chain with `value = next(value);`.
- Reading a field (`value.x`) never moves `value`, so pass fields as numbers
  to helpers instead of passing the whole struct when you need it again.
- An early `return value;` inside a branch moves it for the rest of the
  function: restructure so there is one exit, or return a fresh literal.
- A local variable must never share a name with any top-level function in the
  linked program (the C backend resolves identifiers by name); prefix locals
  (`powerWidth`, not `menuWidth`).

## Testing

```sh
# pure logic, runs on the host
bun run vela/src/cli.ts run vela-os/desktop/tests/<app>_test.vela

# pixels, runs in Docker with the SDL dummy driver
vela-os/desktop/render-test.sh
```

In the test program, use `expect(condition, "message")` helpers that call
`exit(1)` on failure. In a render example, draw, then assert exact pixel
colors (capture the expected colors before drawing if drawing consumes the
state), and save a PNG for inspection.

## Checklist

- [ ] App model and view in `desktop/lib/`
- [ ] Logic test passes
- [ ] Render example added to `render-test.ts` and passes
- [ ] Registry/dock entry if it is a desktop app
- [ ] `bun test ./vela` stays green
- [ ] Committed and pushed in `vela-os/`
