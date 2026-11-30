pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function test_isValidName(t) {
    for (const zone of ["Europe/Moscow", "UTC", "America/Argentina/Buenos_Aires", "Etc/GMT+3", "Etc/GMT-14"])
      t.ok(TimeZone.isValidName(zone), zone);
    for (const zone of ["", "../etc/passwd", "Europe/St Petersburg", "/Europe/Moscow", "Europe/", undefined, null, 3])
      t.ok(!TimeZone.isValidName(zone), String(zone));
  }

  function test_unavailableWithoutTimedatectl(t) {
    t.ok(!TimeZone.available);
    t.ok(!TimeZone.wanted);
  }
}
