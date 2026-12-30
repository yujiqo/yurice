# 20. Lock screen, greeter and session

The lock screen and the login screen look the same on purpose: your wallpaper, the time in the middle, a small avatar and your name at the bottom, and a password field that opens when you press any key or click. They're built from one shared component. The difference is who checks the password. The lock screen asks PAM directly. The login screen asks greetd, which then starts your session.

This is also the part of the shell where a bug costs the most. A broken panel is annoying. A broken lock screen either leaves your machine open or locks you out. A lot of this chapter is about what happens when something goes wrong.

## The shared face

[`modules/lock/LockSurface.qml`](../../config/quickshell/modules/lock/LockSurface.qml) draws the screen and knows nothing about authentication. It takes the wallpaper, the list of users with their avatars, which user is selected, error text, clock text, battery state, Caps Lock and keyboard layout as plain properties, and reports what you do as signals: `promptRequested`, `submitted(password)`, `powerRequested(action)`, `userSelected(index)`. The lock screen and the greeter each wire it to their own service.

Everything in it is driven by one number, `reveal`, from 0 to 1:

```qml
  readonly property real lockScale: 1 + Theme.lockZoom * (1 - reveal)
```

[`modules/lock/LockSurface.qml:38`](../../config/quickshell/modules/lock/LockSurface.qml#L38)

The wallpaper, avatar and name fade in with `reveal` and settle from 125% to 100% scale. The pattern is chapter 5's, one number and everything derived from it, just with a fixed-length `NumberAnimation` of 550 ms instead of a spring, since locking is never interrupted halfway.

The password field sits in a `Collapse` and opens on every screen, because the screen that gets your keys isn't always the one you're looking at. niri sends keys to the lock surface on its focused output, which can be a monitor that's turned off. Only the `primary` screen, the one where you pressed a key or clicked, has a real field. On the others the field is disabled and shows the same number of dots: the primary field reports its length with the `typed(length)` signal, the service keeps it in `typedLength`, and every other surface fills its field with that many `*` through `mirrorText`. The password itself never leaves the primary screen. Clicking another screen makes it the primary one and starts an empty field there. Below the field, reboot and power off (and firmware setup on UEFI machines) use the same press-twice arming as the power menu in chapter 18.

The screen has two layouts, driven by a second number: a `Spring` called `stage` that goes to 1 while the prompt is open and back to 0 when it closes. While idle, the time and date sit in the middle of the screen, and the users sit small in a row at the bottom, above the power buttons. The lock screen passes only you, so its row has one avatar. When the prompt opens, the clock moves up near the top, and the selected user grows to full size and slides into the center, with the password field under them. The other users stay at the bottom. The clock's position is a lerp between two `y` values, so pressing `Esc` halfway reverses the motion from where it is.

Each user in the row has two springs of its own. `emphasis` goes to 1 for the selected user and scales it from `Theme.lockUserRowScale` up to `Theme.lockUserIdleScale`, so the selected one is a bit bigger than the others. `lift` goes to 1 while the prompt is open for the selected user, and moves it from its place in the row to the center while it scales to 1. Its slot in the row shrinks to nothing as it lifts, so the others close the gap. The slots are in a `Row` only to measure where each user sits. The avatar and name set `parent: content`, because a `Row` doesn't draw an item whose width is 0, and that would hide the lifted user along with its empty slot.

Any key opens the prompt, except modifiers, `Esc` and shortcuts with `Ctrl`, `Alt` or `Super`. A printable key is kept in `pendingText` and becomes the first character in the field, so the key you started with isn't lost. With more than one user, `←` and `→` select the previous or next user instead, and clicking a user selects it and opens the prompt.

The clock has no card behind it. For contrast on bright wallpapers, the wallpaper is covered by a `Theme.surface` layer at `Theme.lockWallpaperDim` opacity, which darkens it with dark colors and lightens it with light ones, so it always moves away from the text color. On top of that, a copy of the time and date in `Theme.surface` sits a few pixels lower and goes through `Blur`, which gives a soft shadow without `MultiEffect`. The weather in `dateExtras` can't be in two places, so the copy reserves its width with an empty item instead.

The corners hold status and controls. Battery is a pill in the top-right corner and only shows when `Battery.available` says there's a laptop battery. UPower is on the system bus, so the greeter can read it too. The password field shows the keyboard layout when there's more than one, and a Caps Lock icon, inside the field next to the eye button. `PasswordField` has a `trailing` slot for them, and the text stops before the slot so it never runs under the icons. Each one is a `Reveal`, so turning Caps Lock on or off slides the icon in or out. Caps Lock comes from [`services/CapsLock.qml`](../../config/quickshell/services/CapsLock.qml), which only reads the LED and depends on nothing else, so the greeter can use it without loading notifications. The layout comes from `Niri.currentLayout`, which is empty with a single layout. The greeter runs its own niri, and `Niri.qml` depends on nothing else either, so the greeter shows the layout too. Its niri config has no `xkb` section, so niri takes the layouts and the switch key from systemd-localed, the same `us,ru` and `grp:` options you set system-wide.

In transparent mode the pills (names, battery, power buttons, messages and the media controls) are see-through, with the wallpaper blurred behind them. niri doesn't blur behind lock surfaces, so `LockSurface` does it with a `Backdrop` and a `GlassPane` in each pill (chapter 4). The password field stays solid like the other text fields.

Two slots take things only the lock screen has. `dateExtras` sits next to the date, and the lock screen puts the current weather there. `extras` sits in the bottom-left corner of the primary screen, opposite the power buttons, and the lock screen puts [`modules/lock/LockMedia.qml`](../../config/quickshell/modules/lock/LockMedia.qml) there: the same animated [`EqualizerBars`](../../config/quickshell/components/EqualizerBars.qml) as the bar's media island, the playing track, and previous, play/pause and next buttons. It slides up and fades in when a player appears, and keeps showing the last track while it fades out. From the keyboard, the media keys do the same, since their niri binds are `allow-when-locked`.

## Locking

Wayland has a protocol made for lock screens, `ext-session-lock`. A client asks the compositor to lock, and from then on the compositor shows only that client's lock surfaces and sends input only to them. If the client crashes, the screen stays locked and shows a blank color. The compositor guarantees it, not the client. quickshell exposes this as `WlSessionLock`:

```qml
  WlSessionLock {
    locked: SessionLock.sessionLocked
    onSecureChanged: SessionLock.setSecured(secure)

    WlSessionLockSurface {
      id: surface
      color: Theme.scrim

      LockSurface {
        ...
        snapshot: SessionLock.snapshots[surface.screen?.name] ?? ""
        reveal: SessionLock.reveal
        interactive: SessionLock.phase === "locked"
        ...
        onSubmitted: password => SessionLock.submit(password)
      }
    }
  }
```

[`modules/lock/LockScreen.qml`](../../config/quickshell/modules/lock/LockScreen.qml)

`secure` becomes true when the compositor confirms the lock is in place. Until then, the service treats the screen as not locked yet.

### The phases

[`services/SessionLock.qml`](../../config/quickshell/services/SessionLock.qml) moves through named phases: `idle`, `settling`, `capturing`, `locking`, `locked`, `unlocking`, and `relocking` after a restart. Every function checks the phase first, so pressing the lock key twice, or the idle timer firing while you lock by hand, does nothing.

```qml
  function lock() {
    if (phase !== "idle")
      return;
    marker.setText("locked");
    const overlayOpen = Wallpapers.pickerOpen || Panels.isOpen || Session.isOpen || Launcher.isOpen;
    Wallpapers.pickerOpen = false;
    Panels.close();
    Session.close();
    Launcher.close();
    phase = "settling";
    settleLimit.restart();
    if (overlayOpen)
      settleDelay.restart();
    else
      Qt.callLater(proceed);
  }

  function proceed(force) {
    if (phase !== "settling")
      return;
    if (!force && (settleDelay.running || Displays.outputsSettling))
      return;
    settleLimit.stop();
    if (preparingForSleep)
      engage();
    else
      startCapture();
  }
```

[`services/SessionLock.qml:29-56`](../../config/quickshell/services/SessionLock.qml#L29-L56)

Locking starts by closing any open panel, launcher, power menu or picker, and waiting 450 ms for them to animate away if there were any. That's because the next step takes a picture of your screen. Even with nothing open, the next step waits one turn of the event loop, so whatever just closed is gone before anything new appears.

`proceed` also waits while `Displays.outputsSettling` is true. Chapter 8's `Displays` service sets it for 400 ms whenever `Quickshell.screens` changes, and emits `outputsSettled` when the time is up, which calls `proceed` again. The reason is a crash in Qt's Wayland code: if a new surface is created while a monitor is being removed, the compositor can tell it "you're on this output" for an output Qt has already dropped, and quickshell segfaults in `QWaylandSurface::surface_enter`. Waiting until the monitors stop changing avoids that.

`outputsSettling` is a plain property that the timer clears before it emits `outputsSettled`, not a binding to the timer's `running`. Inside a `Timer`'s `onTriggered`, `running` is already false, but properties bound to it still hold the old value until the handler returns. A bound version would make `proceed` see "still settling" on the very signal meant to release it, and the lock would never happen. As a last guard, `settleLimit` calls `proceed(true)` after 2 seconds, so waiting can delay the lock but never block it. That's still well inside logind's 5 second sleep delay.

### The transition

[`LockSnapshot.qml`](../../config/quickshell/modules/lock/LockSnapshot.qml) captures every screen with a `ScreencopyView`, the same tool as screenshots (chapter 19), and saves each capture with `grabToImage`. The lock surface then shows your desktop as it was, blurring and shrinking away while the wallpaper and avatar zoom in on top:

```qml
  Blur {
    anchors.fill: parent
    source: snapshotImage
    visible: root.reveal < 1 && snapshotImage.status === Image.Ready
    amount: root.reveal
    opacity: 1 - root.reveal
    scale: 1 - Theme.lockZoom * root.reveal
  }
```

[`modules/lock/LockSurface.qml:251-258`](../../config/quickshell/modules/lock/LockSurface.qml#L251-L258)

Like the screenshot overlays, the snapshot windows exist all the time, one per screen, with an empty input mask. Only the `ScreencopyView` inside is loaded, and only during `capturing`. So locking doesn't create a new surface on every screen just to take a picture.

This is why the panels have to close first. The snapshot is what you see at the start of the animation, and a half-closed panel frozen in it would look wrong.

The animation only starts when three things are true: the snapshot exists (or 500 ms have passed), every screen's lock surface has loaded its wallpaper, and the compositor has confirmed the lock. Each step has a timeout so a slow screen can't hold things up forever. While the animation plays, the session is already locked. The desktop you see shrinking away is only a picture of it.

### Checking the password

Passwords go to PAM, the system's authentication library, through quickshell's `PamContext`:

```qml
  PamContext {
    id: pam
    config: "login"
    onPamMessage: {
      if (responseRequired && root.authenticating)
        respond(root.pendingPassword);
    }
    onCompleted: result => {
      if (!root.authenticating)
        return;
      if (result === PamResult.Success)
        root.beginUnlock();
      else
        root.failAuth("Wrong password");
    }
    onError: {
      if (root.authenticating)
        root.failAuth("Can't check the password right now");
    }
  }
```

[`services/SessionLock.qml:280-299`](../../config/quickshell/services/SessionLock.qml#L280-L299)

It uses the system's `login` PAM config, the same rules as logging in on a console. That config also unlocks gnome-keyring. If the keyring daemon has stopped during the session, `pam_gnome_keyring` without `auto_start` only keeps the password for a session that the lock screen never opens, and the next app that wants a secret shows a "login keyring did not get unlocked" dialog. The NixOS module adds `auto_start` to the module's `auth` line, so an unlock starts the daemon and unlocks the keyring. On Arch and Debian, add `auto_start` to the `auth optional pam_gnome_keyring.so` line in `/etc/pam.d/login` yourself. The password is cleared from the service as soon as PAM is done, whether it succeeded or not. A 30 second timeout aborts a PAM conversation that never finishes.

The conversation starts as soon as the phase becomes `locked`, not when you press enter:

```qml
  function prepareAuth() {
    if (phase !== "locked" || pam.active)
      return;
    pam.start();
  }

  function submit(password) {
    if (phase !== "locked" || authenticating)
      return;
    error = "";
    authenticating = true;
    pendingPassword = password;
    authTimeout.restart();
    if (pam.responseRequired)
      pam.respond(password);
    else if (!pam.active && !pam.start())
      failAuth("Can't check the password right now");
  }
```

[`services/SessionLock.qml:177-194`](../../config/quickshell/services/SessionLock.qml#L177-L194)

`pam.start()` looks up your user with `getpwuid_r` on the shell's main thread, then forks the subprocess that runs PAM. On NixOS that lookup goes through nsncd, the NSS cache daemon, and when nsncd is busy (right after resume, while the network comes back) glibc waits up to 5 seconds for it. Started from `submit`, that wait froze the whole shell before the spinner could draw. Started at lock time, it happens while nobody is looking, and PAM is already waiting at its password prompt by the time you type. `submit` answers that prompt directly, or stores the password for `onPamMessage` if PAM isn't there yet. Results that arrive while nobody has submitted are ignored, and `failAuth` starts the next conversation right away so the retry is fast too.

Unlocking plays the reveal backwards, then sets `locked` to false, which ends the session lock.

### Locking before sleep

When the laptop suspends, the lock has to be in place before the system sleeps, or the screen will briefly show your desktop when you open the lid. systemd has a mechanism for this, delay inhibitors:

```qml
  Process {
    running: !(root.preparingForSleep && root.secured && root.phase === "locked")
    command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=yurice", "--why=Lock the screen before sleep", "sleep", "infinity"]
  }
```

[`services/SessionLock.qml:309-312`](../../config/quickshell/services/SessionLock.qml#L309-L312)

A delay inhibitor tells logind "wait for me before sleeping", for up to a few seconds. Another process watches for logind's `PrepareForSleep` signal with `busctl wait`. When it arrives, the service locks without the snapshot or the animation. Closing the lid is what usually sends it, and niri turns the laptop screen off at the same moment, so the service first holds `Displays.outputsSettling` for 400 ms. It creates the lock surfaces only after the laptop's output is gone, which avoids the `surface_enter` crash described above. If a lock you started by hand is still capturing, the capture is dropped and the same thing happens. Once the lock is confirmed, the binding above becomes false, the inhibitor process ends, and logind lets the system sleep. This is the "process as a state" pattern from chapter 7, the same as caffeine.

Suspend from the power menu goes the other way: `lockAndSuspend()` locks first and only calls `systemctl suspend` once the phase is `locked` and the lock is confirmed.

### When the shell crashes

A crash while locked leaves the compositor showing a blank screen, safely locked but with no way to type a password. Two things get you out of it.

First, the service writes `locked` to a marker file in `$XDG_RUNTIME_DIR` when it locks, and clears it when it unlocks. When the shell starts and finds the marker, it locks again immediately. So restarting the shell, for example from a TTY, brings back a working lock screen.

Second, if the shell thinks it's locked but the compositor hasn't confirmed the lock within 8 seconds, something is wrong with the lock client itself, and the service runs [`scripts/recover-session.sh`](../../config/quickshell/scripts/recover-session.sh). The script finds the running niri session, kills every quickshell instance (gently first, then with `kill -9`), and starts a fresh one, which relocks from the marker. [TROUBLESHOOTING](../TROUBLESHOOTING.md) shows how to run it by hand from a TTY.

`shell.qml` also turns off hot reload while locked (chapter 2), so saving a QML file can't restart the shell under your lock screen.

## The greeter

The login screen is quickshell too, started by greetd. greetd is a small login daemon. It runs a greeter program as a dedicated user, and the greeter talks to greetd over a socket to log someone in.

### How it starts

The greeter can't use your config, since it runs before anyone is logged in, as the `greeter` user. So the installer copies the quickshell folder to a system location and sets up a minimal niri just for the login screen:

```kdl
hotkey-overlay {
  skip-at-startup
}

layout {
  background-color "#000000"
}
...
cursor {
  xcursor-theme "BreezeX-RosePine-Linux"
  xcursor-size 24
}

include optional=true "/var/lib/yurice/greeter/cursor.kdl"

spawn-at-startup "@greeterStart@"

binds {
  Ctrl+Alt+Delete { quit skip-confirmation=true; }
}
```

[`dist/greeter/niri.kdl`](../../dist/greeter/niri.kdl)

greetd runs niri with this config, and niri runs [`dist/greeter/start.sh`](../../dist/greeter/start.sh):

```sh
if ! qs -p "@greeterQml@"; then
  kitty agreety --cmd niri-session
fi
niri msg action quit --skip-confirmation
```

It starts quickshell with [`greeter.qml`](../../config/quickshell/greeter.qml) as the entry point instead of `shell.qml`. If quickshell fails, it falls back to `agreety`, greetd's plain text login, in a kitty window, so a broken greeter never locks you out of your own machine. Either way, niri quits when the greeter is done and greetd moves on to your session.

On NixOS the module does the same setup with Nix (chapter 23), and `greeter.niriExtraConfig` lets you add to the greeter's niri config, for example monitor layout. On other distros, `/etc/yurice/greeter-local.kdl` is included for the same purpose.

### Who's logging in

[`services/GreeterSession.qml`](../../config/quickshell/services/GreeterSession.qml) reads the user list straight from `/etc/passwd`:

```qml
  readonly property var users: {
    const list = [];
    for (const line of passwd.text().split("\n")) {
      const fields = line.split(":");
      const uid = parseInt(fields[2]);
      if (fields.length < 7 || uid < 1000 || uid >= 60000 || /(nologin|false)$/.test(fields[6]))
        continue;
      list.push(fields[0]);
    }
    return list.sort();
  }
```

[`services/GreeterSession.qml:29-39`](../../config/quickshell/services/GreeterSession.qml#L29-L39)

Real users have ids from 1000 up and a real login shell. System accounts are skipped. The last user who logged in is remembered in `/var/lib/yurice/greeter/last-user` and selected first. `profiles` turns each name into the name and avatar path the row shows. `←`/`→` change `selected` right away. The lock surface keeps two wallpaper layers, and when the selected user changes, it loads that user's wallpaper into the hidden layer and crossfades to it over `Theme.animWallpaper` once it's loaded, like the desktop wallpaper in chapter 17. A user who has never logged in has no wallpaper yet, so the crossfade goes to the plain background.

Each user's look comes from the files their own session published (chapter 17): `/var/lib/yurice/users/<name>/wallpaper.jpg`, `avatar.jpg`, `colors.json`, `clock.json`, `cursor.json`, `shape.json` and `motion.json`. The greeter points `Theme.paletteFile` at that `colors.json`, so the login screen is in your colors, and switching users switches the whole palette. `clock.json` holds your `clock24h` and `clockSeconds` settings, because the greeter runs as its own user and can't read your `settings.json`. Without it, the clock is 24 hour. `shape.json` holds your `boxMode` and `transparentMode` settings, and the greeter sets `Theme.boxy` and `Theme.transparent` from them, so the login screen is square or see-through when your desktop is. `motion.json` holds your `animationPreset`, and the greeter sets `Theme.animationPreset` from it, so the login screen bounces when your desktop does.

`cursor.json` holds your cursor theme and size. The greeter turns it into a `cursor {}` block with `Utility.cursorKdl` and writes it to `/var/lib/yurice/greeter/cursor.kdl`, which the greeter user owns and the greeter's niri config includes. niri reloads included files when they change, so the pointer switches along with the user. A user without `cursor.json` gets BreezeX-RosePine-Linux at 24 pixels.

A theme you added yourself lives in your home, which the greeter can't read, so your session also publishes a copy to `/var/lib/yurice/users/<name>/icons/` (chapter 17). Before writing `cursor.kdl`, the greeter runs [`scripts/greeter-cursor.sh`](../../config/quickshell/scripts/greeter-cursor.sh), which removes the old links in `/var/lib/yurice/greeter/icons` and links each theme from the selected user's `icons` folder into it. The greeter session sets `XCURSOR_PATH` to that folder followed by the system icon folders, so niri finds the linked theme by name. Setting `XCURSOR_PATH` replaces niri's built-in search list, which is why the system folders are listed again.

### Talking to greetd

quickshell's `Greetd` type speaks greetd's protocol. Logging in is a short conversation:

1. `Greetd.createSession(userName)` starts a login for that user.
2. greetd forwards PAM's prompts as `authMessage`. The first prompt that needs an answer gets the password you typed.
3. If PAM asks for something else after that, like a one-time code, the password field's placeholder changes to PAM's message and the next thing you type answers it.
4. On success, greetd sends `readyToLaunch`.

```qml
    function onReadyToLaunch() {
      lastUser.setText(root.userName);
      root.authenticating = false;
      root.promptOpen = false;
      root.phase = "leaving";
      root.animate(0);
    }
```

[`services/GreeterSession.qml:197-203`](../../config/quickshell/services/GreeterSession.qml#L197-L203)

The greeter remembers the user, plays the reveal backwards, and when the animation finishes, calls `Greetd.launch` with the session command. That's [`scripts/start-session.sh`](../../config/quickshell/scripts/start-session.sh) running `niri-session`, or whatever `$YURICE_SESSION` says. The script clears the console first, so you don't see a flash of text between the greeter and your desktop. Your session then starts with the intro from chapter 17.

## Logging out

Logging out is the shortest path of all: `Session.leave("logout")` fades a scrim over every screen (the outro from chapter 17), and when it's fully dark, runs `niri msg action quit --skip-confirmation`. niri exits, greetd sees the session end, and starts the greeter again.

That's the end of Part IV. The shell is complete. Part V is about the rest of the desktop that yurice configures: niri itself and the terminal.
