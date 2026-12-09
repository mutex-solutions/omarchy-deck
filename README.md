# Deck

A pluggable control surface for the Omarchy bar. One icon opens a panel of
tiles; **click toggles, hold opens that tile's page.**

Deck is an Omarchy **plugin**. What it hosts are **sections**: plain QML
components listed in `sections.json`. A section is not a plugin. It has no
manifest, Omarchy never discovers it, and only Deck reads it. The full interface
is in [`docs/CONTRACT.md`](docs/CONTRACT.md).

## What is in the box

Every section lives in this repository, one folder each:

| Section | Folder | On the grid by default |
|---|---|---|
| Audio: output, microphone, per-app streams, EQ | [`sections/audio`](sections/audio) | yes |
| Display: arrangement, resolution, scale, brightness | [`sections/display`](sections/display) | yes |
| Sessions: move windows and workspaces between displays | [`sections/sessions`](sections/sessions) | yes |
| Night light | [`sections/nightlight`](sections/nightlight) | yes |
| Lid Awake: keep working with the lid shut | [`sections/lid-awake`](sections/lid-awake) | yes |
| Calendar: Google Calendar agenda and month | [`sections/calendar`](sections/calendar) | yes |
| Wi-Fi | [`sections/wifi`](sections/wifi) | no |
| Bluetooth | [`sections/bluetooth`](sections/bluetooth) | no |
| Tailscale: tailnet, machines, exit nodes | [`sections/tailscale`](sections/tailscale) | no |
| Connectivity: the radios as one 2x2 block, plus Airplane | [`sections/connectivity`](sections/connectivity) | no |
| Battery: charge limit | [`sections/battery`](sections/battery) | no |

Sections that start off the grid are one tap away on the Add page. Each folder
has its own README and CHANGELOG.

## Install

```bash
omarchy plugin add https://github.com/mutex-solutions/omarchy-deck --enable
```

That is the whole install: every section above comes with it, and
`omarchy plugin update mutex-solutions.deck` updates all of them. The panel
appears in the bar as `▦`.

A few sections need a one-time system step, which their page offers when it is
missing: Battery's charge-limit helper and Display's re-detect helper (each a
polkit action, installed with `sudo`), and Calendar's Google sign-in through
`gws`.

### Coming from the separate repositories

Deck 0.10 and earlier installed each section as its own plugin
(`mutex-solutions.audio`, …) and wrote their paths into
`~/.config/deck/sections.json`. After updating Deck, run once:

```bash
~/.config/omarchy/plugins/mutex-solutions.deck/scripts/deck-sections migrate
omarchy restart shell
```

It drops those registry entries (keeping which sections were on the grid) and
removes the old per-section plugins. A plugin clone with local changes is left
alone.

### Where the icon sits

Deck is enabled at the end of the bar's right section, which is the screen corner.
To move it:

```bash
scripts/deck-bar-position corner              # last icon, the corner (the install default)
scripts/deck-bar-position start               # first icon of the right section
scripts/deck-bar-position before omarchy.power
scripts/deck-bar-position show                # current order, to pick an id from
```

It wraps `omarchy bar move`, so the bar updates live. The position is stored in
`~/.config/omarchy/shell.json`, not in Deck.

## Keyboard

The cursor appears when you first navigate, and follows the section id rather than
its model index, so dragging or resizing does not move focus to another control.

| Key | Action |
| --- | --- |
| Arrows or H/J/K/L | Move spatially across the actual mixed-size grid |
| Enter or Space | The tile's click action (toggle, or open when it has no toggle) |
| O | Open the selected section's page without toggling it |
| E | Begin a staged edit |
| M | Open Sections |
| A | Open Add while editing |
| S | Save the staged layout |
| Delete or X | Remove the selected tile while editing (staged until Save) |
| Ctrl+Up/Down | Move the selected tile vertically while editing |
| Esc | Cancel an input, step back a view, cancel a staged edit, or close |
| Tab / Shift+Tab | Switch to Omarchy's neighbouring panel, as in stock panels |

Text fields take over keys while focused. Escape cancels Wi-Fi credentials and
clears Tailscale search; in other forms it first leaves the editor. Up/Down scroll
long pages and manager views.

## Arranging the grid

Outside edit mode the grid is a control surface: tap toggles, hold opens the
section's page. Nothing can be added, removed, resized or moved.

