pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function test_parseRfkill(t) {
    const text = JSON.stringify({
      rfkilldevices: [
        {
          id: 0,
          type: "bluetooth",
          device: "tpacpi_bluetooth_sw",
          soft: "blocked",
          hard: "unblocked"
        },
        {
          id: 1,
          type: "bluetooth",
          device: "hci0",
          soft: "unblocked",
          hard: "unblocked"
        },
        {
          id: 2,
          type: "wlan",
          device: "phy0",
          soft: "unblocked",
          hard: "blocked"
        }
      ]
    });
    t.eq(Rfkill.parseRfkill(text), {
      bluetooth: {
        soft: true,
        hard: false
      },
      wlan: {
        soft: false,
        hard: true
      }
    });
  }

  function test_parseRfkillBroken(t) {
    t.eq(Rfkill.parseRfkill(""), {});
    t.eq(Rfkill.parseRfkill("{}"), {});
  }
}
