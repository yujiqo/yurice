# Changelog

all notable changes to yurice. the format follows [keep a changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [semantic versioning](https://semver.org). what counts as breaking is in [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md#releases).

## [Unreleased]

### Added

- transparent mode in the settings, under Background. pick "Transparent" instead of "Solid" and the bar, its panels and notifications become see-through, with the windows and wallpaper behind them blurred. the wallpaper picker, crop editor, screenshot tool, lock screen and login screen follow it too. the blur needs niri 26.04 or newer. it's saved as `transparentMode` in `settings.json`.
- audio output and input in the settings, under Sound. click "Output" or "Input" to see your devices and pick the one to use. the system remembers your choice.
- random wallpaper on `mod+alt+r`. the wallpaper picker opens, walks to a random wallpaper one tile at a time and sets it, so a close one is quick and a far one takes longer. `enter` skips ahead, `esc` cancels, and moving to another wallpaper leaves the picker open. `qs ipc call wallpaper random` does the same from a script.
- notes in neovim with [bloknot.nvim](https://github.com/yujiqo/bloknot.nvim), a new note taking plugin. notes are plain markdown files in `~/Notes`, so create that folder first. `Space nn` makes a new note, `Space nl` lists them, `Space ns` searches them and `Space nt` opens today's note. if `~/Notes` is a git repo with a remote named `origin`, neovim commits, pulls and pushes your notes by itself. the plugin's README has all the keys and the sync setup.

### Changed

- the ring around the focused item is dimmer.
- the icons in the dock have the same space around them on every side, so the focus ring and the hover background no longer sit closer to the top of the icon than to the bottom.
- moving with the keyboard now scrolls smoothly everywhere, like it already did in the wallpaper library: the settings, danbooru and wallhaven search, the launcher, the clipboard and other long lists.
- pinned apps in the dock settings are now draggable instead of having arrow buttons. with the keyboard, go to the handle on the left of an app, press `enter` to take it, move it with `j`, `k` or the arrows, and press `enter` to place it. `esc` puts it back.
- "Add an app to the dock" now lists all your apps when you click it or press `enter` on it, so you can look through them without typing. the arrows pick an app and `enter` adds it.
- bloknot.nvim replaces markdown-plus.nvim and image.nvim in neovim. all markdown files now open rendered, with images shown below their line, and `Space no` switches to the markdown code and back. some editing keys changed: strikethrough is now `Space ms` (was `Space mS`) and inline code is `Space mc` (was ``Space m` ``).
- switching between "Box" and "Rounded" in the settings now animates the shell's corners instead of jumping.

### Removed

- the "Spring" animation preset, and with it the Animations section in the settings. the shell, the login screen and niri now always use the smooth motion without the bounce. if you had it on, it's off after the update, and `animationPreset` in `settings.json` does nothing.
- debian support. `install.sh` now only installs on arch, and the debian logo in `fastfetch` is gone. if you already run yurice on debian, stay on 1.5.1, or remove it with `./install.sh --uninstall`, which still works there.

### Fixed

- moving through the pinned apps in the settings with the keyboard now scrolls the panel along. before, the focus could move out of view.
- monitors keep their saved resolution, scale, rotation and position when they come back on another port. the display settings now save them by make, model and serial number instead of port names like `DP-2`. a layout you already saved is converted the first time each monitor is connected, which rewrites `custom/niri/outputs.kdl`, so copy any edits you made there by hand first.
- cropping a wallpaper to its full width now shows the crop on the desktop and lock screen. before, a rounding error could make the crop look a tiny bit wider than the image, so it was ignored and the wallpaper stayed centered.
- changing an external monitor in the display settings with the laptop lid closed no longer saves the laptop screen as off. before, unplugging the monitor and opening the lid left you with a black screen. if yours is already saved as off, delete the `off` line for it in `custom/niri/outputs.kdl` and set `off` to `false` for it in `settings.json`.
- unplugging the last screen that's on no longer leaves you with a black screen when the laptop screen is turned off in the display settings. the shell turns the laptop screen on, and turns it off again when you plug a monitor back in.
- the wallpaper picker no longer stutters when you open it right after waking the laptop, changing monitors or adding a wallpaper. it now waits a moment until its thumbnails are ready to draw, and then plays the animation.

## [1.5.1] - 2026-12-20

### Fixed

- box mode now makes niri windows and neovim's floating windows square right away. before, switching between "Box" and "Rounded" wrote the old shape for them, so they stayed round until the shell restarted.
- the vinyl record in the media panel stays round in box mode instead of spinning as a square.
- the "Spring" animation preset no longer feels faster than "Easing". its springs, in the shell and in niri, are a bit softer now, so they move at the same pace and only add the bounce.

## [1.5.0] - 2026-12-19

### Added

- box mode in the settings, under Shape. pick "Box" instead of "Rounded" and rounding is gone everywhere: the bar, panels, buttons, avatars, the login screen, niri windows and neovim's floating windows all get sharp square corners. it's saved as `boxMode` in `settings.json`.
- an animation preset in the settings, under Animations. "Easing" is the old smooth motion and stays the default. "Spring" makes the shell, the login screen and niri bounce a little when things open, move and resize. it's saved as `animationPreset` in `settings.json`.
- a keyboard layout island on the bar, between system resources and connectivity. it shows the current layout (`EN`), and the full name when you hover it. right-click it to switch to the next layout. click it or press `Mod+Shift+Y` for a list of your layouts to pick from, and whether caps lock is on. the island only shows up when you have more than one layout.

### Changed

- `Mod+E` opens a new nautilus window each time you press it. the battery panel moved to `Mod+Shift+Q`, next to the power menu on `Mod+Q`, and system resources moved to `Mod+G` (were `Mod+E` and `Mod+Shift+E`).
- power off and reboot from the power menu now fade the screens to dark first, like log out does.
- the lock screen and login screen start with the clock in the middle, without a box behind it and over a dimmed wallpaper, and your avatar and name small at the bottom. press any key or click and the clock moves up, your avatar slides into the middle and the password field opens. the key you pressed is already typed in.
- the focused window now has a thin ring in your wallpaper's colors. to turn it off, put `layout { focus-ring { off; } }` in `~/.config/yurice/custom/niri/config.kdl`.
- the keyboard layout and caps lock indicators on the lock screen and login screen now sit inside the password field, so the "wrong password" message no longer covers them.
- the nautilus file preview (sushi, opened with space) opens in the scrolling layout like any other window, instead of floating.
- with more than one user, the login screen shows everyone in a row at the bottom, with the selected user a bit bigger. `←` and `→` pick a user and the wallpaper crossfades to theirs, and any other key or a click opens the password field while the other users stay at the bottom. `h` and `l` no longer switch users, so they type into the field like any other letter.
- the shell's colors now fade to the new palette when you change the wallpaper or switch between light and dark, instead of jumping. kitty and neovim fade along with it, and so does everything inside kitty that uses the terminal's colors (fish, starship, lazygit).
- values in panels, like battery power or cpu usage, now fade in when they change instead of jumping, and their color fades too.
- in the crop editor, the frame glides when you move or zoom it with the keyboard, and the warning about a small crop slides in instead of popping up, and now says the wallpaper will look blurry instead of soft.
- the settings page is in a new order: profile picture, displays, idle, shape, animations, cursor, bar, resources, clock, weather, dock and folders. the location search moved into the Weather section.

### Fixed

- cropping the same wallpaper a second time no longer jumps back to the first crop after the desktop finishes zooming.
- with more than one monitor, the password field on the lock screen and login screen now opens on every screen, not only the one that got your key. before, if keyboard focus was on a monitor that was off, you saw the clock move up but no field. the "wrong password" message shows on every screen too.
- `wallpaperSync` on macos works again when macos hands back its own cached copy of the wallpaper, which matugen isn't allowed to read. it now uses the file with the same name in `~/Pictures/Wallpapers`, so wallpapers set from there change the colors again.
- on NixOS, unlocking the lock screen now unlocks gnome-keyring even if the keyring daemon stopped during the session. before, apps that needed a saved password showed a "login keyring did not get unlocked" dialog after you unlocked.
- the clock now shows the right time as soon as you wake the laptop. before, it could show the time you closed the lid for up to a minute.
- opening the app launcher right after launching an app no longer shows your last search with a field you can't type into. the same goes for the clipboard and other panels you reopen while they're still closing.

## [1.4.0] - 2026-12-10

### Added

- `programs.yurice.wallpaperSync.enable` for the home-manager module on macos. a launchd agent regenerates the matugen palette whenever you change the wallpaper, so kitty and the rest of the terminal follow it like they do on linux. run `yurice-sync --force` to regenerate by hand.
- the new default cursor is rosé pine, with its light dawn variant installed too. pick any installed cursor theme and size under "cursor" in the user settings, and the login screen uses your cursor too. "add a cursor theme" installs a downloaded theme from an archive or folder, and themes you added can be renamed or removed again. each theme in the list shows its own pointer.
- a crop editor for wallpapers that don't match your screen's shape. press `mod+ctrl+w` for the current wallpaper, or the crop button on a wallpaper in the library. it shows a frame for every screen shape you have, and the desktop, lock screen, login screen, wallpaper picker, thumbnails and colors all use the part you picked. the desktop zooms and pans to the new crop when you save it. move the frame with the arrows or `hjkl`, and hold `shift` for small steps. the image file itself isn't changed.
- `mod+shift+[` and `mod+shift+]` skip to the previous and next track.
- a system resources island that shows cpu and gpu usage, and ram, swap, disk and fan speed if you want them. pick what it shows under "resources" in the user settings, or hide the island under "bar". values turn red when they get high. click it or press `mod+shift+e` for graphs of the last 2 minutes, a bar per cpu thread, every gpu, disk usage and fan speeds.

### Changed

- the tray island moved to the left side of the bar, after weather. the right side now only has system islands.
- the user island always shows your name, and shows how long the machine has been up when you hover it.
- `fastfetch` now shows the arch, debian and nixos logos as 3D ASCII art that tumbles around two axes, instead of a flat picture. it runs in the background, so the prompt is ready right away, and the screen clears as soon as you start typing the next command, resize the window or change the font size.
- the launcher opens with `alt+space` again, so `mod+space` is free for switching keyboard layouts with `grp:win_space_toggle`. if firefox opens its menu bar when you press alt+space, set `ui.key.menuAccessKeyFocuses` to `false` in `about:config`.
- with the home-manager module and a live checkout as `configDir`, `~/.config/yurice/custom` now links to the checkout's gitignored `config/custom/`. this also happens with only `terminal.enable`, so your fish and kitty overrides load on macos too. in store mode it's still an empty folder you fill yourself.
- in the wallpaper library, clicking a wallpaper sets it. its actions (crop, upscale, mark safe, delete) show as icons on its right edge when you hover or focus it, with labels on hover. the tick for the current wallpaper moved to the top-left corner, and `hjkl` move through the grid like the arrows.

### Fixed

- `mod+w` opens the wallpaper picker again after a monitor is unplugged or every screen turns off, like on lid close or resume. before, the picker stayed gone until the shell restarted.
- the dock no longer wraps its last icon onto a second row when you have a lot of apps. once the dock reaches its widest, the icons shrink so they all fit on one row.
- in panels, `j` and `k` move to the row above or below instead of jumping to a small button inside it. in the wi-fi panel, `j` from the switch now lands on the first network, not on its delete button.
- the connectivity island now grows and shrinks smoothly when a network loses or gets back its internet, instead of jumping to the new width.
- the bar takes mouse clicks again right after you leave a fullscreen window. before, it could stay keyboard-only until an island on it changed width, like when the clock ticked over.
- previewing a docx or pptx in nautilus is about twice as fast when libreoffice is installed (0.4 s instead of 2 s for a short docx). yurice keeps one libreoffice running in the background for previews, which uses about 500 MB of ram. `install.sh` sets it up when it finds libreoffice, and with the home-manager module you set `programs.yurice.desktop.libreofficePackage = pkgs.libreoffice;`.
- deleting a wallpaper from the library no longer makes the shell stutter. before, the closed wallpaper picker rebuilt every tile, and every thumbnail was looked up again once for each wallpaper.

## [1.3.0] - 2026-12-04

### Added

- the lock screen and the login screen show the time, the date and your battery. while you type your password, they show your keyboard layout if you have more than one, and warn you when caps lock is on. the lock screen also shows the weather and what's playing, with buttons to pause or skip.
- the wifi panel joins enterprise networks like eduroam (username and password, PEAP or TTLS, with an optional certificate and domain), WEP networks and hidden networks ("join other network…"). passwords are checked before they're sent, and a failed join tells you why.
- hotel and café wifi that needs a sign-in page is detected. the bar says "sign in", you get a notification, and the wifi panel has a button that opens the page. this uses networkmanager's connectivity check, which the installer and the nixos module now turn on unless your distro already did. see troubleshooting to turn it off.
- the bar says "no internet" when you're connected but nothing gets through.
- the info button on the connected wifi network shows its ip address, gateway, dns, band, speed and security, with a switch for connecting automatically.
- bluetooth pairing works with phones, keyboards and older devices. the panel shows the code to compare or type, or asks for a pin, instead of only pairing headphones and mice.
- a tray island for apps that keep running in the background, like steam, telegram or discord. it shows how many there are and spreads out into their icons when you hover it. click an icon to open the app, middle-click for its secondary action, right-click for its menu, which opens in the bar like the other panels and works with the keyboard. `Mod+Shift+T` opens it. the island only shows up while some app is in the tray.
- a dock under the workspaces. hover the workspace dots and your pinned apps drop down below them, followed by any other app that has a window open. click to focus an app (click again to go through its windows) or start it, middle-click for a new window. `Mod+Shift+D` opens it for the keyboard: hjkl or arrows to move, enter to focus an app (enter again to go through its windows), esc to close, `n` for a new window, `p` to pin or unpin. add, reorder and remove pinned apps under "dock" in the user settings. apps that open or close grow into and shrink out of the dock the same way, and pinning or unpinning in the settings folds the row in or out the same way.
- "visible as …" in the bluetooth panel lets a phone find and pair with your computer while the panel is open.
- the bluetooth panel explains when airplane mode or a hardware switch blocks the radio, and can unblock it. devices that fail to connect say so.

### Changed

- panel keybinds follow one pattern: a letter that names the panel, and shift for its sibling or its quick action. brightness is `Mod+B` (was `Mod+Shift+A`), battery `Mod+E` (was `Mod+B`), wallpapers `Mod+Shift+W` (was `Mod+G`), danbooru `Mod+Alt+W` (was `Mod+Shift+G`), the theme panel `Mod+S` and light/dark `Mod+Shift+S` (were `Mod+Z` and `Mod+Shift+Z`), the mode panel `Mod+Z` and switching modes `Mod+Shift+Z` (were `Mod+S` and `Mod+Shift+S`), the user panel `Mod+,` (was `Mod+.`), the calendar `Mod+.` (was `Mod+,`) and weather `Mod+Shift+.` (was `Mod+E`). new: `Mod+Shift+A` mutes the output and `Mod+Shift+P` plays or pauses media.
- alt+tab no longer opens niri's window switcher. it didn't match the rest of the desktop. bind it yourself in `custom/niri/config.kdl` if you want something on it.
- moving sideways looks the same everywhere. switching between wifi and bluetooth, between display tabs, into display settings or the avatar picker and back, between avatar folders and between calendar months all slide like the tabs in the wallpaper panel, instead of fading or jumping.

### Fixed

- hovering the delete or info button in a menu row no longer drops the row highlight, and the buttons on a highlighted row get a matching hover color.
- `Mod+Space` while clipboard history is open switches back to the launcher instead of closing it, the same way `Mod+Y` switches from the launcher to clipboard history.
- things that slide open and closed in panels, on the lock screen and in menu rows no longer jump a few pixels at the very end. closing a panel no longer snaps at the end either, and the lock screen keeps the dots in the password field while it slides away instead of flashing the placeholder.
- opening the details of your wi-fi network no longer flashes "Loading…" for a moment before the details show up.

## [1.2.0] - 2026-12-04

### Added

- hold mod and scroll to switch workspaces, or mod+shift and scroll to move between windows.

### Changed

- the launcher opens with `mod+space` instead of `alt+space`. if you switch keyboard layouts with `grp:win_space_toggle`, pick another key, like `grp:rctrl_toggle` for right ctrl.

### Fixed

- unlocking no longer freezes the lock screen for a few seconds before the spinner shows up. this happened mostly right after waking the laptop. the password check now starts as soon as the screen locks, so pressing enter only sends the password.

## [1.1.0] - 2026-12-03

### Added

- typing `rsync` and a space in fish expands it to `rsync -ahzP --info=progress2`, so you only add the source and target. it resumes partial transfers and shows one progress bar. `rsyncg` does the same but skips `.git` and anything in a `.gitignore`. rsync is now installed with the terminal packages.
- the danbooru search suggests tags while you type, with post counts and aliases. use up/down to pick one and tab or enter to complete it, or click it.
- hold alt with the volume or brightness keys to change them by 5%, or alt+shift for 1%. the brightness keys no longer go below 1%, so the screen can't turn off by accident.
- the bar no longer stays out of reach over fullscreen windows. it comes back while a panel is open (so panel keybinds work), for 2 seconds after you change the volume or brightness, and while your pointer is on it.

### Changed

- the user panel has a new location group. the city you pick there sets the weather and the system time zone, so the clock is right even when your ip points to another country. set `syncTimeZone` to `false` in `settings.json` to keep managing it yourself. on nixos, `automatic-timezoned` is now off by default because it would fight over the time zone.
- the battery island draws its own battery in the style of the material icons, with the percentage on the left and a clear bolt while plugged in. it turns green while charging and red at 20% or below. pick a new wallpaper (or re-apply the current one) once so matugen writes the new green and red.

### Fixed

- the shell no longer crashes when you take a screenshot, lock the screen or close the lid. it now draws on one thread, skips the lock snapshot before sleep, and waits for monitors to settle (at most 2 seconds) before opening the lock screen or a screenshot. the wallpaper picker stays mapped and preloads itself a few seconds after login, so it opens without a stall.
- you can change your profile picture with the keyboard. arrow keys or tab now stop on the two avatars in the user panel, and on folders in the image browser, and enter opens them.
- the password field on the lock screen and greeter closes smoothly. the error and spinner below it no longer jump up at the end of the animation.
- the shell no longer crashes right after a hot reload. quickshell's built-in reload popup is turned off, and reload errors are in `qs log`.

## [1.0.0] - 2026-11-24

the first release. everything below is new.

### Added

- a niri desktop with a quickshell bar made of islands that grow into panels: workspaces, wifi and bluetooth, volume and brightness, battery with power profiles and caffeine, clock and calendar, media, weather, wallpapers, danbooru, light/dark theme, and your user profile.
- launcher with a built-in calculator (`alt+space`), clipboard history with images (`mod+y`), power menu (`mod+q`), screenshot tool (`print`) and a keybind cheatsheet that reads the niri config (`mod+shift+/`).
- two renamable modes that switch avatar, wallpaper and bar islands, and hide unsafe search filters.
- full keyboard navigation in every panel.
- material you colors from the wallpaper for the shell, niri, kitty, neovim, tmux and fastfetch, with light and dark on a schedule.
- wallpaper picker, wallhaven search and ai upscaling.
- lock screen with screen-off, lock and suspend timers, and a matching greeter on greetd.
- display settings with drag-to-arrange monitors and a confirm countdown.
- terminal setup: kitty, fish, starship, tmux, neovim, lazygit, less and fastfetch.
- `~/.config/yurice/custom/` overrides for niri, kitty, fish, tmux, neovim and the shell settings.
- installer for arch and debian 13 with uninstall, and nixos and home-manager modules.
- docs: a book on how every part is built, plus customizing, keybinds, troubleshooting, philosophy and contributing guides.

[Unreleased]: https://github.com/yujiqo/yurice/compare/v1.5.1...dev
[1.5.1]: https://github.com/yujiqo/yurice/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/yujiqo/yurice/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/yujiqo/yurice/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/yujiqo/yurice/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/yujiqo/yurice/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/yujiqo/yurice/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/yujiqo/yurice/releases/tag/v1.0.0
