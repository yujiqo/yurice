pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function test_sleepWaitsForOutputs(t) {
    t.eq(SessionLock.phase, "idle");
    SessionLock.handleSleepSignal("b true");
    t.ok(SessionLock.preparingForSleep);
    t.ok(Displays.outputsSettling, "sleep holds outputs");
    t.eq(SessionLock.phase, "settling", "no snapshot while going to sleep");
    SessionLock.proceed();
    t.eq(SessionLock.phase, "settling", "waits until outputs settle");
    t.ok(!SessionLock.sessionLocked, "lock surfaces not created yet");
    SessionLock.proceed(true);
    t.eq(SessionLock.phase, "locking", "the settle limit locks anyway");
    SessionLock.handleSleepSignal("b false");
    SessionLock.phase = "idle";
  }

  function test_screenshotWaitsForOutputs(t) {
    Displays.holdOutputs();
    Screenshot.start();
    t.eq(Screenshot.phase, "", "no capture while outputs change");
  }
}
