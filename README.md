# Deck

A pluggable control surface for the Omarchy bar. One icon opens a panel of
tiles; **click toggles, hold opens that tile's page.**

Deck is an Omarchy **plugin**. What it hosts are **sections**: plain QML
components, each installed on its own from a GitHub repository or from a folder
inside one, with its own version, update and remove. A section is not a plugin:
Omarchy never discovers it, and only Deck reads it. The full interface
is in [`docs/CONTRACT.md`](docs/CONTRACT.md).

## What is in the box

Deck's own sections live in this repository, one folder each, and are installed
on first run:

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
has its own README, CHANGELOG and `deck.json` (its id, title, size and version).

## Install

```bash
omarchy plugin add https://github.com/mutex-solutions/omarchy-deck --enable
```

On first run Deck installs every section above, each on its own, into
`~/.local/share/deck/sections/<id>/`. The panel appears in the bar as `▦`.
`omarchy plugin update mutex-solutions.deck` updates Deck itself; each section
is updated, or removed, from **Sections** (below).

A few sections need a one-time system step, which their page offers when it is
missing: Battery's charge-limit helper and Display's re-detect helper (each a
polkit action, installed with `sudo`), and Calendar's Google sign-in through
`gws`.

### Coming from an older Deck

Deck 0.10 and earlier installed each section as its own plugin
(`mutex-solutions.audio`, …); 0.11.0 carried them inside Deck. Deck sets up the
new layout by itself on its next start; to do it by hand:

```bash
~/.config/omarchy/plugins/mutex-solutions.deck/scripts/deck-sections migrate
omarchy restart shell
```

It installs each section on its own (keeping which ones were on the grid),
reinstalls sections that were added from other repositories the same way, and
removes the old per-section plugins. A plugin or clone with local changes is
left alone.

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
and a `description`. Every section in it names its repository and folder, so a
preset also reinstalls a section that was removed (`scripts/validate.sh`
checks).

## Managing sections

**Sections** (header, next to Edit) lists Deck, then every section on its own
row: its version, where it comes from, and whether its repository has something
newer. A section is only offered an update when **its own folder** changed, so
two sections from one repository update independently.

- **Update** installs that section's latest copy. A copy edited by hand is
  refused (`deck-sections update <id> --force` drops the edits).
- **Remove** deletes the section and its place on the grid. Deck's own sections
  stay on the Add page, so a removed one is one press away.
- **Reload** re-reads the registry and checks again.

### Adding a section from GitHub

A section is a folder with `deck.json` (or just `deck/Section.qml`). It can be a
whole repository or a folder inside one; paste either link on **Sections**, or:

```bash
S=~/.config/omarchy/plugins/mutex-solutions.deck/scripts
$S/deck-add-section https://github.com/acme/omarchy-weather                 # the repository root
$S/deck-add-section https://github.com/acme/deck-extras --path sections/sky  # a folder in it
$S/deck-add-section https://github.com/acme/deck-extras/tree/main/sections/sky
$S/deck-sections list                                                         # what is installed
```

Each repository is fetched once into `~/.local/share/deck/repos/` (a bare
cache), and the section's folder is copied from it into
`~/.local/share/deck/sections/<id>/`. `~/.config/deck/sections.json` records the
repository, folder, commit and version. If the id is already taken by another
section, the new one becomes `<owner>.<id>`. Private repositories work through
your `gh` login.

### Sources: catalogs of sections

A **source** is a catalog: a `catalog.json` listing sections by repo and folder,
like Deck's own [`catalog.json`](catalog.json). Adding one installs nothing; its
sections appear on **Edit → + Add**, ready to add one by one. On **Sections →
Sources**, each catalog shows how many sections it lists and how many are
installed:

- **Apply** installs every section it lists that is not installed yet.
- **Refresh** fetches the catalog again (**Reload** refreshes all of them).
- **Remove** forgets the catalog; sections installed from it stay.

Add one with its repository (`catalog.json` at the root), the repository plus a
folder (second field, or a `…/tree/main/<folder>` link), or the `https://`
address of any `catalog.json`. You can add as many as you like; Deck's own is
always first.

```bash
S=~/.config/omarchy/plugins/mutex-solutions.deck/scripts/deck-sections
$S source-add acme/deck-extras --path catalogs   # add a catalog
$S sources                                       # list them, with counts
$S source-apply acme-extras                      # install all it lists
$S source-refresh acme-extras
$S source-remove acme-extras
```

```json
{ "name": "Acme extras",
  "sections": [ { "id": "sky", "title": "Sky", "icon": "☁", "description": "Clouds",
                  "repo": "https://github.com/acme/deck-extras", "path": "sections/sky" } ] }
```

### Writing a section

1. Copy [`sections/example`](sections/example) to `sections/<name>`, change the
   five members in `deck/Section.qml`, and set `deck.json` (id, title, icon,
   description, files, default size, version).
2. Optional: edit `deck/Page.qml` for a detail view, or delete it.
3. To offer it on the Add page, add it to `catalog.json` with `repo` and `path`
   (and `"default": true` to install it on first run). `bash scripts/validate.sh`
   checks both files.

The host does not change. If adding a section ever requires editing `qml/`, the
contract is wrong. That is the property this repo exists to protect.

To publish a section without sending it here, put the same folder in a
repository of your own, as its root or a folder in it, and add it as above. A
repository with a `catalog.json` of the same shape can be added on **Sections**
as a source, so its sections appear on the Add page.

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
