# iTerm2 — Tokyo Night + ligatures

[Ghostty](ghostty.md) is the preferred terminal for these dotfiles, but iTerm2
is supported too. This profile gives iTerm2 the same look: **Tokyo Night** colors
and **JetBrainsMono Nerd Font** with programming ligatures.

## What it fixes

- **Ligatures** (`->`, `=>`, `!=`, `>=` …) render as single glyphs.
- **Nerd Font icons** in the prompt (git branch, email, status markers) stop
  showing as boxed `?` missing-glyph placeholders.
- **Tokyo Night** 16-color ANSI palette, matching `config/ghostty/config`.

The root cause of the broken look is iTerm2's stock **Default** profile using
`Monaco 12`, which has neither ligatures nor Nerd Font icons.

## How it's installed

The profile is an [iTerm2 Dynamic Profile](https://iterm2.com/documentation-dynamic-profiles.html):
a single JSON file tracked at `config/iterm2/tokyonight.json`. `install.sh`
symlinks it into iTerm2's support directory (on `gui` profiles — `personal`,
`work`):

```text
config/iterm2/tokyonight.json
  → ~/Library/Application Support/iTerm2/DynamicProfiles/tokyonight.json
```

It is handled in `install.sh` rather than `config/symlinks.map` because iTerm2's
profile directory path contains a space (`Application Support`), which the
whitespace-split map parser can't represent. iTerm2 loads dynamic profiles
**live** — no restart needed.

## One-time: make it the default

Dynamic profiles can't set themselves as the default, so do this once:

**Settings → Profiles → Tokyo Night → Other Actions… → Set as Default**

Then open a new window or tab. (To apply it to the current session without
changing the default: **Session menu → Edit Session… → load the Tokyo Night
profile**, or just open a new tab.)

## Prerequisites

The font ships via `Brewfile.personal`:

```ruby
cask "font-jetbrains-mono-nerd-font"
```

## Customizing

Edit `config/iterm2/tokyonight.json` and iTerm2 reloads it live. The font is set
by its PostScript name:

```json
"Normal Font": "JetBrainsMonoNF-Regular 14",
"Non Ascii Font": "JetBrainsMonoNF-Regular 14",
```

Change the trailing number to resize (e.g. `16`). Colors are sRGB component
floats; keep them in sync with `config/ghostty/config` if you change the theme.
