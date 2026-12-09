pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.theme

Singleton {
  id: root

  readonly property bool active: Islands.shown("resources")
  readonly property var empty: ({
      ready: false,
      cpu: 0,
      cores: [],
      ram: null,
      swap: null,
      disk: null,
      gpus: [],
      fans: [],
      history: {}
    })
  property var stats: empty
  property var previous: null
  property var lines: []

  readonly property bool ready: stats.ready
  readonly property real cpu: stats.cpu
  readonly property var cores: stats.cores
  readonly property var ram: stats.ram
  readonly property var swap: stats.swap
  readonly property var disk: stats.disk
  readonly property var gpus: stats.gpus
  readonly property var gpu: pickGpu(gpus)
  readonly property var fans: stats.fans
  readonly property int fan: fans.reduce((most, fan) => Math.max(most, fan.rpm), 0)
  readonly property var history: stats.history
  readonly property var metrics: ["cpu", "gpu", "ram", "swap", "disk", "fan"]
  readonly property var names: ({
      cpu: "CPU",
      gpu: "GPU",
      ram: "RAM",
      swap: "Swap",
      disk: "Disk",
      fan: "Fan"
    })
  readonly property var icons: ({
      cpu: "memory",
      gpu: "developer_board",
      ram: "memory_alt",
      swap: "swap_horiz",
      disk: "hard_drive",
      fan: "mode_fan"
    })
  readonly property var pill: metrics.filter(id => Settings.resourcesPill.includes(id) && has(id))

  readonly property var vendors: ({
      "0x8086": "Intel",
      "0x10de": "NVIDIA",
      "0x1002": "AMD"
    })

  onActiveChanged: {
    previous = null;
    lines = [];
    stats = empty;
  }

  function parse(block) {
    const sample = {
      time: 0,
      cpus: [],
      mem: null,
      disk: null,
      gpus: [],
      clients: {},
      fans: []
    };
    for (const line of block) {
      const words = line.trim().split(/\s+/);
      const kind = words[0];
      if (kind === "time") {
        sample.time = parseFloat(words[1]) || 0;
      } else if (kind.startsWith("cpu")) {
        sample.cpus.push(words.slice(1).map(Number));
      } else if (kind === "mem" && words.length >= 5) {
        const [total, available, swapTotal, swapFree] = words.slice(1, 5).map(kb => Number(kb) * 1024);
        sample.mem = {
          total,
          available,
          swapTotal,
          swapFree
        };
      } else if (kind === "disk" && words.length >= 4) {
        const [used, free, size] = words.slice(1, 4).map(kb => Number(kb) * 1024);
        sample.disk = {
          used,
          free,
          size
        };
      } else if (kind === "gpu" && words.length >= 7) {
        sample.gpus.push({
          pdev: words[1],
          vendor: words[2],
          driver: words[3],
          awake: words[4] !== "suspended",
          primary: words[5] === "1",
          busy: Number(words[6])
        });
      } else if (kind === "client" && words.length >= 3) {
        const engines = {};
        for (const pair of words.slice(3)) {
          const match = pair.match(/^(.+)=(\d+):(\d+)$/);
          if (match)
            engines[match[1]] = {
              ns: Number(match[2]),
              capacity: Math.max(1, Number(match[3]))
            };
        }
        sample.clients[`${words[1]} ${words[2]}`] = {
          pdev: words[1],
          engines
        };
      } else if (kind === "fan" && words.length >= 4) {
        sample.fans.push({
          chip: words[1],
          input: words[2],
          rpm: Number(words[3]) || 0,
          label: words.slice(4).join(" ")
        });
      }
    }
    return sample;
  }

  function cpuPercent(before, after) {
    if (!before || !after)
      return 0;
    const total = list => list.reduce((sum, value) => sum + value, 0);
    const idle = list => (list[3] ?? 0) + (list[4] ?? 0);
    const spent = total(after) - total(before);
    if (spent <= 0)
      return 0;
    return clampPercent((1 - (idle(after) - idle(before)) / spent) * 100);
  }

  function engineBusy(before, after, pdev, seconds) {
    if (seconds <= 0)
      return 0;
    const busy = {};
    for (const key in after) {
      const client = after[key];
      const old = before[key];
      if (client.pdev !== pdev || !old)
        continue;
      for (const name in client.engines) {
        const was = old.engines[name];
        if (!was)
          continue;
        const engine = client.engines[name];
        busy[name] = (busy[name] ?? 0) + Math.max(0, engine.ns - was.ns) / engine.capacity;
      }
    }
    const most = Object.values(busy).reduce((top, ns) => Math.max(top, ns), 0);
    return clampPercent(most / (seconds * 1e9) * 100);
  }

  function gpuStats(before, after, seconds) {
    return after.gpus.map(gpu => {
      let busy = 0;
      if (gpu.awake)
        busy = gpu.busy >= 0 ? clampPercent(gpu.busy) : gpu.driver === "nvidia" ? -1 : engineBusy(before.clients, after.clients, gpu.pdev, seconds);
      return {
        pdev: gpu.pdev,
        name: vendors[gpu.vendor] ?? gpu.driver,
        primary: gpu.primary,
        awake: gpu.awake,
        busy
      };
    });
  }

  function pickGpu(list) {
    return list.find(gpu => !gpu.primary && gpu.awake) ?? list.find(gpu => gpu.primary) ?? list[0] ?? null;
  }

  function fanStats(list) {
    const others = list.some(fan => fan.chip !== "acpi_fan");
    return list.filter(fan => !(others && fan.chip === "acpi_fan"));
  }

  function usage(used, total) {
    return total > 0 ? {
      used,
      total,
      percent: clampPercent(used / total * 100)
    } : null;
  }

  function clampPercent(value) {
    return Math.max(0, Math.min(100, value || 0));
  }

  function has(id) {
    if (id === "gpu")
      return gpus.length > 0;
    if (id === "swap")
      return swap !== null;
    if (id === "fan")
      return fans.length > 0;
    return metrics.includes(id);
  }

  function setInPill(id, on) {
    const current = Settings.resourcesPill;
    Settings.set("resourcesPill", metrics.filter(other => other === id ? on : current.includes(other)));
  }

  function percentOf(id) {
    if (id === "cpu")
      return ready ? cpu : -1;
    if (id === "gpu")
      return gpu?.busy ?? -1;
    if (id === "ram" || id === "swap" || id === "disk")
      return root[id]?.percent ?? -1;
    return -1;
  }

  function level(id, percent) {
    const limits = Theme.resourceLimits[id];
    if (!limits || percent < 0)
      return 0;
    return percent >= limits[1] ? 2 : percent >= limits[0] ? 1 : 0;
  }

  function colorOf(id, percent) {
    return [Theme.resources, Theme.warn, Theme.bad][level(id, percent)];
  }

  function extend(history, key, value) {
    if (value === null || value === undefined || value < 0)
      return;
    history[key] = (history[key] ?? []).concat([value]).slice(-Theme.resourceHistory);
  }

  function summarize(before, after, old) {
    const seconds = after.time - before.time;
    const cores = after.cpus.slice(1).map((times, index) => cpuPercent(before.cpus[index + 1], times));
    const mem = after.mem;
    const ram = mem ? usage(mem.total - mem.available, mem.total) : null;
    const swap = mem ? usage(mem.swapTotal - mem.swapFree, mem.swapTotal) : null;
    const disk = after.disk ? {
      used: after.disk.used,
      total: after.disk.size,
      percent: clampPercent(after.disk.used / Math.max(1, after.disk.used + after.disk.free) * 100)
    } : null;
    const gpus = gpuStats(before, after, seconds);
    const cpu = cpuPercent(before.cpus[0], after.cpus[0]);
    const history = Object.assign({}, old.history);
    extend(history, "cpu", cpu);
    extend(history, "ram", ram?.percent);
    extend(history, "swap", swap?.percent);
    for (const gpu of gpus)
      extend(history, "gpu " + gpu.pdev, gpu.busy);
    return {
      ready: true,
      cpu,
      cores,
      ram,
      swap,
      disk,
      gpus,
      fans: fanStats(after.fans),
      history
    };
  }

  function collect(line) {
    if (line !== "end") {
      lines.push(line);
      return;
    }
    const sample = parse(lines);
    lines = [];
    sample.disk = sample.disk ?? previous?.disk ?? null;
    if (previous)
      stats = summarize(previous, sample, stats);
    previous = sample;
  }

  Process {
    command: ["sh", Paths.scripts + "/resources.sh", String(Theme.resourcePoll / 1000), String(Math.round(Theme.resourceDiskPoll / Theme.resourcePoll))]
    running: root.active
    stdout: SplitParser {
      onRead: line => root.collect(line)
    }
  }
}
