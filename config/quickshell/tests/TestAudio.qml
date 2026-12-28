pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function node(name, nickname, isSink, isStream, audio) {
    return {
      name: name,
      nickname: nickname,
      description: "Card " + nickname,
      isSink: isSink,
      isStream: isStream,
      audio: audio
    };
  }

  function test_devices(t) {
    const nodes = [node("out.b", "Speaker", true, false, {}), node("out.a", "HDMI", true, false, {}), node("in.a", "Microphone", false, false, {}), node("firefox", "Firefox", true, true, {}), node("camera", "Camera", false, false, null), null];
    t.eq(Audio.devices(nodes, true).map(n => n.name), ["out.a", "out.b"]);
    t.eq(Audio.devices(nodes, false).map(n => n.name), ["in.a"]);
    t.eq(Audio.devices([], true), []);
  }

  function test_devicesWithTheSameName(t) {
    const nodes = [node("usb.2", "USB Audio", true, false, {}), node("usb.1", "USB Audio", true, false, {})];
    t.eq(Audio.devices(nodes, true).map(n => n.name), ["usb.1", "usb.2"]);
  }

  function test_deviceName(t) {
    t.eq(Audio.deviceName(node("out", "Speaker", true, false, {})), "Speaker");
    t.eq(Audio.deviceName({
      name: "bluez_output",
      nickname: "",
      description: "Headset"
    }), "Headset");
    t.eq(Audio.deviceName({
      name: "bluez_output",
      nickname: "",
      description: ""
    }), "bluez_output");
    t.eq(Audio.deviceName(null), "");
  }

  function test_deviceDetail(t) {
    t.eq(Audio.deviceDetail(node("out", "Speaker", true, false, {})), "Card Speaker");
    t.eq(Audio.deviceDetail({
      name: "bluez_output",
      nickname: "",
      description: "Headset"
    }), "");
    t.eq(Audio.deviceDetail(null), "");
  }
}
