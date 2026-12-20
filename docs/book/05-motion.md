# 5. Motion

[PHILOSOPHY](../PHILOSOPHY.md) says motion is part of the design: an animation should explain what just happened. This chapter builds the piece most of yurice's motion runs on, a damped spring of about 60 lines, and then the small components that use it to show, hide and switch things.

## Why not just `NumberAnimation`?

QtQuick's standard animation goes from A to B in a fixed duration along an easing curve. That's perfect for a hover fade, and it falls apart in two common situations.

The first is interruptions. You click an island and it starts growing into a panel. Halfway through, you move the mouse away and it should shrink back. A duration animation either finishes first, which feels laggy, or restarts from the current value with zero speed, which feels like hitting a wall.

The second is matching the compositor. niri animates windows with springs. When a window slides and a panel opens at the same moment, a cubic curve next to a spring looks like two programs. It is two programs, but it shouldn't look like it.

A spring solves both. It doesn't have a duration, it has physics: a target it's pulled toward, and a velocity it keeps. Change the target mid-flight and it curves toward the new one, carrying its momentum.

## The physics, briefly

Picture a weight on a spring, sliding through honey. The spring pulls the weight toward the target with a force proportional to the distance, `-k · x`, where `k` is the stiffness and `x` is the distance from the target. The honey pushes back in proportion to the speed, `-c · v`, where `c` is the damping.

Each moment, the acceleration is `-k·x - c·v`. Add it to the velocity, add the velocity to the position, and repeat. That's the entire simulation.

The useful knob isn't `c` itself but the damping ratio. Below 1 the spring overshoots and wobbles. Above 1 it's sluggish. At exactly 1, called critically damped, it arrives as fast as possible without overshooting. yurice uses 1.0 with a stiffness of 800 by default, the same values niri uses for its own movement springs. The "Spring" animation preset in the settings lowers the ratio to `Theme.bouncyDamping` (0.7), which overshoots by about 5% and settles after one small bounce. A spring with less damping also moves faster, so the preset lowers the stiffness to `Theme.bouncyStiffness` (600) too. That way it gets halfway at the same time as the default spring, about 100 ms in (see the end of this chapter).

## Step 1: a spring you can see

Simplified first version:

```qml
Item {
  property real target: 0
  property real value: 0
  property real velocity: 0

  FrameAnimation {
    running: true
    onTriggered: {
      const k = 800, c = 2 * Math.sqrt(k);
      const x = value - target;
      velocity += (-k * x - c * velocity) * frameTime;
      value += velocity * frameTime;
    }
  }
}
```

`FrameAnimation` fires once per frame, with `frameTime` in seconds. Bind something's `x` to `value`, change `target`, and it glides there.

It has three problems. It runs forever, burning CPU even after it has settled. One big step per frame is unstable: on a slow frame (`frameTime` of 0.1s) a stiff spring overshoots wildly and can blow up to infinity. And it ignores niri's global animation speed.

## Step 2: the real Spring

Here's the full [`components/Spring.qml`](../../config/quickshell/components/Spring.qml):

```qml
Item {
  id: root

  property real target: 0
  property real value: 0
  property real velocity: 0
  property real stiffness: Theme.springStiffness
  property real dampingRatio: Theme.springDamping
  property real epsilon: Theme.springEpsilon
  property real slowdown: Theme.animSlowdown
  readonly property bool running: frames.running
  readonly property real progress: Math.max(0, Math.min(1, value))
  readonly property bool present: value > 0.001 && (target > 0 || velocity <= 0)

  signal settled

  function snap() {
    frames.stop();
    velocity = 0;
    value = target;
  }

  function jump(to) {
    frames.stop();
    velocity = 0;
    value = to;
    target = to;
  }

  function start() {
    if (target !== value || velocity !== 0)
      frames.start();
  }

  onTargetChanged: start()

  FrameAnimation {
    id: frames

    onTriggered: {
      const k = root.stiffness;
      const c = 2 * root.dampingRatio * Math.sqrt(k);
      let dt = Math.min(frameTime, 0.05) / root.slowdown;
      let x = root.value - root.target;
      let v = root.velocity;
      while (dt > 0) {
        const h = Math.min(0.001, dt);
        v += (-k * x - c * v) * h;
        x += v * h;
        dt -= h;
      }
      if (Math.abs(x) < root.epsilon && Math.abs(v) < root.epsilon) {
        stop();
        root.velocity = 0;
        root.value = root.target;
        root.settled();
      } else {
        root.velocity = v;
        root.value = root.target + x;
      }
    }
  }
}
```

Each problem from step 1 has its fix.

It only runs while moving. `onTargetChanged` starts the frame loop through `start()`, and once both distance and speed drop below `epsilon` it stops, lands exactly on the target and fires `settled`. A settled spring costs nothing.

It's stable. The frame time is capped at 50 ms and then split into 1 ms sub-steps (`while (dt > 0)`), so a slow frame does more small steps instead of one huge one, and even a stiff spring can't explode. Each sub-step is semi-implicit Euler: velocity first, then position using the new velocity. It's simple, and stable for springs.

