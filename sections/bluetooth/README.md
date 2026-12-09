# Bluetooth

Bluetooth state, devices and pairing for Omarchy. A section of [Deck](../../README.md).

## In Deck

One of [Deck](../../README.md)'s default sections. Deck installs it on its own into
`~/.local/share/deck/sections/bluetooth/`, from `sections/bluetooth/` in this repository, and
updates or removes it on its own from **Sections**. If it is not on the grid, press
**Edit → + Add** and pick Bluetooth.

## How it is built

| File | Role |
| --- | --- |
| `State.qml` | adapter state, device groups, connect and pair |
| `deck/Section.qml` | the five members Deck reads |
| `deck/Page.qml` | the panel content |

Device state comes from Quickshell's `Bluetooth` service. Power and device
actions go through Omarchy's own helpers, `omarchy-bluetooth-power` and
`omarchy-bluetooth-device`, which own the rfkill and trust sequences. Writing
BlueZ properties directly would look correct and fail exactly where it matters.

The footer opens Omarchy's Bluetooth panel for anything this plugin does not
implement.

## Requirements

Omarchy 4.x with BlueZ.

## Licence

Apache-2.0, as Deck.
