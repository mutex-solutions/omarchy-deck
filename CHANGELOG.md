# Changelog

## 0.1.0

First release.

- Deck section, hidden by default so the connectivity cluster's Tailscale radio
  can hold into its page without a duplicate tile.
- Standalone bar widget with the Tailscale mark and the same page in its popup.
- Status and switch, sign-in, exit nodes (tailnet and Mullvad), machines with
  online state and copy-IP, and account switching.
- The engine is Omarchy's `Service.qml` loaded by URL; no copy of the status
  parsing or the actions.
