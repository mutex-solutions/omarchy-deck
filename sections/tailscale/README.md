# Tailscale

Tailscale status, the machines on the tailnet, exit-node selection and account
switching for Omarchy. Works as a bar widget or as a section inside
[Deck](https://github.com/mutex-solutions/omarchy-deck).

The engine is **Omarchy's own `Service.qml`**, loaded at runtime from the stock
Tailscale panel. Nothing about status parsing, login or exit-node selection is
copied: an Omarchy update reaches this plugin without a merge. This repository
owns only the shape the tile and page read, and the UI.

## Standalone

```bash
omarchy plugin add https://github.com/mutex-solutions/omarchy-tailscale --enable
```

The bar shows the Tailscale mark, struck through when disconnected. Click opens
the panel.

## Inside Deck

Add the section to Deck's registry:

```json
{ "id": "tailscale", "title": "Tailscale",
  "file": "/home/YOU/.config/omarchy/plugins/mutex-solutions.tailscale/deck/Section.qml",
  "page": "/home/YOU/.config/omarchy/plugins/mutex-solutions.tailscale/deck/Page.qml",
  "hidden": true }
```

`"hidden": true` is deliberate. The connectivity cluster's Tailscale radio
holds into this page, so a separate tile would be a second control for the
same radio. The section is still instantiated, which is what lets the page
receive its live state.

## What the page does

- One switch for the connection, with the real status line under the name.
- **Sign in** when the device needs authorization.
- **Exit nodes**: the tailnet's nodes, plus Mullvad regions when the tailnet
  offers them. Tapping the active node disconnects it.
- **Machines**: every peer, with its OS, IP and online dot. Tapping a machine
  copies its IPv4 address.
- **Accounts** when more than one is available.

## How it is built

| File | Role |
| --- | --- |
| `State.qml` | loads the upstream `Service.qml` by URL; forwards status, peers, exit nodes, accounts, and the actions |
| `deck/Section.qml` | the five members Deck reads, forwarded to `State` |
| `deck/Page.qml` | the panel content, bound to `state` |
| `Panel.qml` | the standalone bar widget and its popup |
| `TailscaleIcon.qml` | the mark, copied from Omarchy's own plugin (MIT) |

`scripts/check-upstream.sh` fails if the upstream file or any member this
plugin reads moves. Run it after an Omarchy update.

## Prior art and credit

- Omarchy's `panels/tailscale` plugin: `Service.qml` (used at runtime), and the
  Tailscale mark (copied, MIT).
- [Deck](https://github.com/mutex-solutions/omarchy-deck): the section contract.

## Requirements

Omarchy 4.x with the stock Tailscale panel installed (the `Service.qml` this
plugin loads) and the `tailscale` CLI.

## Licence

MIT. See [LICENSE](LICENSE).
