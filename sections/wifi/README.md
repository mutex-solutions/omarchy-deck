# Wi-Fi

Wi-Fi status, networks and connection for Omarchy. A section of [Deck](../../README.md).

## In Deck

One of [Deck](../../README.md)'s default sections. Deck installs it on its own into
`~/.local/share/deck/sections/wifi/`, from `sections/wifi/` in this repository, and
updates or removes it on its own from **Sections**. If it is not on the grid, press
**Edit → + Add** and pick Wi-Fi.

## How it is built

| File | Role |
| --- | --- |
| `State.qml` | enabled state, device, networks, connect and join |
| `deck/Section.qml` | the five members Deck reads |
| `deck/Page.qml` | the panel content |

State comes from Quickshell's `Networking` service, the same one the stock
Omarchy network panel reads, so there is no helper and no polling.

Scanning is enabled only while the UI is open: the device does not populate its
network list otherwise, and a scanner running behind a closed panel is waste.

The footer opens Omarchy's own network panel for the long tail this plugin does
not implement, such as enterprise authentication.

## Requirements

Omarchy 4.x with NetworkManager.

## Licence

Apache-2.0, as Deck.
