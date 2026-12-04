pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property var devices: Networking.devices.values
  readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property var wiredDevice: {
    const wired = devices.filter(d => d.type === DeviceType.Wired);
    return wired.find(d => d.connected) ?? wired.find(d => d.hasLink) ?? wired[0] ?? null;
  }

  readonly property bool wifiEnabled: Networking.wifiEnabled
  readonly property bool hardwareBlocked: !Networking.wifiHardwareEnabled
  readonly property string wifiInterface: wifiDevice?.name ?? ""
  readonly property var wifiNetworks: wifiDevice?.networks.values ?? []
  readonly property var wifiNetwork: wifiNetworks.find(n => n.connected) ?? null
  readonly property bool wifi: wifiNetwork !== null
  readonly property int wifiSignal: wifi ? percentOf(wifiNetwork.signalStrength) : -1
  readonly property string wifiSsid: wifiNetwork?.name ?? ""
  readonly property bool ethernet: wiredDevice?.connected ?? false

  readonly property int connectivity: Networking.connectivity
  readonly property bool online: wifi || ethernet
  readonly property bool portal: online && connectivity === NetworkConnectivity.Portal
  readonly property bool limited: online && (connectivity === NetworkConnectivity.Limited || connectivity === NetworkConnectivity.None)
  readonly property string portalUrl: "http://nmcheck.gnome.org/check_network_status.txt"

  readonly property string joiningSsid: join.ssid
  readonly property var details: detailsState.value
  readonly property bool detailsLoading: detailsProc.running
  readonly property bool detailsChecked: detailsState.checked

  signal joinFinished(string ssid, string error)

  function listNetworks() {
    return wifiNetworks.filter(n => n.name !== "").sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (Math.round(b.signalStrength * 5) - Math.round(a.signalStrength * 5)) || a.name.localeCompare(b.name));
  }

  function percentOf(strength) {
    return Math.round(strength <= 1 ? strength * 100 : strength);
  }

  function signalIcon(percent) {
    return Utility.pick(percent, [[80, "network_wifi"], [60, "network_wifi_3_bar"], [40, "network_wifi_2_bar"], [20, "network_wifi_1_bar"]], "signal_wifi_0_bar");
  }

  function authKind(security) {
    switch (security) {
    case WifiSecurityType.Open:
    case WifiSecurityType.Owe:
      return "open";
    case WifiSecurityType.WpaPsk:
    case WifiSecurityType.Wpa2Psk:
      return "psk";
    case WifiSecurityType.Sae:
      return "sae";
    case WifiSecurityType.StaticWep:
      return "wep";
    case WifiSecurityType.WpaEap:
    case WifiSecurityType.Wpa2Eap:
    case WifiSecurityType.DynamicWep:
    case WifiSecurityType.Leap:
      return "enterprise";
    case WifiSecurityType.Wpa3SuiteB192:
      return "unsupported";
    default:
      return "psk";
    }
  }

  function isOpen(network) {
    return authKind(network.security) === "open";
  }

  function validateSecret(kind, text) {
    const hex = /^[0-9a-fA-F]+$/.test(text);
    switch (kind) {
    case "psk":
      if (text.length === 64 && hex)
        return "";
      if (!/^[\x20-\x7e]*$/.test(text))
        return "Use plain letters, digits and symbols";
      if (text.length < 8)
        return "At least 8 characters";
      if (text.length > 63)
        return "At most 63 characters";
      return "";
    case "wep":
      if ([5, 13].includes(text.length) || ([10, 26].includes(text.length) && hex))
        return "";
      return "5 or 13 characters, or 10 or 26 hex digits";
    case "sae":
    case "enterprise":
      return text === "" ? "Enter the password" : "";
    default:
      return "";
    }
  }

  function describeJoinError(output) {
    const text = output.trim();
    if (text === "")
      return "Couldn't connect";
    if (/secrets were required|no secrets|802-1x.*auth|supplicant/i.test(text))
      return "Wrong password or username";
    if (/property is invalid|invalid.*(psk|wep|key)/i.test(text))
      return "That password isn't valid for this network";
    if (/ca-cert|certificate/i.test(text))
      return "Couldn't use the certificate";
    if (/not authorized|insufficient privileges|permission denied/i.test(text))
      return "Not allowed to add networks";
    if (/no network with ssid|not found/i.test(text))
      return "Network not found";
    if (/timeout|timed out/i.test(text))
      return "Timed out";
    const lines = text.split("\n").filter(l => l.trim() !== "" && !/^Hint:/.test(l));
    if (lines.length === 0)
      return "Couldn't connect";
    return lines[lines.length - 1].replace(/^Error:\s*/, "").replace(/\.$/, "");
  }

  function splitTerse(line) {
    const fields = [];
    let current = "";
    for (let i = 0; i < line.length; i++) {
      const c = line[i];
      if (c === "\\" && i + 1 < line.length) {
        current += line[++i];
      } else if (c === ":") {
        fields.push(current);
        current = "";
      } else {
        current += c;
      }
    }
    fields.push(current);
    return fields;
  }

  function parseDetails(text) {
    const result = {
      connection: "",
      uuid: "",
      autoconnect: true,
      ip4: [],
      gateway: "",
      dns: [],
      ip6: [],
      frequency: 0,
      rate: "",
      security: ""
    };
    for (const line of text.split("\n")) {
      const fields = splitTerse(line);
      const key = fields[0].replace(/\[\d+\]$/, "");
      const value = fields.slice(1).join(":");
      switch (key) {
      case "GENERAL.CONNECTION":
        result.connection = value;
        break;
      case "IP4.ADDRESS":
        if (value !== "")
          result.ip4.push(value.replace(/\/\d+$/, ""));
        break;
      case "IP4.GATEWAY":
        result.gateway = value;
        break;
      case "IP4.DNS":
        if (value !== "")
          result.dns.push(value);
        break;
      case "IP6.ADDRESS":
        if (value !== "" && !/^fe80:/i.test(value))
          result.ip6.push(value.replace(/\/\d+$/, ""));
        break;
      case "WIFI":
        result.frequency = parseInt(fields[2]) || 0;
        result.rate = fields[3] ?? "";
        result.security = fields[4] ?? "";
        break;
      case "UUID":
        result.uuid = value;
        break;
      case "AUTOCONNECT":
        result.autoconnect = value === "yes";
        break;
      }
    }
    return result;
  }

  function bandOf(frequency) {
    if (frequency >= 5925)
      return "6 GHz";
    if (frequency >= 4900)
      return "5 GHz";
    if (frequency > 0)
      return "2.4 GHz";
    return "";
  }

  function setWifiEnabled(enabled) {
    Networking.wifiEnabled = enabled;
  }

  function setScanning(enabled) {
    if (wifiDevice)
      wifiDevice.scannerEnabled = enabled;
  }

  function toggleWired() {
    if (!wiredDevice)
      return;
    if (wiredDevice.connected)
      wiredDevice.disconnect();
    else
      wiredDevice.network?.connect();
  }

  function connectWith(network, secret) {
    const kind = authKind(network.security);
    if (kind === "psk" || kind === "sae")
      network.connectWithPsk(secret);
    else
      joinNetwork({
        ssid: network.name,
        kind: kind,
        secret: secret
      });
  }

  function joinNetwork(options) {
    if (join.running || wifiInterface === "")
      return;
    const enterprise = options.kind === "enterprise" ? [options.eap ?? "peap", options.phase2 ?? "mschapv2", options.identity ?? "", options.anonymousIdentity ?? "", Paths.expand(options.caCert ?? ""), options.domain ?? ""] : [];
    join.ssid = options.ssid;
    join.secret = options.secret ?? "";
    join.command = ["sh", Paths.scripts + "/wifi-join.sh", options.ssid, wifiInterface, options.hidden ? "yes" : "no", options.kind, ...enterprise];
    join.running = true;
  }

  function openPortal() {
    Qt.openUrlExternally(portalUrl);
  }

  function recheck() {
    if (Networking.canCheckConnectivity)
      Networking.checkConnectivity();
  }

  function loadDetails() {
    if (wifiInterface === "" || detailsProc.running)
      return;
    detailsProc.command = ["sh", Paths.scripts + "/wifi-details.sh", wifiInterface];
    detailsProc.running = true;
  }

  function setAutoconnect(on) {
    const uuid = details?.uuid ?? "";
    if (uuid === "")
      return;
    autoconnectProc.command = ["nmcli", "connection", "modify", "uuid", uuid, "connection.autoconnect", on ? "yes" : "no"];
    autoconnectProc.running = true;
  }

  onPortalChanged: {
    if (portal)
      Notifications.notifyLocal("network-portal", "captive_portal", wifi ? `Sign in to ${wifiSsid}` : "Sign in to the network", "Open the Wi-Fi panel and choose Sign in", 8000);
  }

  onWifiSsidChanged: {
    if (detailsState.value)
      detailsState.value = null;
    detailsState.checked = false;
  }

  QtObject {
    id: detailsState
    property var value: null
    property bool checked: false
  }

  Process {
    id: join

    property string ssid: ""
    property string secret: ""

    stdinEnabled: true
    onStarted: {
      write(secret + "\n");
      secret = "";
    }
    stderr: StdioCollector {
      id: joinErrors
    }
    onExited: code => {
      const ssid = join.ssid;
      join.ssid = "";
      root.joinFinished(ssid, code === 0 ? "" : root.describeJoinError(joinErrors.text));
      if (code === 0)
        root.recheck();
    }
  }

  Process {
    id: detailsProc
    stdout: StdioCollector {
      onStreamFinished: {
        detailsState.value = root.parseDetails(this.text);
        detailsState.checked = true;
      }
    }
  }

  Process {
    id: autoconnectProc
    onExited: root.loadDetails()
  }
}
