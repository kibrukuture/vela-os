# Skill: make a Vela OS theme

Use this when adding or changing a desktop theme.

## Where things live

```
vela-os/desktop/lib/theme.vela     the Theme interface and light/dark tokens
vela-os/desktop/lib/themes.vela    the Palette gallery (desktop + terminal + shell)
vela-os/desktop/examples/themes.vela   render assertions for every palette
vela-os/desktop/lib/settings.vela  theme persistence (theme, wallpaper, volume)
```

## The model

- `Theme` holds every desktop color token: background, surface, text,
  textMuted, accent, menu bar color/alpha, dock colors, running dot, and the
  wallpaper gradient.
- `Palette` adds terminal and shell colors on top:
  `interface Palette { name: string; theme: Theme; terminalBackground: number; terminalText: number; terminalAccent: number; shellPrompt: number; }`.

## Adding a theme

1. Increment `paletteCount()` in `desktop/lib/themes.vela`.
2. Add a branch in `themeAt(index)` returning a `Palette` literal. Use
   `withColors(base, wallpaperTop, wallpaperBottom, accent)` to derive from
   `lightTheme()` or `darkTheme()` instead of repeating every token.
3. Keep colors as `0xRRGGBB` numbers; the theme module is the only place
   colors are defined.
4. Extend `desktop/examples/themes.vela`: it loops over every palette and
   asserts the wallpaper, menu bar, terminal and dock pixels. Add a specific
   assertion for anything distinctive in the new theme.
5. `applyPalette(settings, palette)` stores the name and wallpaper in the
   settings so the choice persists.

## Testing

```sh
vela-os/desktop/render-test.sh
```

The example must pass for every palette, including the wraparound case
(`themeAt(paletteCount())` equals the first theme).

## Checklist

- [ ] Tokens defined in one module
- [ ] Palette added to the gallery
- [ ] Render assertions pass for every theme
- [ ] `bun test ./vela` stays green
- [ ] Committed and pushed in `vela-os/`
