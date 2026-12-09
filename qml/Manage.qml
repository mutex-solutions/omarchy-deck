import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Section management: what is installed, whether it is the latest, update and
// remove, install from a GitHub link, and the catalogs extra sections come from.
// It owns no registry logic; scripts/deck-sections does, and prints one JSON
// object per call.
Column {
  id: mg

  Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }

  property string pluginDir: ""
  // The host's install flow (scripts/deck-add-section), shown here so a link
  // pasted on this page reports on this page.
  property bool installing: false
  property string installStatus: ""
  property string installError: ""

  signal back()
  signal installRequested(string url, string path)
  signal registryChanged()

  property var sections: []
  property bool checking: false
  property bool checked: false
  property string message: ""
  property bool needsRestart: false
  property string armedId: ""
  property string busyId: ""
  property var sources: []
  property string sourceError: ""
  property string sourceStatus: ""
  property bool sourcesBusy: false
  // Which source an Apply/Refresh/Remove is running for, and which Remove is
  // armed (a second press confirms).
  property string sourceBusyId: ""
  property string sourceArmedId: ""

  readonly property string helper: pluginDir + "/scripts/deck-sections"
  readonly property bool keyboardEditing: urlField.activeFocus || pathField.activeFocus || sourceField.activeFocus || sourcePathField.activeFocus

  // Deck itself first (kind "host"), then every section on its own row: each
  // has its own version, its own update and its own Remove, whether it came
  // from a whole repository or a folder inside one.
  readonly property var rows: mg.sections

  spacing: Style.space(4)

  function refresh() {
    message = ""
    if (checking) return
    checking = true
    listProc.command = ["bash", helper, "list"]
    listProc.running = true
    sourcesRun(["sources"])
  }

  function check() {
    checkProc.command = ["bash", helper, "check"]
    checkProc.running = true
  }

  function act(args, id) {
    if (busyId !== "") return
    busyId = id
    message = ""
    actProc.command = ["bash", helper].concat(args)
    actProc.running = true
  }

  function sourcesRun(args) {
    if (sourcesProc.running) return
    sourcesBusy = true
    sourcesProc.command = ["bash", helper].concat(args)
    sourcesProc.running = true
  }

  // Where a section comes from: owner/repo, plus the folder when it is one.
  // Deck's own sections only need the folder; others name their repository.
  readonly property string hostSlug: {
    for (var i = 0; i < sections.length; i++)
      if (sections[i].kind === "host") return String(sections[i].slug || "")
    return ""
  }
  function originText(s) {
    if (s.kind === "host") return ""
    if (!s.slug) return s.kind === "plugin" ? "plugin" : "local"
    if (s.slug === hostSlug && s.path) return s.path
    return s.slug + (s.path ? "/" + s.path : "")
  }

  // Version and origin first, the check's verdict last: while checking, a
  // spinner holds the verdict's place, so nothing before it moves.
  function statusText(s) {
    var out = String(s.versionLabel || "") || "no version"
    var from = originText(s)
    if (from !== "") out += "  ·  " + from
    if (checking) return out + "  ·"
    if (s.state === "latest") out += "  ·  latest"
    else if (s.state === "update") out += "  ·  " + String(s.latestLabel || "newer") + " available"
    else if (s.state === "ahead") out += "  ·  ahead of GitHub"
    else if (s.state === "unknown") out += "  ·  could not check"
    else if (s.state === "gone") out += "  ·  no longer in its repository"
    else if (s.state === "local") out += "  ·  local"
    if (s.dirty === true) out += "  ·  edited here"
    return out
  }

  Process {
    id: listProc
    command: []
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var res = JSON.parse(String(text || "{}"))
          if (res.sections) mg.sections = res.sections
        } catch (e) {}
        mg.check()
      }
    }
  }

  Process {
    id: checkProc
    command: []
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        mg.checking = false
        try {
          var res = JSON.parse(String(text || "{}"))
          if (res.sections) {
            mg.sections = res.sections
            mg.checked = true
          }
        } catch (e) {}
      }
    }
  }

  Process {
    id: actProc
    command: []
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        mg.busyId = ""
        var raw = String(text || "").trim()
        try {
          var res = JSON.parse(raw)
          if (res.ok === false) {
            mg.message = String(res.error || "that did not work")
          } else {
            if (res.updated) mg.needsRestart = true
            if (res.removed) mg.registryChanged()
            mg.refresh()
          }
        } catch (e) {
          mg.message = raw !== "" ? raw : "that did not work"
        }
      }
    }
  }

  Process {
    id: sourcesProc
    command: []
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        mg.sourcesBusy = false
        var busy = mg.sourceBusyId
        mg.sourceBusyId = ""
        var res = null
        try { res = JSON.parse(String(text || "{}")) } catch (e) {}
        if (!res) return
        if (res.applied !== undefined) {
          // Apply prints what it installed; the source list is re-read after.
          var n = (res.installed || []).length
          mg.sourceStatus = n > 0 ? "Installed " + res.installed.join(", ")
            : (res.ok ? "Everything it lists is installed" : "")
          mg.sourceError = res.ok === false ? String(res.error || "that did not work") : ""
          if (n > 0) mg.registryChanged()
          mg.refresh()
          return
        }
        if (res.ok === false) {
          mg.sourceAddPending = false
          mg.sourceError = String(res.error || "that did not work")
          return
        }
        if (res.sources) {
          mg.sources = res.sources
          mg.sourceError = ""
          if (sourceAddPending) {
            sourceAddPending = false
            sourceField.text = ""
            sourcePathField.text = ""
            mg.sourceStatus = "Added. Apply installs its sections, or add them one by one from Edit → + Add."
            mg.registryChanged()
          } else if (busy !== "") {
            mg.registryChanged()
          }
        }
      }
    }
  }

  property bool sourceAddPending: false

  Timer {
    id: disarm
    interval: 3500
    onTriggered: mg.armedId = ""
  }

  component Chip: Rectangle {
    id: chip
    property string label: ""
    property string accessibleName: ""
    property bool primary: false
    property bool warn: false
    signal picked()

    width: chipText.implicitWidth + Style.space(16)
    height: Style.space(20)
    radius: Style.cornerRadius
    opacity: enabled ? 1 : 0.45
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName !== "" ? accessibleName : label
    Accessible.onPressAction: if (enabled) picked()
    color: chipMouse.containsMouse
      ? Util.alpha(chip.warn ? Color.urgent : Color.accent, Style.hoverFillAlpha)
      : "transparent"
    border.width: 1
    border.color: chip.primary ? Util.alpha(Color.accent, 0.55)
      : chip.warn ? Util.alpha(Color.urgent, 0.6)
      : Util.alpha(Color.foreground, 0.32)

    Text {
      id: chipText
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: chip.label
      color: chip.primary ? Color.accent : chip.warn ? Color.urgent : Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      id: chipMouse
      anchors.fill: parent
      enabled: chip.enabled
      hoverEnabled: true
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: chip.picked()
    }
  }

  component Caps: Text {
    textFormat: Text.PlainText
    color: Util.alpha(Color.foreground, 0.45)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.letterSpacing: 1.5
  }

  component Entry: Rectangle {
    property alias text: input.text
    property string placeholder: ""
    signal accepted()
    width: parent ? parent.width : 0
    height: Style.space(28)
    radius: Style.cornerRadius
    color: Util.alpha(Color.foreground, 0.05)
    border.width: 1
    border.color: input.activeFocus ? Util.alpha(Color.accent, 0.7) : Util.alpha(Color.foreground, 0.22)

    Text {
      anchors.fill: parent
      anchors.leftMargin: Style.space(8)
      anchors.rightMargin: Style.space(8)
      verticalAlignment: Text.AlignVCenter
      visible: input.text === ""
      text: parent.placeholder
      color: Util.alpha(Color.foreground, 0.35)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
    }

    TextInput {
      id: input
      anchors.fill: parent
      anchors.leftMargin: Style.space(8)
      anchors.rightMargin: Style.space(8)
      verticalAlignment: TextInput.AlignVCenter
      color: Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      clip: true
      selectByMouse: true
      Accessible.role: Accessible.EditableText
      Accessible.name: parent.placeholder
      Keys.onEscapePressed: {
        input.focus = false
        mg.back()
      }
      onAccepted: parent.accepted()
    }
  }

  // ---- header: Deck > Sections ----
  Item {
    width: parent.width
    height: Style.space(24)

    // The same arrow every other page has; the crumb is only the second way back.
    Rectangle {
      id: backArrow
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(24)
      height: Style.space(24)
      radius: Style.cornerRadius
      color: arrowMouse.containsMouse ? Util.alpha(Color.foreground, Style.hoverFillAlpha) : "transparent"
      border.width: 1
      border.color: Util.alpha(Color.foreground, Style.normalBorderAlpha)
      Accessible.role: Accessible.Button
      Accessible.name: strings.t("deck.backToDeck")
      Accessible.onPressAction: mg.back()

      Text {
        anchors.centerIn: parent
        text: "←"
        color: Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      MouseArea {
        id: arrowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mg.back()
      }
    }

    Text {
      id: backText
      anchors.left: backArrow.right
      anchors.leftMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: strings.t("deck.deck_168e49")
      color: backMouse.containsMouse ? Color.accent : Util.alpha(Color.foreground, 0.6)
      font.family: Style.font.family
      font.pixelSize: Style.font.title

      MouseArea {
        id: backMouse
        anchors.fill: parent
        anchors.margins: -Style.space(4)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mg.back()
      }
    }

    Text {
      id: crumb
      anchors.left: backText.right
      anchors.leftMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      text: "›"
      color: Util.alpha(Color.foreground, 0.4)
      font.family: Style.font.family
      font.pixelSize: Style.font.title
    }

    Text {
      anchors.left: crumb.right
      anchors.leftMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      text: strings.t("deck.sections")
      color: Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.title
      font.bold: true
    }

    Chip {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      enabled: !mg.checking
      label: "Reload"
      onPicked: {
        mg.registryChanged()
        mg.refresh()
        // Fetch every catalog again too; refresh() only re-reads them.
        mg.sourceBusyId = "*"
        mg.sourcesRun(["source-refresh"])
      }
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Util.alpha(Color.foreground, 0.1)
  }

  // After an update the running shell still holds the old code.
  Item {
    visible: mg.needsRestart
    width: parent.width
    height: Style.space(26)

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: strings.t("deck.updatedRestartToUseIt")
      color: Color.accent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Chip {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      label: strings.t("deck.restartShell")
      primary: true
      onPicked: Quickshell.execDetached(["omarchy", "restart", "shell"])
    }
  }

  Caps { text: strings.t("deck.installed") }

  Repeater {
    model: mg.rows

    delegate: Item {
      id: row
      required property var modelData
      readonly property bool armed: mg.armedId === modelData.id
      width: mg.width
      height: Style.space(44)

      Column {
        anchors.left: parent.left
        anchors.right: actions.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: String(row.modelData.title)
          color: Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Row {
          width: parent.width
          spacing: Style.space(4)

          Text {
            id: status
            width: Math.min(implicitWidth, parent.width - (spin.visible ? spin.width + parent.spacing : 0))
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: mg.statusText(row.modelData)
            color: mg.checking ? Util.alpha(Color.foreground, 0.55)
              : row.modelData.state === "update" ? Color.accent
              : row.modelData.state === "unknown" ? Color.urgent
              : Util.alpha(Color.foreground, 0.55)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            id: spin
            visible: mg.checking
            anchors.verticalCenter: status.verticalCenter
            textFormat: Text.PlainText
            text: "󰦖"
            color: Util.alpha(Color.foreground, 0.55)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption

            RotationAnimator on rotation {
              running: spin.visible && !Style.reduceMotion
              from: 0; to: 360
              duration: Style.duration(800)
              loops: Animation.Infinite
            }
          }
        }
      }

      Row {
        id: actions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Chip {
          visible: row.modelData.state === "update"
          enabled: mg.busyId === ""
          label: mg.busyId === row.modelData.id ? "Updating…" : "Update"
          primary: true
          onPicked: mg.act(["update", row.modelData.id], row.modelData.id)
        }

        Chip {
          visible: row.modelData.removable === true
          enabled: mg.busyId === ""
          label: row.armed ? "Confirm" : "Remove"
          warn: row.armed
          onPicked: {
            if (row.armed) {
              mg.armedId = ""
              // A section's folder always goes; a legacy Omarchy plugin
              // stays installed, only off the deck.
              mg.act(["remove", row.modelData.id], row.modelData.id)
            } else {
              mg.armedId = row.modelData.id
              disarm.restart()
            }
          }
        }
      }
    }
  }

  Text {
    visible: mg.sections.length === 0 && !mg.checking
    width: parent.width
    text: strings.t("deck.noSectionsInstalled")
    color: Util.alpha(Color.foreground, 0.4)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    visible: mg.message !== ""
    width: parent.width
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
    text: mg.message
    color: Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Util.alpha(Color.foreground, 0.1)
  }

  // ---- install from a GitHub link ----
  Caps { text: strings.t("deck.addFromGithub") }

  Entry {
    id: urlField
    placeholder: "github.com/owner/repo"
    onAccepted: if (!mg.installing && text.trim() !== "") mg.installRequested(text.trim(), pathField.text.trim())
  }

  // Optional: the folder inside the repository that holds the section
  // (deck.json or deck/Section.qml). Empty means the repository root, or the
  // folder a …/tree/<branch>/<folder> link already names.
  Entry {
    id: pathField
    placeholder: "Folder in the repository (optional), e.g. sections/weather"
    onAccepted: if (!mg.installing && urlField.text.trim() !== "") mg.installRequested(urlField.text.trim(), text.trim())
  }

  Item {
    width: parent.width
    height: Style.space(22)

    Chip {
      id: installChip
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      label: mg.installing ? "Installing…" : "Install"
      enabled: !mg.installing && urlField.text.trim() !== ""
      onPicked: mg.installRequested(urlField.text.trim(), pathField.text.trim())
    }

    Text {
      anchors.left: installChip.right
      anchors.leftMargin: Style.space(8)
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: mg.installError !== "" ? mg.installError : mg.installStatus
      color: mg.installError !== "" ? Color.urgent : Util.alpha(Color.foreground, 0.55)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Util.alpha(Color.foreground, 0.1)
  }

  // ---- catalogs of sections ----
  //
  // A source is a catalog: a catalog.json listing sections by repo + folder.
  // Adding one installs nothing. Apply installs every section it lists that is
  // not installed yet; its sections can also be added one by one from
  // Edit → + Add. Removing a source keeps what was installed from it.
  Caps { text: strings.t("deck.sources") }

  Text {
    width: parent.width
    wrapMode: Text.Wrap
    text: "Catalogs of sections. Apply installs everything a catalog lists; "
      + "or pick single sections from Edit → + Add."
    color: Util.alpha(Color.foreground, 0.4)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Repeater {
    model: mg.sources

    delegate: Item {
      id: src
      required property var modelData
      readonly property bool busy: mg.sourceBusyId === modelData.id
      readonly property bool armed: mg.sourceArmedId === modelData.id
      readonly property int missing: Number(modelData.count || 0) - Number(modelData.installed || 0)
      width: mg.width
      height: Style.space(44)

      Column {
        anchors.left: parent.left
        anchors.right: srcActions.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: String(src.modelData.name)
          color: Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Text {
          width: parent.width
          elide: Text.ElideMiddle
          textFormat: Text.PlainText
          text: {
            var m = src.modelData
            var where = String(m.target || "") + (m.path ? "/" + m.path : "")
            var counts = Number(m.count || 0) + " sections · " + Number(m.installed || 0) + " installed"
            if (m.error) return counts + "  ·  " + m.error
            return counts + "  ·  " + where
          }
          color: src.modelData.error ? Color.urgent : Util.alpha(Color.foreground, 0.5)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Row {
        id: srcActions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Chip {
          visible: src.missing > 0
          label: src.busy ? "Applying…" : "Apply"
          primary: true
          enabled: !mg.sourcesBusy
          accessibleName: "Install every section from " + String(src.modelData.name)
          onPicked: {
            if (mg.sourcesBusy) return
            mg.sourceStatus = ""
            mg.sourceBusyId = src.modelData.id
            mg.sourcesRun(["source-apply", src.modelData.id])
          }
        }

        Chip {
          visible: src.modelData.builtin !== true
          label: src.busy && !src.armed ? "…" : "Refresh"
          enabled: !mg.sourcesBusy
          accessibleName: "Refresh source " + String(src.modelData.name)
          onPicked: {
            if (mg.sourcesBusy) return
            mg.sourceStatus = ""
            mg.sourceBusyId = src.modelData.id
            mg.sourcesRun(["source-refresh", src.modelData.id])
          }
        }

        Chip {
          visible: src.modelData.builtin !== true
          label: src.armed ? "Confirm" : "Remove"
          warn: src.armed
          enabled: !mg.sourcesBusy
          accessibleName: (src.armed ? "Confirm removing source " : "Remove source ") + String(src.modelData.name)
          onPicked: {
            if (mg.sourcesBusy) return
            if (src.armed) {
              mg.sourceArmedId = ""
              mg.sourceStatus = "Removed " + src.modelData.name + "; its installed sections stay"
              mg.sourceBusyId = src.modelData.id
              mg.sourcesRun(["source-remove", src.modelData.id])
            } else {
              mg.sourceArmedId = src.modelData.id
              sourceDisarm.restart()
            }
          }
        }
      }
    }
  }

  Timer {
    id: sourceDisarm
    interval: 3500
    onTriggered: mg.sourceArmedId = ""
  }

  Caps { text: "ADD A SOURCE" }

  Entry {
    id: sourceField
    placeholder: "owner/repo, …/tree/main/folder, or https://…/catalog.json"
    onAccepted: if (!mg.sourcesBusy && text.trim() !== "") addSource.picked()
  }

  // Optional: the folder of the repository that holds catalog.json (or the
  // path of the .json itself). Empty means catalog.json at the root.
  Entry {
    id: sourcePathField
    placeholder: "Folder with catalog.json (optional), e.g. catalogs"
    onAccepted: if (!mg.sourcesBusy && sourceField.text.trim() !== "") addSource.picked()
  }

  Item {
    width: parent.width
    height: Style.space(22)

    Chip {
      id: addSource
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      label: mg.sourcesBusy && mg.sourceAddPending ? "Checking…" : "Add source"
      enabled: !mg.sourcesBusy && sourceField.text.trim() !== ""
      onPicked: {
        if (mg.sourcesBusy) return
        if (sourceField.text.trim() === "") {
          mg.sourceError = "Enter a repo or an address first"
          return
        }
        mg.sourceError = ""
        mg.sourceStatus = ""
        mg.sourceAddPending = true
        var args = ["source-add", sourceField.text.trim()]
        if (sourcePathField.text.trim() !== "") args = args.concat(["--path", sourcePathField.text.trim()])
        mg.sourcesRun(args)
      }
    }

    Text {
      anchors.left: addSource.right
      anchors.leftMargin: Style.space(8)
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: mg.sourceError !== "" ? mg.sourceError : mg.sourceStatus
      color: mg.sourceError !== "" ? Color.urgent : Util.alpha(Color.foreground, 0.55)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
}
