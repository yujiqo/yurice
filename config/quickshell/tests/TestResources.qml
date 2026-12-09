pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.theme

QtObject {
  readonly property var before: Resources.parse(["time 100.00", "cpu  100 0 100 700 100 0 0 0 0 0", "cpu0 50 0 50 350 50 0 0 0 0 0", "cpu1 50 0 50 350 50 0 0 0 0 0", "mem 16000000 8000000 4000000 4000000", "disk 900 100 1100", "gpu 0000:00:02.0 0x8086 i915 active 1 -1", "gpu 0000:01:00.0 0x10de nvidia suspended 0 -1", "client 0000:00:02.0 6 render=1000000000:1 video=0:2", "client 0000:00:02.0 9 render=0:1", "fan acpi_fan fan1_input 0", "fan thinkpad fan1_input 2400"])
  readonly property var after: Resources.parse(["time 102.00", "cpu  150 0 150 800 100 0 0 0 0 0", "cpu0 150 0 50 350 50 0 0 0 0 0", "cpu1 50 0 50 450 50 0 0 0 0 0", "mem 16000000 4000000 4000000 3000000", "gpu 0000:00:02.0 0x8086 i915 active 1 -1", "gpu 0000:01:00.0 0x10de nvidia active 0 37", "client 0000:00:02.0 6 render=1500000000:1 video=1000000000:2", "client 0000:00:02.0 9 render=100000000:1", "client 0000:00:02.0 12 render=9000000000:1", "fan acpi_fan fan1_input 0", "fan thinkpad fan1_input 2600"])

  function test_parse(t) {
    t.eq(before.time, 100);
    t.eq(before.cpus.length, 3);
    t.eq(before.mem.total, 16000000 * 1024);
    t.eq(before.disk.size, 1100 * 1024);
    t.eq(after.disk, null);
    t.eq(before.gpus[1].awake, false);
    t.eq(before.gpus[0].primary, true);
    t.eq(after.gpus[1].busy, 37);
    t.eq(after.clients["0000:00:02.0 6"].engines.video, {
      ns: 1000000000,
      capacity: 2
    });
    t.eq(before.fans[1].rpm, 2400);
  }

  function test_cpuPercent(t) {
    t.eq(Resources.cpuPercent(before.cpus[0], after.cpus[0]), 50);
    t.eq(Resources.cpuPercent(before.cpus[1], after.cpus[1]), 100);
    t.eq(Resources.cpuPercent(before.cpus[2], after.cpus[2]), 0);
    t.eq(Resources.cpuPercent(before.cpus[0], before.cpus[0]), 0);
    t.eq(Resources.cpuPercent(undefined, after.cpus[0]), 0);
  }

  function test_engineBusy(t) {
    t.eq(Resources.engineBusy(before.clients, after.clients, "0000:00:02.0", 2), 30);
    t.eq(Resources.engineBusy(before.clients, after.clients, "0000:01:00.0", 2), 0);
    t.eq(Resources.engineBusy(before.clients, after.clients, "0000:00:02.0", 0), 0);
  }

  function test_summarize(t) {
    const stats = Resources.summarize(before, after, Resources.empty);
    t.ok(stats.ready);
    t.eq(stats.cpu, 50);
    t.eq(stats.cores, [100, 0]);
    t.eq(stats.ram.percent, 75);
    t.eq(stats.swap.percent, 25);
    t.eq(stats.disk, null);
    t.eq(stats.gpus.map(gpu => [gpu.name, gpu.busy]), [["Intel", 30], ["NVIDIA", 37]]);
    t.eq(stats.fans.map(fan => fan.chip), ["thinkpad"]);
    t.eq(stats.history.cpu, [50]);
    t.eq(stats.history["gpu 0000:00:02.0"], [30]);
  }

  function test_noSwap(t) {
    const none = Resources.parse(["time 102.00", "mem 16000000 4000000 0 0"]);
    t.eq(Resources.summarize(before, none, Resources.empty).swap, null);
  }

  function test_pickGpu(t) {
    const intel = {
      primary: true,
      awake: true
    };
    const nvidia = {
      primary: false,
      awake: true
    };
    t.eq(Resources.pickGpu([intel, nvidia]), nvidia);
    t.eq(Resources.pickGpu([intel, Object.assign({}, nvidia, {
        awake: false
      })]), intel);
    t.eq(Resources.pickGpu([]), null);
  }

  function test_level(t) {
    t.eq(Resources.level("cpu", 50), 0);
    t.eq(Resources.level("cpu", 80), 1);
    t.eq(Resources.level("cpu", 95), 2);
    t.eq(Resources.level("swap", 60), 1);
    t.eq(Resources.level("gpu", -1), 0);
    t.eq(Resources.level("fan", 9000), 0);
  }

  function test_pill(t) {
    const saved = Settings.values;
    Settings.values = Object.assign({}, saved, {
      hiddenIslands: ["resources"],
      resourcesPill: undefined
    });
    t.ok(!Resources.active);
    t.ok(!Resources.ready);
    t.eq(Resources.percentOf("cpu"), -1);
    t.eq(Resources.pill, ["cpu"]);
    Settings.values = Object.assign({}, saved, {
      hiddenIslands: ["resources"],
      resourcesPill: ["disk", "fan", "cpu", "swap"]
    });
    t.eq(Resources.pill, ["cpu", "disk"]);
    Settings.values = saved;
  }

  function test_setInPill(t) {
    const saved = Settings.values;
    Settings.values = Object.assign({}, saved, {
      resourcesPill: ["fan", "cpu"]
    });
    Resources.setInPill("disk", true);
    t.eq(Settings.resourcesPill, ["cpu", "disk", "fan"]);
    Resources.setInPill("cpu", false);
    t.eq(Settings.resourcesPill, ["disk", "fan"]);
    Settings.set("resourcesPill", saved.resourcesPill);
    Settings.values = saved;
  }

  function test_history(t) {
    const history = {};
    for (let i = 0; i < Theme.resourceHistory + 5; i++)
      Resources.extend(history, "cpu", i);
    t.eq(history.cpu.length, Theme.resourceHistory);
    t.eq(history.cpu[0], 5);
    Resources.extend(history, "gpu", -1);
    t.eq(history.gpu, undefined);
  }
}