It respects niri's speed. `dt` is divided by `slowdown`. niri's config has `animations { slowdown 1.7 }`, and `Theme.animSlowdown` is the same 1.7. Change both together and the shell and the compositor keep moving at the same pace.

There are two escape hatches. `snap()` jumps straight to the current target. Most users call it from `Component.onCompleted`, so things start in the right place instead of animating in when the shell loads. Things that should animate in when they are created call `start()` there instead. `jump(to)` sets value and target at once with no animation, and the slider uses it while you drag (step 4).

`progress` is `value` clamped to 0–1. Many springs here go from 0 to 1, and `progress` is the safe one to drive opacity with, since opacity must never go negative even if the spring overshoots slightly.

`present` is the flag to drive `visible` with. It is false at rest at 0, and also while a spring that is closing bounces back up from below 0, so a closed thing never comes back for a frame with a negative width.

## Step 3: Reveal and Collapse

The most common animated thing in a bar is something appearing next to something else. Hover the clock and the date slides out beside it. [`components/Reveal.qml`](../../config/quickshell/components/Reveal.qml) does this for widths:

```qml
Item {
  id: root

  property bool shown: false
  property real leading: Theme.pillIconGap
  default property alias content: holder.data

  readonly property real stackGap: Utility.stackGap(root, false)

  implicitWidth: (holder.childrenRect.width + leading + stackGap) * spring.value - stackGap
  implicitHeight: Theme.pillHeight
  clip: true
  visible: spring.present

  Spring {
    id: spring
    target: root.shown ? 1 : 0
    Component.onCompleted: snap()
  }

  Item {
    id: holder
    x: root.leading
    anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width
    height: childrenRect.height
    opacity: spring.progress
  }
}
```

