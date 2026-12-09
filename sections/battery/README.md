# Battery

Battery charge limit for Omarchy, a section of [Deck](../../README.md). Omarchy's own battery panel *shows* the charge limit;
this one changes it.

- **Tile:** percentage and the limit. **Tap** turns the limit on (the last value
  you used) or off; **hold** opens the page.
- **Page:** laid out like Omarchy's battery panel, plus two fields —
  **Stop charging at** and **Start charging below** (− / + in 5s; start stays
  below stop) — **Limit on/off**, **100% once** (lifts the limit until the battery is
  full or unplugged, then restores it) and **Pause charging** (hold the current
  level, where the firmware supports `inhibit-charge`).

A gap between the two (the default is 5 points) keeps a laptop that lives on
AC from being topped up every few minutes.

## Requirements

A laptop whose kernel driver exposes
`/sys/class/power_supply/BAT*/charge_control_end_threshold` — ThinkPads
(`thinkpad_acpi`), many ASUS, some Dell/HP/Framework. Without it the page says
so. Checked on a ThinkPad P1 Gen 7.

## In Deck

One of [Deck](../../README.md)'s default sections, installed on its own into
`~/.local/share/deck/sections/battery/` and off the grid by default: press
**Edit → + Add** and pick Battery. Then, once, from the page or a terminal:

```bash
bash ~/.local/share/deck/sections/battery/scripts/install-helper.sh   # needs sudo
```

Writing a threshold needs root. `install-helper.sh` installs
`/usr/local/libexec/omarchy-battery-limit` and the polkit action
`com.mutex-solutions.battery.limit`, which lets the **active local session** run
that one program **without a prompt**: it only takes a stop of 50-100 with a
start below it, or pausing charging, so the worst a caller can do is charge to 100% or hold the
current level. Remove with `install-helper.sh --remove`.

## How it is built

| File | Role |
| --- | --- |
| `State.qml` | reads sysfs every 15 s, calls the helper, runs the "100% once" watch |
| `Model.js` | pure logic (text, icons, restore rule), tested under node |
| `deck/Section.qml`, `deck/Page.qml` | Deck tile and page |
| `system/` | the root helper and the polkit action |

`bash scripts/validate.sh` from Deck's root runs the checks and tests.

## Licence

Apache-2.0, as Deck.