**Edit** is staged. The header shows **+ Add**, **Cancel** and **Save**; the
canvas and every change are previews until Save writes `layout.json`. Cancel
or clicking outside the panel discards the staged layout and restores the last
saved one.

Inside edit mode:

- **Drag a tile to any cell.** The grid is four columns wide and as tall as it
  needs to be. The landing slot snaps to the cells under the pointer.
- **Hold a tile** to open its size choices without opening the section itself.
- A tile dropped over another one **displaces** it: the overlapped tile moves
  to the first free cells, so a `1x1` can take a cell inside a `2x2` or `2x1`
  area. This is what makes a 2x2 block of four individual `1x1` tiles possible.
- **`×`** removes a tile; **Save** writes the layout; **Cancel** discards it.
  **+ Add** opens the catalogue.
- Choosing a size keeps the tile's cell if the new size fits, otherwise it
  finds the first free cells.

Positions are stored per section as `col`/`row` in
`~/.config/deck/layout.json`; the linear `order` is only the seed for tiles
that have never been placed. Sections already on the deck are listed on the
add page too, so choosing a size resizes in place. A custom tile keeps its own
buttons clickable in edit mode; drag it by the grip in its top-left corner.

A registry entry marked `"hidden": true` is only a default: it can be placed
from the add page and stays instantiated either way so its page is reachable.

### Presets and sharing

The add page ends with **Share this deck**. Its **Presets** row applies a
ready-made layout in one press, so a new deck does not have to be built tile by
tile:

| Preset | What it shows |
|---|---|
| Default | the deck as it comes: audio, display, sessions, night light, lid awake, calendar |
| ThinkPad P1 Gen 7 | the radios as one 2x2 Connectivity block, a 2x2 calendar, airplane and battery |
| XPS 13 | each radio as its own 1x1 tile, the controls at 2x1, sessions and calendar full width |
| Connectivity block | the Connectivity block next to the controls |

A preset opens Edit mode with the new grid, so it can be adjusted, saved or
cancelled. **Export** writes your own deck to `~/.config/deck/deck-layout.json`
(order, sizes and each added section's repository); **Import** applies a file
someone else exported and installs the sections it needs first. From a shell:

```bash
scripts/deck-layout presets              # list them
scripts/deck-layout import p1-gen7       # a preset, by name
scripts/deck-layout import ~/their.json  # a shared file
```

A preset is a file in `presets/` in the format Export writes, plus a `title`
and a `description`; it may only use built-in sections (`scripts/validate.sh`
checks).

## Managing sections

**Sections** (header, next to Edit) lists Deck with its built-in sections as
one row, then each section added from another repository, with its version and
whether GitHub has a newer one. **Reload** re-reads the registry and re-checks.
**Update** pulls (a clone with local changes is refused); **Remove** takes an
added section off the deck and deletes its clone. Built-in sections are taken
off the grid with `×` in Edit instead. Paste a GitHub link on the same page to
add a section.

### Adding a section

1. Copy [`sections/example`](sections/example) to `sections/<name>` and change
   the five members in `deck/Section.qml`.
2. Optional: edit `deck/Page.qml` for a detail view, or delete it.
3. Add an entry to `sections.json` (`bash scripts/validate.sh` checks it).
4. `omarchy restart shell`.

The host does not change. If adding a section ever requires editing `qml/`, the
contract is wrong. That is the property this repo exists to protect.

To publish a section without sending it here, put the same folder in a
repository of your own and add it with `deck-add-section` (above).

## What the host does and does not do

**Does:** the popup, the grid (half-width and full-row tiles), click-vs-hold,
page swap and back, theme via `qs.Commons` (`Style`, `Color`, `Util`), error
isolation per loader.

**Does not:** know anything about what a section controls, cache section state,
isolate sections from each other (one QML engine), or discover sections
automatically. The registry is explicit, so a half-written section cannot appear.

## Requirements

- Omarchy 4.x (Quickshell shell)

## Localization

`i18n/en.json` is the fallback catalog. Deck reads it through Omarchy's
`Translations` service, so adding another language as `i18n/<code>.json` follows
Setup > Language without a shell restart. Keep new display strings in the catalog
and their lookups inside QML bindings.

## Licence

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE): the few third-party parts it lists stay under MIT.