[`components/Reveal.qml:5-33`](../../config/quickshell/components/Reveal.qml#L5-L33)

`default property alias content: holder.data` means whatever you nest inside a `Reveal { … }` actually goes into `holder`, so callers write natural QML. This is the standard QML way to make a container component.

The width is the content's width times the spring. The children never squash, because they're clipped; what gets wider is the window onto them, so the content looks like it slides out from behind its neighbour. And `visible: spring.present` makes a fully hidden reveal invisible, so it costs nothing to draw.

`stackGap` is the part that keeps neighbours from jumping. Inside a `Row` with `spacing`, the row puts that gap next to every visible child, including a reveal that's 0 pixels wide. If the width only shrank to 0, the gap would vanish in one frame when `visible` turns false. So the reveal counts the gap as part of itself and shrinks to minus the gap: at the end, its width and the row's gap cancel out, and turning invisible changes nothing on screen. [`Utility.stackGap`](../../config/quickshell/components/Utility.qml) reads the spacing from a `Row` (for `Reveal`) or a `Column` (for `Collapse`) and returns 0 for anything else, so this works wherever the component is placed. `BarSlot` in chapter 10 does the same with the bar's gap.

Here's how the clock uses it:

```qml
  Reveal {
    shown: root.expanded
    leading: Theme.pillSegmentGap

    Text {
      text: Qt.formatDateTime(Clock.date, "ddd dd MMM")
      ...
    }
  }
```

[`modules/bar/TimeIsland.qml:48-59`](../../config/quickshell/modules/bar/TimeIsland.qml#L48-L59)

[`components/Collapse.qml`](../../config/quickshell/components/Collapse.qml) is the same idea turned 90 degrees, for heights inside panels. It adds one touch: the content also slides `Theme.collapseDrop` (12) pixels down as it appears (`y: root.leading + (root.progress - 1) * Theme.collapseDrop`), so new rows drop into place instead of being uncovered. It uses the same `stackGap` trick for the spacing of the `Column` it sits in, and `smoothResize: true` also animates changes to the height of the content while it's open, for forms whose fields come and go. With `animateIn: true` a new `Collapse` opens from closed instead of starting open, which is how a row added to a list can arrive the same way a removed one leaves.

## Step 4: springs in ordinary components

Once a spring exists, small components start using it.

The slider's value can change from outside, for example when you press a volume key. The handle should glide there, but while you drag it, it must follow your finger exactly:

```qml
  onValueChanged: pressed ? spring.jump(value) : spring.target = value
```

[`components/Slider.qml:36`](../../config/quickshell/components/Slider.qml#L36)

That's the reason `jump()` exists.

The bar uses one to hide. When a window covers the whole screen, the bar slides up out of the way:

```qml
  readonly property real hideOffset: -(Theme.barMarginTop + Theme.barHeight + 8) * hide.value
  ...
  Spring {
    id: hide
    target: root.shown ? 0 : 1
  }
```

[`modules/bar/Bar.qml:25-45`](../../config/quickshell/modules/bar/Bar.qml#L25-L45)

Two lines of logic. `shown` is false when the binding from chapter 2 flips `covered` (chapter 10 covers the exceptions), the spring turns it into motion, and the offset follows.

Notice the shape that keeps repeating: a boolean becomes a 0→1 spring, and every animated property is a formula of that one number. Width, opacity and offset can't drift apart, because they're the same number.

## Step 5: TabTransition, when a spring isn't right

Not everything should be a spring. Switching between views is a sequence: the old content fades out and slides away, the content is swapped, then the new content slides in. The slide direction depends on whether the new view is to the left or the right.

[`components/TabTransition.qml`](../../config/quickshell/components/TabTransition.qml) is an invisible object that produces three numbers, `shown`, `fade` and `slide`, for the panel to bind to:

```qml
  onCurrentChanged: {
    if (shown === "" || !animate) {
      snap();
      return;
    }
    if (current === shown && !running)
      return;
    direction = rank(current) >= rank(shown) ? 1 : -1;
    enter.stop();
    readyLimit.stop();
    waiting = false;
    leave.restart();
  }
```

[`components/TabTransition.qml:65-77`](../../config/quickshell/components/TabTransition.qml#L65-L77)

`leave` fades to 0 and slides half of `Theme.slideDistance` away over `Theme.animPress`. When it finishes, `swap()` sets `shown` to the new key and jumps `slide` to the far side, and `enter` brings both back over `Theme.animMove` and `Theme.animSlide`. Changing `current` again halfway restarts from wherever the numbers are, so fast clicking never jumps.

A few properties cover the cases that aren't plain tabs:

- `rank` turns a key into a position. It defaults to the index in `order`. The avatar browser ranks folders by depth, so opening a folder slides left and going up slides right, and the calendar ranks months as `year * 12 + month`.
- `animate: false` makes every change snap. The island uses it so a panel that opens from closed appears without a slide.
- `ready` holds the new content back until it can be drawn. The avatar browser binds it to its folder model being loaded, so the grid doesn't slide in empty. `Theme.transitionReadyLimit` caps the wait.
- `vertical` moves the slide to `slideY`. The calendar sets it for jumps of a year or more, so months move sideways and years move up and down.

The panel stays in charge of what is shown. The transition only tells it when to swap, and how far to offset and fade. Here's the wallpaper panel switching between its library and search tabs:

```qml
  TabTransition {
    id: transition
    current: root.tab
    order: ["library", "search"]
  }
  ...
  Loader {
    id: content
    ...
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }
    active: transition.shown !== ""
    sourceComponent: transition.shown === "search" ? searchTab : libraryTab
  }
```

[`modules/bar/WallpaperPanel.qml`](../../config/quickshell/modules/bar/WallpaperPanel.qml)

Everything that moves sideways between views uses this one component: the tabs in the wallpaper, weeb and tray panels, the output tabs in display settings, switching between Wi-Fi and Bluetooth in the connectivity island, the user panel's sub-views, the avatar browser's folders and the calendar's months. So they all move the same way.

## Choosing the tool

The direction of the motion follows the layout. Things that are side by side, like tabs, sibling panels and steps you drill into and back out of, slide sideways. Things that open inside a column, like a network's details or a form under a button, fold open vertically.

| Situation                                                          | Use                                                                                 |
| ------------------------------------------------------------------ | ----------------------------------------------------------------------------------- |
| Switching between tabs, sibling panels, or into and out of a view  | `TabTransition`                                                                     |
| Something appears inside a column                                  | `Collapse`                                                                          |
| Something appears inside a row or pill                             | `Reveal`                                                                            |
| Rows added to or removed from a list                               | `LiveList`, or a `Spring` per item as in the dock (chapter 13)                      |
| Something moves, grows, or can be interrupted                      | `Spring`                                                                            |
| A short color or opacity change on hover or press                  | `Behavior` + `NumberAnimation` / `ColorAnimation` with a `Theme.anim*` duration     |
| Press and hover feedback                                           | `scale` with `Theme.pressScale`, `Theme.pressScaleLarge` or `Theme.hoverScale`      |

Curves come from the theme too: `Theme.easeOut` for things arriving, `Theme.easeIn` for things leaving, `Theme.easeInOut` for loops and crossfades, and `Theme.easePop` for the few small things that should overshoot, like the hover highlight. Nothing outside `Theme.qml` names an `Easing` value. Every `easeOut` animation also sets `easing.overshoot: Theme.easeOvershoot`. With the default "Easing" preset `easeOut` is `OutCubic`, which ignores it. With the "Spring" preset `easeOut` becomes `OutBack`, and the overshoot of 1.0 gives about the same small bounce as the springs.

The preset is the `animationPreset` setting, picked under Animations on the user island's settings page (chapter 15). [`services/Motion.qml`](../../config/quickshell/services/Motion.qml) passes it to `Theme.animationPreset`, which switches `springStiffness`, `springDamping` and `easeOut`. It also writes `~/.cache/yurice/niri-animations.kdl`, so niri's own springs get the same damping, stiffness and epsilon (chapter 21). The login screen can't read your settings, so your session also publishes the preset as `motion.json`, and the greeter sets `Theme.animationPreset` from it (chapter 20).

We now have text, icons, images and motion. The last foundation is the set of bigger building blocks every panel is made of.
