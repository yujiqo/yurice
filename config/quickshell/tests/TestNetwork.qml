pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Networking as NM
import qs.services

QtObject {
  function test_authKind(t) {
    t.eq(Network.authKind(NM.WifiSecurityType.Open), "open");
    t.eq(Network.authKind(NM.WifiSecurityType.Owe), "open");
    t.eq(Network.authKind(NM.WifiSecurityType.WpaPsk), "psk");
    t.eq(Network.authKind(NM.WifiSecurityType.Wpa2Psk), "psk");
    t.eq(Network.authKind(NM.WifiSecurityType.Sae), "sae");
    t.eq(Network.authKind(NM.WifiSecurityType.StaticWep), "wep");
    t.eq(Network.authKind(NM.WifiSecurityType.WpaEap), "enterprise");
    t.eq(Network.authKind(NM.WifiSecurityType.Wpa2Eap), "enterprise");
    t.eq(Network.authKind(NM.WifiSecurityType.DynamicWep), "enterprise");
    t.eq(Network.authKind(NM.WifiSecurityType.Leap), "enterprise");
    t.eq(Network.authKind(NM.WifiSecurityType.Wpa3SuiteB192), "unsupported");
    t.eq(Network.authKind(NM.WifiSecurityType.Unknown), "psk");
  }

  function test_validatePsk(t) {
    t.ok(Network.validateSecret("psk", "1234567") !== "");
    t.eq(Network.validateSecret("psk", "12345678"), "");
    t.eq(Network.validateSecret("psk", "a".repeat(63)), "");
    t.eq(Network.validateSecret("psk", "ab".repeat(32)), "");
    t.ok(Network.validateSecret("psk", "z".repeat(64)) !== "");
    t.ok(Network.validateSecret("psk", "pässwört1") !== "");
  }

  function test_validateWep(t) {
    t.eq(Network.validateSecret("wep", "abcde"), "");
    t.eq(Network.validateSecret("wep", "abcdefghijklm"), "");
    t.eq(Network.validateSecret("wep", "0123456789"), "");
    t.eq(Network.validateSecret("wep", "0123456789abcdef0123456789"), "");
    t.ok(Network.validateSecret("wep", "abcdefghij") !== "");
    t.ok(Network.validateSecret("wep", "abc") !== "");
  }

  function test_validateOthers(t) {
    t.eq(Network.validateSecret("sae", "short"), "");
    t.ok(Network.validateSecret("sae", "") !== "");
    t.eq(Network.validateSecret("open", ""), "");
  }

  function test_splitTerse(t) {
    t.eq(Network.splitTerse("yes:My\\:Net:5180 MHz"), ["yes", "My:Net", "5180 MHz"]);
    t.eq(Network.splitTerse("a\\\\b:"), ["a\\b", ""]);
  }

  function test_parseDetails(t) {
    const text = ["GENERAL.CONNECTION:Home\\:5G", "IP4.ADDRESS[1]:192.168.1.20/24", "IP4.GATEWAY:192.168.1.1", "IP4.DNS[1]:1.1.1.1", "IP4.DNS[2]:9.9.9.9", "IP6.ADDRESS[1]:fe80::1/64", "IP6.ADDRESS[2]:2001:db8::5/64", "WIFI:Home\\:5G:5180 MHz:866 Mbit/s:WPA2 WPA3", "UUID:bf2bc916-9509-40b0-983d-b03072460195", "AUTOCONNECT:no"].join("\n");
    const info = Network.parseDetails(text);
    t.eq(info.connection, "Home:5G");
    t.eq(info.ip4, ["192.168.1.20"]);
    t.eq(info.gateway, "192.168.1.1");
    t.eq(info.dns, ["1.1.1.1", "9.9.9.9"]);
    t.eq(info.ip6, ["2001:db8::5"]);
    t.eq(info.frequency, 5180);
    t.eq(info.rate, "866 Mbit/s");
    t.eq(info.security, "WPA2 WPA3");
    t.eq(info.uuid, "bf2bc916-9509-40b0-983d-b03072460195");
    t.eq(info.autoconnect, false);
  }

  function test_bandOf(t) {
    t.eq(Network.bandOf(2437), "2.4 GHz");
    t.eq(Network.bandOf(5180), "5 GHz");
    t.eq(Network.bandOf(5955), "6 GHz");
    t.eq(Network.bandOf(0), "");
  }

  function test_describeJoinError(t) {
    t.eq(Network.describeJoinError("Error: Connection activation failed: Secrets were required, but not provided.\nHint: use 'journalctl -xe NM_CONNECTION=x' to get more details."), "Wrong password or username");
    t.eq(Network.describeJoinError("Error: failed to modify 802-11-wireless-security.psk: property is invalid."), "That password isn't valid for this network");
    t.eq(Network.describeJoinError("Error: Not authorized to add this connection."), "Not allowed to add networks");
    t.eq(Network.describeJoinError("Error: Timeout expired (45 seconds)"), "Timed out");
    t.eq(Network.describeJoinError("Error: Something odd happened."), "Something odd happened");
    t.eq(Network.describeJoinError(""), "Couldn't connect");
  }
}
