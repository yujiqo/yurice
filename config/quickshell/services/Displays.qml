pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property string kdlPath: Paths.custom + "/niri/outputs.kdl"
  readonly property int confirmSeconds: 10

  property bool editing: false
  property string selected: ""
  property string fallback: ""
  property var outputs: []
  property var draft: ({})
  property var snapshot: null
  property int countdown: 0
  property bool busy: false
  property string error: ""
  property bool resume: false
  property var confirmScreens: []
  property int views: 0
  readonly property bool confirming: snapshot !== null
  readonly property bool dirty: outputs.some(o => !same(draft[o.name], stateOf(o)))
  readonly property int enabledCount: outputs.filter(o => draft[o.name]?.enabled ?? o.enabled).length
  property bool outputsSettling: false

  signal outputsSettled

  function holdOutputs() {
    outputsSettling = true;
    outputHold.restart();
  }

  function open() {
    editing = true;
    refresh();
  }

  function close() {
    editing = false;
    resume = false;
  }

  function detach() {
    editing = false;
  }

  function scheduleResume() {
    if (resume)
      resumeTimer.restart();
  }

  function refresh() {
    if (!reader.running)
      reader.running = true;
  }

  function normalizeTransform(value) {
    const t = String(value ?? "Normal").toLowerCase().replace(/^_/, "");
    return t.startsWith("flipped") && t !== "flipped" ? "flipped-" + t.slice(7) : t;
  }

  function stateOf(output) {
    return {
      enabled: output.enabled,
      width: output.mode.width,
      height: output.mode.height,
      refresh: output.mode.refresh,
      scale: output.scale,
      transform: output.transform,
      x: output.x,
      y: output.y
    };
  }

  function same(a, b) {
    return JSON.stringify(a) === JSON.stringify(b);
  }

  function monitorId(output) {
    const unnamed = output.make === "Unknown" && output.model === "Unknown" && !output.serial;
    return unnamed ? output.name : `${output.make} ${output.model} ${output.serial ?? "Unknown"}`;
  }

  function keyedByMonitor(stored, connected) {
    const moved = connected.filter(o => o.id !== o.name && stored[o.name]);
    if (moved.length === 0)
      return stored;
    const next = Object.assign({}, stored);
    moved.forEach(o => {
      next[o.id] = next[o.id] ?? next[o.name];
      delete next[o.name];
    });
    return next;
  }

  function modeText(state) {
    return `${state.width}x${state.height}@${(state.refresh / 1000).toFixed(3)}`;
  }

  function parse(text) {
    let data = {};
    try {
      data = JSON.parse(text);
    } catch (e) {
      error = "Couldn't read outputs from niri";
      return;
    }
    const connected = Object.values(data).map(o => Object.assign({
        id: monitorId(o)
      }, o));
    const saved = Settings.values.outputs ?? {};
    const stored = keyedByMonitor(saved, connected);
    if (stored !== saved && !confirming)
      save(stored);
    const list = connected.map(o => {
      const modes = (o.modes ?? []).map(m => ({
            width: m.width,
            height: m.height,
            refresh: m.refresh_rate,
            preferred: m.is_preferred
          }));
      const enabled = o.current_mode !== null && o.current_mode !== undefined && !!o.logical;
      let mode = enabled ? modes[o.current_mode] : null;
      if (!mode) {
        const match = (stored[o.id]?.mode ?? "").match(/^(\d+)x(\d+)(?:@([\d.]+))?$/);
        mode = match ? modes.filter(m => m.width === +match[1] && m.height === +match[2]).sort((a, b) => Math.abs(a.refresh - (+match[3] || 0) * 1000) - Math.abs(b.refresh - (+match[3] || 0) * 1000))[0] : null;
      }
      mode = mode ?? modes.find(m => m.preferred) ?? modes[0] ?? {
        width: 0,
        height: 0,
        refresh: 0
      };
      return {
        id: o.id,
        name: o.name,
        title: [o.make, o.model].filter(s => s && s !== "Unknown").join(" ") || o.name,
        modes: modes,
        enabled: enabled,
        mode: {
          width: mode.width,
          height: mode.height,
          refresh: mode.refresh
        },
        scale: o.logical?.scale ?? stored[o.id]?.scale ?? 1,
        transform: normalizeTransform(o.logical?.transform ?? stored[o.id]?.transform),
        x: o.logical?.x ?? stored[o.id]?.position?.x ?? 0,
        y: o.logical?.y ?? stored[o.id]?.position?.y ?? 0
      };
    }).sort((a, b) => a.x - b.x || a.name.localeCompare(b.name));
    const previous = outputs;
    outputs = list;
    if (!confirming) {
      const next = {};
      list.forEach(o => {
        const old = previous.find(p => p.name === o.name);
        const edited = old && draft[o.name] && !same(draft[o.name], stateOf(old));
        next[o.name] = edited ? draft[o.name] : stateOf(o);
      });
      draft = next;
    }
    if (!list.some(o => o.name === selected))
      selected = list[0]?.name ?? "";
    error = "";
    updateFallback();
  }

  function updateFallback() {
    const enabled = outputs.filter(o => o.enabled).map(o => o.name);
    if (outputs.length > 0 && enabled.length === 0) {
      fallback = (outputs.find(o => o.name.startsWith("eDP")) ?? outputs[0]).name;
      Quickshell.execDetached(["niri", "msg", "output", fallback, "on"]);
    } else if (fallback !== "" && enabled.some(name => name !== fallback)) {
      if (Settings.values.outputs?.[outputs.find(o => o.name === fallback)?.id]?.off)
        Quickshell.execDetached(["niri", "msg", "output", fallback, "off"]);
      fallback = "";
    }
  }

  function update(name, changes) {
    if (confirming || !draft[name])
      return;
    const next = Object.assign({}, draft);
    const before = draft[name];
    const after = Object.assign({}, before, changes);
    next[name] = after;
    const resized = ["width", "height", "scale", "transform"].some(k => k in changes);
    if (resized && before.enabled && after.enabled) {
      const was = sizeOf(before);
      const now = sizeOf(after);
      const dw = now.width - was.width;
      const dh = now.height - was.height;
      Object.keys(next).forEach(other => {
        if (other === name || !next[other].enabled)
          return;
        const s = next[other];
        const moved = Object.assign({}, s);
        if (s.x >= before.x + was.width - 1)
          moved.x = s.x + dw;
        if (s.y >= before.y + was.height - 1)
          moved.y = s.y + dh;
        next[other] = moved;
      });
    }
    if (changes.enabled === true) {
      const placed = snapIn(next, name, after.x, after.y);
      next[name] = Object.assign({}, after, placed);
    }
    draft = next;
  }

  function sizeOf(state) {
    const scale = state.scale > 0 ? state.scale : 1;
    const w = Math.round(state.width / scale);
    const h = Math.round(state.height / scale);
    const rotated = ["90", "270", "flipped-90", "flipped-270"].includes(state.transform);
    return rotated ? {
      width: h,
      height: w
    } : {
      width: w,
      height: h
    };
  }

  function rectOf(states, name, x, y) {
    const size = sizeOf(states[name]);
    return {
      x: x ?? states[name].x,
      y: y ?? states[name].y,
      width: size.width,
      height: size.height
    };
  }

  function overlaps(a, b) {
    return a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
  }

  function snapIn(states, name, px, py) {
    const others = Object.keys(states).filter(n => n !== name && states[n].enabled).map(n => rectOf(states, n));
    const self = rectOf(states, name, px, py);
    if (others.length === 0)
      return {
        x: Math.round(px),
        y: Math.round(py)
      };
    const threshold = Math.max(self.width, self.height) * 0.08;
    const align = (value, targets) => {
      let best = value;
      let distance = threshold;
      targets.forEach(t => {
        if (Math.abs(value - t) < distance) {
          distance = Math.abs(value - t);
          best = t;
        }
      });
      return best;
    };
    const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    const candidates = [];
    others.forEach(r => {
      const ys = [r.y, r.y + r.height - self.height, r.y + (r.height - self.height) / 2];
      const xs = [r.x, r.x + r.width - self.width, r.x + (r.width - self.width) / 2];
      const y = align(clamp(py, r.y - self.height + 1, r.y + r.height - 1), ys);
      const x = align(clamp(px, r.x - self.width + 1, r.x + r.width - 1), xs);
      candidates.push({
        x: r.x + r.width,
        y: y
      });
      candidates.push({
        x: r.x - self.width,
        y: y
      });
      candidates.push({
        x: x,
        y: r.y + r.height
      });
      candidates.push({
        x: x,
        y: r.y - self.height
      });
    });
    let best = null;
    let bestDistance = Infinity;
    candidates.forEach(c => {
      const rect = {
        x: c.x,
        y: c.y,
        width: self.width,
        height: self.height
      };
      if (others.some(r => overlaps(rect, r)))
        return;
      const d = Math.hypot(c.x - px, c.y - py);
      if (d < bestDistance) {
        bestDistance = d;
        best = c;
      }
    });
    best = best ?? {
      x: Math.max(...others.map(r => r.x + r.width)),
      y: others[0].y
    };
    return {
      x: Math.round(best.x),
      y: Math.round(best.y)
    };
  }

  function move(name, px, py) {
    if (confirming || !draft[name])
      return;
    const placed = snapIn(draft, name, px, py);
    update(name, placed);
  }

  function setResolution(name, width, height) {
    const output = outputs.find(o => o.name === name);
    const current = draft[name];
    if (!output || !current)
      return;
    const rates = output.modes.filter(m => m.width === width && m.height === height).map(m => m.refresh);
    const keep = rates.find(r => r === current.refresh);
    update(name, {
      width: width,
      height: height,
      refresh: keep ?? Math.max(...rates)
    });
  }

  function reset() {
    if (confirming)
      return;
    const next = {};
    outputs.forEach(o => next[o.name] = stateOf(o));
    draft = next;
  }

  function commandsFor(states) {
    const lines = [];
    const names = Object.keys(states);
    names.filter(n => states[n].enabled).forEach(n => {
      const s = states[n];
      const q = `'${n}'`;
      lines.push(`niri msg output ${q} on`);
      lines.push(`niri msg output ${q} mode ${modeText(s)}`);
      lines.push(`niri msg output ${q} scale ${s.scale}`);
      lines.push(`niri msg output ${q} transform ${s.transform}`);
      lines.push(`niri msg output ${q} position set -- ${Math.round(s.x)} ${Math.round(s.y)}`);
    });
    outputs.filter(o => o.enabled && states[o.name]?.enabled === false).forEach(o => lines.push(`niri msg output '${o.name}' off`));
    return lines.join("\n");
  }

  function run(states) {
    busy = true;
    runner.command = ["sh", "-c", commandsFor(states)];
    runner.running = true;
  }

  function apply() {
    if (confirming || busy || !dirty || enabledCount === 0)
      return;
    const before = {};
    outputs.forEach(o => before[o.name] = stateOf(o));
    const changed = outputs.filter(o => !same(draft[o.name], before[o.name]) && draft[o.name].enabled).map(o => o.name);
    const fallback = Niri.focusedOutput || outputs.find(o => draft[o.name]?.enabled)?.name || "";
    confirmScreens = changed.length > 0 ? changed : [fallback];
    snapshot = before;
    resume = editing;
    if (Panels.name === "user")
      Panels.close();
    run(draft);
    countdown = confirmSeconds;
    confirmTimer.restart();
  }

  function revert() {
    if (!confirming)
      return;
    confirmTimer.stop();
    const previous = snapshot;
    snapshot = null;
    countdown = 0;
    draft = previous;
    run(previous);
    scheduleResume();
  }

  function keep() {
    if (!confirming)
      return;
    confirmTimer.stop();
    const before = snapshot;
    snapshot = null;
    countdown = 0;
    scheduleResume();
    const stored = Object.assign({}, keyedByMonitor(Settings.values.outputs ?? {}, outputs));
    outputs.forEach(o => {
      const s = draft[o.name];
      if (!s)
        return;
      stored[o.id] = {
        off: !s.enabled && (before[o.name]?.enabled || (stored[o.id]?.off ?? false)),
        mode: modeText(s),
        scale: s.scale,
        transform: s.transform,
        position: {
          x: Math.round(o.enabled ? o.x : s.x),
          y: Math.round(o.enabled ? o.y : s.y)
        }
      };
    });
    save(stored);
  }

  function save(stored) {
    Settings.set("outputs", stored);
    kdl.setText(kdlFor(stored));
  }

  function kdlFor(stored) {
    const isConnector = id => !id.includes(" ");
    const blocks = Object.keys(stored).sort((a, b) => isConnector(a) - isConnector(b) || a.localeCompare(b)).map(id => {
      const o = stored[id];
      const lines = [`output ${JSON.stringify(id)} {`];
      if (o.off)
        lines.push("  off");
      if (o.mode)
        lines.push(`  mode "${o.mode}"`);
      lines.push(`  scale ${o.scale ?? 1}`);
      lines.push(`  transform "${o.transform ?? "normal"}"`);
      if (o.position)
        lines.push(`  position x=${o.position.x} y=${o.position.y}`);
      lines.push("", "  hot-corners {", "    off", "  }", "}");
      return lines.join("\n");
    });
    return blocks.join("\n\n") + "\n";
  }

  Timer {
    id: confirmTimer
    interval: 1000
    repeat: true
    onTriggered: {
      root.countdown--;
      if (root.countdown <= 0)
        root.revert();
    }
  }

  Process {
    id: reader
    command: ["niri", "msg", "-j", "outputs"]
    stdout: StdioCollector {
      onStreamFinished: root.parse(text)
    }
  }

  Process {
    id: runner
    stderr: StdioCollector {
      id: runnerErrors
    }
    onExited: code => {
      root.busy = false;
      if (code !== 0) {
        root.error = "niri rejected the change";
        console.warn("Displays:", runnerErrors.text.trim());
      }
      settle.restart();
    }
  }

  Timer {
    id: resumeTimer
    interval: 900
    onTriggered: {
      root.resume = false;
      if (root.views > 0)
        return;
      root.editing = true;
      root.refresh();
      Panels.open("user");
    }
  }

  Timer {
    id: settle
    interval: 300
    onTriggered: root.refresh()
  }

  Timer {
    id: outputHold
    interval: 400
    onTriggered: {
      root.outputsSettling = false;
      root.outputsSettled();
      root.refresh();
    }
  }

  Connections {
    target: Quickshell
    function onScreensChanged() {
      root.holdOutputs();
      root.refresh();
    }
  }

  FileView {
    id: kdl
    path: root.kdlPath
    blockWrites: true
    printErrors: false
  }

  Component.onCompleted: refresh()
}
