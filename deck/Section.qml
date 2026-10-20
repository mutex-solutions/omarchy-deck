import QtQuick

// Deck adapter. The tile is hidden in the registry: the connectivity cluster's
// Tailscale radio holds into this page, so a second tile would be a second
// control for the same radio. The members still exist, which is what lets Deck
// instantiate the section and hand its page the same live state.
Item {
  id: s

  readonly property var state: stateLoader.item

  readonly property bool active: state ? state.active : false
  readonly property string label: state ? state.label : ""
  readonly property string detail: state ? state.detail : ""
  readonly property string icon: state ? state.icon : ""

  function toggle() {
    if (state) state.toggle()
  }

  Loader {
    id: stateLoader
    source: "../State.qml"
  }
}
