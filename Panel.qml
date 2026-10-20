import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons

// Standalone bar widget. Click opens the panel; the same page Deck renders is
// shown inside it, bound to this widget's own State.
Panel {
  id: root

  moduleName: "mutex-solutions.tailscale"
  ipcTarget: "mutex-solutions.tailscale"

  readonly property var state: stateLoader.item

  // The page's refresh loop asks whether it is on screen; inside this popup
  // that is the popup's own open state.
  readonly property QtObject pageHost: QtObject {
    readonly property bool open: root.opened
    function close() { root.close() }
    function notify(text) { console.log("tailscale:", String(text)) }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Loader {
    id: stateLoader
    source: "State.qml"
  }

  Item {
    id: button
    anchors.fill: parent
    implicitWidth: mark.width
    implicitHeight: mark.height

    TailscaleIcon {
      id: mark
      anchors.centerIn: parent
      iconSize: Style.font.icon
      color: root.state && root.state.active
        ? (root.bar ? root.bar.foreground : Color.foreground)
        : Util.alpha(root.bar ? root.bar.foreground : Color.foreground, 0.55)
      crossed: root.state ? !root.state.active : false
      warning: root.state ? root.state.needsLogin : false
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(Math.min(content.implicitHeight, Style.space(560)), Style.space(640))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onActivateRequested: root.close()
    }

    ScrollView {
      id: scroll
      anchors.fill: parent
      clip: true
      ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
      ScrollBar.vertical.policy: ScrollBar.AlwaysOff

      Column {
        id: content
        width: scroll.availableWidth
        spacing: Style.space(10)

        Item {
          width: parent.width
          height: Style.space(24)

          Text {
            id: headerGlyph
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "⬡"
            color: Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.title
          }

          Text {
            anchors.left: headerGlyph.right
            anchors.leftMargin: Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            text: "Tailscale"
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.title
            font.bold: true
          }
        }

        Rectangle {
          width: parent.width
          height: 1
          color: Util.alpha(Color.foreground, 0.12)
        }

        // Built only while the popup is open, so the page refresh timer is
        // bounded by the popup's lifetime.
        Loader {
          id: pageLoader
          width: parent.width
          active: root.opened
          source: "deck/Page.qml"
          onLoaded: {
            if (!item) return
            item.host = root.pageHost
            item.state = root.state
          }
        }
      }
    }
  }

  onStateChanged: if (pageLoader.item) pageLoader.item.state = root.state

  onOpenedChanged: {
    if (root.opened && root.state) root.state.refresh(true)
  }
}
