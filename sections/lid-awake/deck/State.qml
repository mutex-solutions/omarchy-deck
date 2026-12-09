import QtQuick
import Quickshell
import Quickshell.Io

// Lid Awake state, as a Deck section.
//
// The helper is the source of truth: the widget re-reads it rather than caching
// a toggle, because the inhibitor can be released by logind or from a terminal.
Item {
  id: s

  property bool enabled: false

  readonly property bool active: enabled
  readonly property string label: "Lid Awake"
  readonly property string detail: enabled ? "lid ignored" : "off"
  readonly property string icon: "󰌢"

  // The Hyprland lid binding calls ~/.local/bin/agent-mode by name, so the
  // helper must be on PATH. Install it from this section's own bin/ on load:
  // idempotent, and only when it differs, so a running inhibitor is not
  // disturbed on every shell start.
  readonly property string bundledHelper: String(Qt.resolvedUrl("../bin/agent-mode")).replace("file://", "")
  readonly property string helperPath: Quickshell.env("HOME") + "/.local/bin/agent-mode"

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  function toggle() {
    if (!toggleProc.running) toggleProc.running = true
  }

  Process {
    id: bootstrap
    command: ["bash", "-c", "cmp -s \"$1\" \"$2\" || install -Dm755 \"$1\" \"$2\"",
              "lid-awake", s.bundledHelper, s.helperPath]
    onExited: s.refresh()
  }

  Process {
    id: statusProc
    command: [s.helperPath, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          s.enabled = JSON.parse(text || "{}").enabled === true
        } catch (e) {
        }
      }
    }
  }

  Process {
    id: toggleProc
    command: [s.helperPath, "toggle"]
    onExited: settleTimer.restart()
  }

  Timer {
    id: settleTimer
    interval: 250
    onTriggered: s.refresh()
  }

  FileView {
    path: Quickshell.env("HOME") + "/.local/state/agent-mode"
    watchChanges: true
    printErrors: false
    onFileChanged: s.refresh()
  }

  Timer {
    interval: 30000
    running: true
    repeat: true
    onTriggered: s.refresh()
  }

  Component.onCompleted: bootstrap.running = true
}
