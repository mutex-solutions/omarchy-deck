import QtQuick
import qs.Commons

// Tailscale page, rendered by Deck and by this plugin's own popup.
//
// All of the system work happens in Omarchy's Service.qml, loaded by State.qml.
// This file is a view: a status hero with the one switch, the exit-node list,
// the machines on the tailnet, and the accounts when more than one exists.
Item {
  id: page

  property var state: null
  property var host: null

  implicitHeight: col.implicitHeight

  readonly property bool onScreen: host && host.open !== undefined ? !!host.open : true
  readonly property bool ready: !!state && state.installed
  readonly property bool hasInfo: !!state && state.installed

  onStateChanged: if (state) state.refresh(true)
  onOnScreenChanged: if (onScreen && state) state.refresh(true)

  component Caps: Text {
    color: Util.alpha(Color.foreground, 0.45)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.letterSpacing: 1.5
  }

  component Rule: Rectangle {
    width: parent ? parent.width : 0
    height: 1
    color: Util.alpha(Color.foreground, 0.1)
  }

  component Head: Item {
    id: head
    property string glyph: ""
    property string title: ""
    property string value: ""
    property int gap: 0
    width: parent ? parent.width : 0
    height: Style.space(22) + gap

    Item {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: Style.space(22)

      Text {
        id: headGlyph
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(14)
        text: head.glyph
        color: Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Text {
        anchors.left: headGlyph.right
        anchors.leftMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        text: head.title.toUpperCase()
        color: Util.alpha(Color.foreground, 0.45)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.letterSpacing: 1.5
      }

      Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: head.value
        color: Util.alpha(Color.foreground, 0.45)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  component Chip: Rectangle {
    id: chip
    property string label: ""
    property bool urgent: false
    signal picked()

    width: chipText.implicitWidth + Style.space(16)
    height: Style.space(22)
    radius: Style.cornerRadius
    property bool hovered: false
    color: chip.hovered ? Util.alpha(Color.accent, Style.hoverFillAlpha) : "transparent"
    border.width: 1
    border.color: Util.alpha(chip.urgent ? Color.urgent : Color.foreground, 0.35)

    Text {
      id: chipText
      anchors.centerIn: parent
      text: chip.label
      color: chip.urgent ? Color.urgent : Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: chip.hovered = true
      onExited: chip.hovered = false
      onClicked: chip.picked()
    }
  }

  // A pill switch, the same object the connectivity cluster's radios use.
  component Switch: Item {
    id: sw
    property bool checked: false
    signal toggled()

    width: Style.space(34)
    height: Style.space(18)

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: sw.checked
        ? Util.alpha(Color.accent, 0.85)
        : Util.alpha(Color.foreground, 0.2)

      Rectangle {
        width: Style.space(14)
        height: width
        radius: width / 2
        y: (parent.height - height) / 2
        x: sw.checked ? parent.width - width - Style.space(2) : Style.space(2)
        color: "#ffffff"

        Behavior on x {
          NumberAnimation { duration: 90 }
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: sw.toggled()
    }
  }

  Column {
    id: col
    width: parent.width
    spacing: Style.space(2)

    // ---- hero ----
    Item {
      width: parent.width
      height: Style.space(44)

      TailscaleIcon {
        id: heroMark
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        iconSize: Style.space(26)
        color: Color.foreground
        crossed: page.state ? !page.state.active : false
        warning: page.state ? page.state.needsLogin : false
      }

      Column {
        anchors.left: heroMark.right
        anchors.leftMargin: Style.space(10)
        anchors.right: heroSwitch.visible ? heroSwitch.left : parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
          width: parent.width
          text: "Tailscale"
          color: Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.title
          font.bold: true
        }

        Caps {
          width: parent.width
          text: page.state ? page.state.statusText : ""
          elide: Text.ElideRight
        }
      }

      Switch {
        id: heroSwitch
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: page.ready
        checked: page.state ? page.state.active : false
        onToggled: if (page.state) page.state.toggle()
      }
    }

    Rule { }

    Text {
      visible: page.state && !page.state.installed
      width: parent.width
      height: Style.space(28)
      verticalAlignment: Text.AlignVCenter
      leftPadding: Style.space(8)
      text: "Tailscale is not installed on this machine"
      color: Util.alpha(Color.foreground, 0.5)
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }

    Item {
      width: parent.width
      height: Style.space(30)
      visible: page.state ? page.state.needsLogin : false

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.right: loginChip.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        text: "This device needs to be signed in"
        color: Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
      }

      Chip {
        id: loginChip
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        label: "Sign in"
        onPicked: if (page.state) page.state.login()
      }
    }

    // This device, while the tailnet is up.
    Item {
      width: parent.width
      height: Style.space(34)
      visible: page.ready && page.state.active

      Column {
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
          width: parent.width
          text: page.state ? page.state.selfName : ""
          color: Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          elide: Text.ElideRight
        }

        Caps {
          width: parent.width
          text: page.state ? page.state.selfIp : ""
        }
      }
    }

    Text {
      visible: page.state && page.state.lastError !== ""
      width: parent.width
      wrapMode: Text.Wrap
      leftPadding: Style.space(8)
      rightPadding: Style.space(8)
      topPadding: Style.space(3)
      bottomPadding: Style.space(3)
      text: page.state ? page.state.lastError : ""
      color: Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Caps {
      visible: page.state && page.state.actionStatus !== ""
      width: parent.width
      height: Style.space(18)
      leftPadding: Style.space(8)
      verticalAlignment: Text.AlignVCenter
      text: page.state ? page.state.actionStatus : ""
      elide: Text.ElideRight
    }

    // ---- exit nodes ----
    Rule { visible: page.hasInfo && page.state.exitNodes.length > 0 }

    Head {
      glyph: "⇥"
      title: "Exit nodes"
      visible: page.hasInfo && page.state.exitNodes.length > 0
      value: page.state ? String(page.state.exitNodes.length) : ""
      gap: Style.space(4)
    }

    Repeater {
      model: page.state ? page.state.exitNodes : []

      delegate: Item {
        required property var modelData
        readonly property bool current: page.state ? page.state.isExitNode(modelData) : false

        width: col.width
        height: Style.space(32)

        Rectangle {
          anchors.fill: parent
          color: parent.current ? Util.alpha(Color.accent, Style.selectedFillAlpha) : "transparent"
        }

        Column {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(8)
          anchors.right: checkMark.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1

          Text {
            width: parent.width
            text: page.state ? page.state.displayName(modelData) : ""
            color: parent.parent.current ? Color.accent : Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            elide: Text.ElideRight
          }

          Caps {
            width: parent.width
            text: modelData.Mullvad === true
              ? "Mullvad"
              : (page.state ? page.state.peerIp(modelData) : "")
          }
        }

        Text {
          id: checkMark
          anchors.right: parent.right
          anchors.rightMargin: Style.space(9)
          anchors.verticalCenter: parent.verticalCenter
          text: parent.current ? "✓" : ""
          color: Color.accent
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: if (page.state) page.state.setExitNode(modelData)
        }
      }
    }

    Caps {
      visible: page.hasInfo && page.state.hasExitNode
      width: parent.width
      height: Style.space(18)
      leftPadding: Style.space(8)
      verticalAlignment: Text.AlignVCenter
      text: "Tap the active exit node to disconnect"
    }

    // ---- machines ----
    Rule { visible: page.hasInfo && page.state.active }

    Head {
      glyph: "▣"
      title: "Machines"
      visible: page.hasInfo && page.state.active
      value: page.state
        ? page.state.onlineCount + "/" + page.state.peers.length
        : ""
      gap: Style.space(4)
    }

    Text {
      visible: page.hasInfo && page.state.active && page.state.peers.length === 0
      width: parent.width
      height: Style.space(24)
      verticalAlignment: Text.AlignVCenter
      leftPadding: Style.space(8)
      text: "No machines on this tailnet"
      color: Util.alpha(Color.foreground, 0.4)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Repeater {
      model: page.state ? page.state.peers : []

      delegate: Item {
        required property var modelData
        readonly property bool online: page.state ? page.state.isOnline(modelData) : false
        readonly property bool exit: page.state ? page.state.isExitNode(modelData) : false

        width: col.width
        height: Style.space(34)

        Text {
          id: osGlyph
          anchors.left: parent.left
          anchors.leftMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(16)
          text: page.state ? page.state.osIcon(modelData.OS) : ""
          color: Util.alpha(Color.foreground, 0.65)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        Column {
          anchors.left: osGlyph.right
          anchors.leftMargin: Style.space(6)
          anchors.right: rightMark.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1

          Text {
            width: parent.width
            text: page.state ? page.state.displayName(modelData) : ""
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            elide: Text.ElideRight
          }

          Caps {
            width: parent.width
            text: {
              var ip = page.state ? page.state.peerIp(modelData) : ""
              var tag = parent.parent.exit ? " · exit node" : ""
              return ip + tag
            }
          }
        }

        Item {
          id: rightMark
          anchors.right: parent.right
          anchors.rightMargin: Style.space(9)
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(10)
          height: Style.space(10)

          Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: width
            radius: width / 2
            color: parent.parent.online
              ? Color.accent
              : Util.alpha(Color.foreground, 0.18)
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: if (page.state) page.state.copyPeerIp(modelData)
        }
      }
    }

    Caps {
      visible: page.hasInfo && page.state.active && page.state.peers.length > 0
      width: parent.width
      height: Style.space(18)
      leftPadding: Style.space(8)
      verticalAlignment: Text.AlignVCenter
      text: "Tap a machine to copy its IP"
    }

    // ---- accounts ----
    Rule {
      visible: page.ready && (page.state.accounts.length > 1
        || page.state.accountsAccessDenied)
    }

    Head {
      glyph: "◍"
      title: "Accounts"
      visible: page.ready && (page.state.accounts.length > 1
        || page.state.accountsAccessDenied)
      value: page.state ? String(page.state.accounts.length) : ""
      gap: Style.space(4)
    }

    Repeater {
      model: page.state ? page.state.accounts : []

      delegate: Item {
        required property var modelData
        readonly property bool current: page.state ? page.state.isCurrentAccount(modelData) : false

        width: col.width
        height: Style.space(28)

        Rectangle {
          anchors.fill: parent
          color: parent.current ? Util.alpha(Color.accent, Style.selectedFillAlpha) : "transparent"
        }

        Text {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(8)
          anchors.right: accountMark.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          text: page.state ? page.state.accountLabel(modelData) : ""
          color: parent.current ? Color.accent : Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          elide: Text.ElideRight
        }

        Text {
          id: accountMark
          anchors.right: parent.right
          anchors.rightMargin: Style.space(9)
          anchors.verticalCenter: parent.verticalCenter
          text: parent.current ? "✓" : ""
          color: Color.accent
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: if (page.state) page.state.switchAccount(page.state.accountId(modelData))
        }
      }
    }

    Item {
      width: parent.width
      height: Style.space(30)
      visible: page.ready && page.state.accountsAccessDenied

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.right: authChip.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        text: "Account switching needs authorization"
        color: Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
      }

      Chip {
        id: authChip
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        label: "Authorize"
        onPicked: if (page.state) page.state.authorizeOperator()
      }
    }
  }
}
