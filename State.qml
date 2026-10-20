import QtQuick
import Quickshell
import qs.Commons

// Tailscale state. The engine is Omarchy's own Service.qml, loaded by URL:
// status parsing, login, exit-node selection and account switching all live
// there, so an Omarchy update to the stock panel reaches this section without
// a merge. What is ours is the shape the Deck tile and page read.
Item {
  id: s

  Loader {
    id: upstream

    // Absolute and deliberate: this is the panel that ships with Omarchy 4.x.
    // scripts/check-upstream.sh fails loudly if the file or its members move.
    source: "file:///usr/share/omarchy/shell/plugins/panels/tailscale/Service.qml"

    onStatusChanged: {
      if (status === Loader.Error)
        console.warn("tailscale: upstream Service.qml failed to load", errorString)
    }
  }

  readonly property var svc: upstream.item

  readonly property bool installed: svc ? svc.installed === true : false
  readonly property bool active: svc ? svc.active === true : false
  readonly property bool running: svc ? svc.running === true : false
  readonly property bool needsLogin: svc ? svc.needsLogin === true : false
  readonly property bool busy: svc ? svc.busy === true : false

  readonly property string statusText: svc
    ? String(svc.statusText || "")
    : "Tailscale service unavailable"
  readonly property string backendState: svc ? String(svc.backendState || "") : ""
  readonly property string userName: svc ? String(svc.userName || "") : ""

  readonly property string selfName: svc ? String(svc.selfName || "") : ""
  readonly property string selfDnsName: svc ? String(svc.selfDnsName || "") : ""
  readonly property string selfIp: svc ? String(svc.selfIp || "") : ""

  readonly property var peers: svc ? (svc.peers || []) : []
  readonly property var exitNodes: svc ? (svc.exitNodes || []) : []
  readonly property var accounts: svc ? (svc.accounts || []) : []
  readonly property string selectedAccountId: svc
    ? String(svc.selectedAccountId || "") : ""
  readonly property string selectedAccountLabel: svc
    ? String(svc.selectedAccountLabel || "") : ""
  readonly property bool accountsAccessDenied: svc
    ? svc.accountsAccessDenied === true : false

  readonly property string actionStatus: svc ? String(svc.actionStatus || "") : ""
  readonly property string lastError: svc ? String(svc.lastError || "") : ""
  readonly property string authUrl: svc ? String(svc.authUrl || "") : ""

  readonly property int onlineCount: {
    var n = 0
    for (var i = 0; i < peers.length; i++)
      if (peers[i] && peers[i].Online === true) n++
    return n
  }

  readonly property bool hasExitNode: {
    for (var i = 0; i < exitNodes.length; i++)
      if (exitNodes[i] && exitNodes[i].ExitNode === true) return true
    return false
  }

  // ---- the five members Deck reads ----
  readonly property string label: "Tailscale"
  readonly property string icon: "⬡"
  readonly property string detail: {
    if (!installed) return "not installed"
    if (needsLogin) return "needs sign-in"
    if (!active) return "off"
    if (selfName !== "") return selfName
    return statusText !== "" ? statusText : "on"
  }

  function toggle() {
    if (svc && typeof svc.toggleTailscale === "function") svc.toggleTailscale()
  }

  function login() {
    if (svc && typeof svc.loginOrUp === "function") svc.loginOrUp()
  }

  function setExitNode(peer) {
    if (svc && typeof svc.setExitNode === "function") svc.setExitNode(peer)
  }

  function switchAccount(id) {
    if (svc && typeof svc.switchAccount === "function") svc.switchAccount(id)
  }

  function authorizeOperator() {
    if (svc && typeof svc.authorizeTailscaleOperator === "function")
      svc.authorizeTailscaleOperator()
  }

  function refresh(force) {
    if (svc && typeof svc.refresh === "function") svc.refresh(force === true)
  }

  function copyPeerIp(peer) {
    if (svc && typeof svc.copyPeerIp === "function") svc.copyPeerIp(peer)
  }

  // ---- shape helpers, so the page never parses a peer itself ----
  function osIcon(os) {
    return svc && typeof svc.osIcon === "function" ? String(svc.osIcon(os) || "") : ""
  }

  function displayName(peer) {
    if (!peer) return ""
    if (peer.Mullvad === true) {
      var country = String(peer.Country || "")
      var city = String(peer.City || "")
      if (country !== "" && city !== "") return country + " · " + city
      return country !== "" ? country : (city !== "" ? city : "Mullvad")
    }
    var name = String(peer.DisplayName || "")
    if (name !== "") return name
    name = String(peer.HostName || "")
    if (name !== "") return name
    name = String(peer.DNSName || "")
    return name !== "" ? name.replace(/\.$/, "") : "Unknown"
  }

  function peerIp(peer) {
    if (!peer) return ""
    var ips = peer.TailscaleIPs || []
    for (var i = 0; i < ips.length; i++)
      if (String(ips[i]).indexOf(":") === -1) return String(ips[i])
    return ips.length > 0 ? String(ips[0]) : ""
  }

  function isOnline(peer) {
    return !!(peer && peer.Online === true)
  }

  function isExitNode(peer) {
    return !!(peer && peer.ExitNode === true)
  }

  function accountLabel(account) {
    if (!account) return ""
    if (svc && typeof svc.accountLabel === "function") {
      var label = String(svc.accountLabel(account) || "")
      if (label !== "") return label
    }
    return String(account.LoginName || account.TailnetName || account.id || "Account")
  }

  function accountId(account) {
    return account ? String(account.id || "") : ""
  }

  function isCurrentAccount(account) {
    return accountId(account) !== "" && accountId(account) === selectedAccountId
  }

  Component.onCompleted: refresh(true)
}
