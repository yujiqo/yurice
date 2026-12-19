<div align="center">

<img src="https://raw.githubusercontent.com/niri-wm/niri/main/docs/wiki/logo/niri-icon.svg" width="120" alt="niri logo">
<img src="docs/assets/plus.svg" height="120" alt="+">
<img src="https://raw.githubusercontent.com/quickshell-mirror/quickshell/master/assets/quickshell.svg" width="120" alt="quickshell logo">

# yurice

_minimal yet pretty. keyboard first. weeb approved._

[![niri](https://img.shields.io/badge/niri-scrolling--tiling-7E9CD8?style=for-the-badge)](https://github.com/YaLTeR/niri)
[![quickshell](https://img.shields.io/badge/quickshell-qml-41CD52?style=for-the-badge&logo=qt&logoColor=white)](https://quickshell.org)
[![matugen](https://img.shields.io/badge/matugen-material%20you-D0BCFF?style=for-the-badge)](https://github.com/InioX/matugen)

![platforms](https://img.shields.io/badge/platforms-NixOS%20·%20Arch%20·%20Debian%2013-1e1e2e?style=flat-square)
[![license](https://img.shields.io/badge/license-MIT-1e1e2e?style=flat-square)](LICENSE)

![yurice](screenshots/larp_setup_with_normie_aura.png)

</div>

minimal yet pretty configuration, which brings a keyboard oriented workflow and some handy features from different
systems (windows, macos, other linux rices) and shapes it into something i, and maybe other people, enjoy using.

the rice is designed for weebs first, just because there're a lot of weebs that seek freedom in linux, and with
all this open and customizable stuff it's the only option, i guess. **but don't worry!** you can still find something
useful here even if you're not one of us!

---

## Features

### the bar

everything you need to not touch the terminal lives in the bar, which is a row of islands. each island grows
into a panel when you click it (or hit its keybind).

the system part:

- workspaces
- network (wifi, eduroam and other enterprise networks, hidden networks, hotel sign-in pages) and bluetooth (pairing with codes and pins)
- volume and brightness
- battery, power profiles and caffeine
- cpu, gpu, ram, swap, disk and fan usage
- keyboard layout (shows up only when you have more than one)
- date, time and calendar
- media controls (shows up only when something is playing)
- tray for apps that keep running in the background, like steam or telegram, with their menus
- a dock under the workspaces: hover them (or `Mod+Shift+D`) for your pinned and running apps. pin apps in the user settings

and the external things:

- weather (no account or api key needed)
- wallpapers: your library, wallhaven search, ai upscaling, and a crop editor (`Mod+Ctrl+W`) for wallpapers that don't match your screen's shape
- danbooru art search with tag suggestions
- light/dark theme, manual or on a schedule.
- your user profile: system info and settings, including your cursor theme and size (rosé pine by default, the login screen uses it too)

any island can be hidden if you don't need it.

### keybind-only stuff

| keys           | what                                                      |
| -------------- | --------------------------------------------------------- |
| `mod+shift+/`  | keybinds cheatsheet, always in sync with the niri config  |
| `alt+space`    | app launcher. macos-like, so it has a built-in calculator |
| `mod+y`        | clipboard history (text and images)                       |
| `mod+q`        | power menu: power off, reboot, log out, suspend           |
| `print screen` | screenshot tool                                           |

more about keybinds in [docs/KEYBINDS.md](docs/KEYBINDS.md).

### the switch that makes your system safe for work

the most important feature. the rice has two modes, and the mode decides:

- which avatar to show
- which wallpaper to show
- which bar islands to show

by default they're called "weeb" and "normie", but you decide the naming. some ideas:

- "personal" and "work"
- "regular" and "focus"
- "casual" and "pro"

i think you get the idea. `mod+shift+s` or right click on the eye icon in the bar let's you switch between modes.

### keyboard all the way down

every panel can be used with the keyboard only. open it with its keybind (see the cheatsheet), then:

- `tab` / `shift+tab` to cycle
- `h` `j` `k` `l` or the arrows to move
- `enter` / `space` to press
- `esc` to close

### more screenshots

<table>
  <tr>
    <td width="50%"><img src="screenshots/wallpaper_manager.png" alt="wallpaper manager"></td>
    <td width="50%"><img src="screenshots/clipboard_history_showcase.png" alt="clipboard history"></td>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/shortcut_cheatsheet.png" alt="keybinds cheatsheet"></td>
    <td width="50%"><img src="screenshots/larp_setup_with_weeb_aura.png" alt="weeb larp screenshot"></td>
  </tr>
</table>

---

## Usage

### install

<details>
<summary><b>nixos</b></summary>

add yurice as a flake input:

```nix
# flake.nix
inputs.yurice.url = "github:yujiqo/yurice";
```

import the modules and turn on what you want:

```nix
# configuration.nix
imports = [inputs.yurice.nixosModules.default];

programs.yurice = {
  enable = true;                     # niri, portals, fonts, pipewire, bluetooth, networkmanager, gvfs, udisks2, ...
  greeter.enable = true;             # quickshell login screen on greetd (optional)
  greeter.niriExtraConfig = ''       # output scaling for the greeter (optional)
    output "eDP-1" { scale 1; }
  '';
};

# home.nix
imports = [inputs.yurice.homeModules.default];

programs.yurice = {
  desktop.enable = true;             # niri + quickshell + matugen
  terminal.enable = true;            # kitty, fish, starship, tmux, neovim, lazygit, fastfetch
};
```

the system services are `mkDefault`, so your host can override them.

quickshell comes from your `pkgs`. stable nixos channels can lag behind, so if yours ships an older quickshell, take it from nixos-unstable (here exposed as `pkgs.unstable` through an overlay):

```nix
programs.yurice.desktop.quickshellPackage = pkgs.unstable.quickshell;  # home.nix
programs.yurice.greeter.quickshellPackage = pkgs.unstable.quickshell;  # configuration.nix
```

if you have libreoffice, give it to yurice too. it keeps one running in the background, so previewing a docx or pptx in nautilus takes under 2 s instead of up to 4 s. it costs about 500 MB of ram. on arch and debian `install.sh` does this by itself when libreoffice is installed.

```nix
programs.yurice.desktop.libreofficePackage = pkgs.libreoffice;  # home.nix
```

if you want to edit the rice live without rebuilding, clone it somewhere and point `configDir` at the checkout:

```nix
programs.yurice.configDir = "${config.home.homeDirectory}/yurice/config";
```

with a live checkout, `~/.config/yurice/custom` links to the checkout's gitignored `config/custom/`, so your overrides live right next to the rice.

on a mac there's no desktop, but the terminal can still follow your wallpaper colors:

```nix
programs.yurice.wallpaperSync.enable = true;  # home.nix, macos only. regenerates the palette when the wallpaper changes
```

</details>

<details>
<summary><b>arch / debian 13+</b></summary>

the configs are symlinked into the repo, so clone it somewhere it can stay:

```sh
git clone https://github.com/yujiqo/yurice.git ~/yurice
cd ~/yurice
./install.sh                       # asks which parts you want
./install.sh desktop terminal -y   # or pick them upfront
```

| component  | what you get                                                       |
| ---------- | ------------------------------------------------------------------ |
| `desktop`  | niri, quickshell, matugen theming, clipboard history, wallpapers   |
| `terminal` | kitty, fish, starship, tmux, neovim, lazygit, fastfetch, less      |
| `greeter`  | the quickshell login screen on greetd (needs `desktop`, uses sudo) |

useful flags: `--dry-run`, `--no-packages`, `--upscaler=build|aur|release|none`, `-y`. see `./install.sh -h`.

on debian, niri and xwayland-satellite are built from pinned upstream tags into `/usr/local`, and matugen comes from its upstream release (on non-x86_64 it's built too and needs rustc 1.88, newer than debian 13 has). kitty and neovim come from their upstream releases too while debian's are too old (kitty needs 0.46 for background blur).
anything the script would overwrite is backed up first.

<details>
<summary>space and memory for the debian builds</summary>

the rust builds run in `~/.cache/yurice-build` (not `/tmp`, which debian 13 keeps in ram at half its size) and are deleted after each one finishes. plan for:

- **disk:** ~5 GB free on top of the packages.
- **ram:** 4 GB at least, 8 GB is comfortable. cargo runs one job per core and linking niri is heavy, so on a small vm with many cores cap it: `CARGO_BUILD_JOBS=2 ./install.sh`.

</details>

</details>

### update

`main` only moves when there's a new [release](https://github.com/yujiqo/yurice/releases), so pulling it is always safe:

```sh
cd ~/yurice && git pull   # configs are symlinks, so this is most of it
./install.sh              # re-run if new dependencies showed up. it skips what's already done
```

on nixos: `nix flake update yurice`, then rebuild. to stay on one release, pin the input to its tag: `github:yujiqo/yurice/v1.4.0`.

want the newest stuff before it's released? switch to the `dev` branch (`git switch dev`, or `github:yujiqo/yurice/dev`). it's where work lands first, so expect the occasional rough edge.

### uninstall

```sh
./install.sh --uninstall
```

removes every link, file and unit the script created, and restores the backups. packages stay installed.

### customize

you don't need to fork the repo if you want to change something. every config loads an optional file from `~/.config/yurice/custom/`
last, using the same paths as `config/`:

```text
~/.config/yurice/custom/
├── niri/config.kdl          # anything niri
├── niri/outputs.kdl         # monitors. the display settings in the shell write this one
├── kitty/kitty.conf
├── fish/config.fish
├── tmux/tmux.conf
├── nvim/init.lua
├── quickshell/settings.json # what the user island's settings change
└── avatars/                 # weeb.jpg, normie.jpg
```

`git pull` never touches it. everything about it is in [docs/CUSTOMIZING.md](docs/CUSTOMIZING.md).

### api keys

> [!IMPORTANT]
> keys are plain text files in `~/.config/yurice/`. the shell writes them owner-only (`umask 077`) when you
> enter them in a panel, but if you create them by hand, `chmod 600` them.

| service   | file                             | format                            | needed?                                                  |
| --------- | -------------------------------- | --------------------------------- | -------------------------------------------------------- |
| danbooru  | `~/.config/yurice/danbooru.key`  | line 1: username, line 2: api key | no, it makes sense only if you have premium subscription |
| wallhaven | `~/.config/yurice/wallhaven.key` | line 1: api key                   | no, without it the search is sfw only                    |
| weather   | none                             |                                   | no, it's open-meteo                                      |

danbooru allows you to change permissions for each key. to prevent problems in case your key was leaked you should allow only these:

- `counts:posts`
- `posts:index`
- `users:profile`

---

## Conventions

- configs stay in their own formats (kdl, qml, fish, lua). nix and `install.sh` only install packages and make symlinks.
- every color, size and duration in the shell comes from `Theme.qml`. no hardcoded values.
- if two places need the same thing, it becomes one component in `components/`.
- everything must work with the keyboard only.
- dependencies change in `deps/arch`, `deps/debian` and `nix/packages.nix` together.
- yes i used claude code to build it, but you most likely don't realize how intentional and careful that was.

see more details in [docs/PHILOSOPHY.md](docs/PHILOSOPHY.md).

## Docs

- [docs/book/](docs/book/README.md): how the whole thing is built, from a single qml rectangle up to the full desktop
- [docs/PHILOSOPHY.md](docs/PHILOSOPHY.md): why it's built this way
- [docs/CUSTOMIZING.md](docs/CUSTOMIZING.md): every override hook, setting and file path
- [docs/KEYBINDS.md](docs/KEYBINDS.md): where the keybinds live and how to change them
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md): what to do when something breaks
- [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md): read the book and philosophy first, then come here

## Credits

- [niri](https://github.com/YaLTeR/niri) and [quickshell](https://quickshell.org) - the two things this whole rice stands on.
- [matugen](https://github.com/InioX/matugen) - for turning every wallpaper into a theme.
- [rosé pine cursors](https://github.com/rose-pine/cursors) - the default cursor.
- [end-4's dots](https://github.com/end-4/dots-hyprland) and [iNiR](https://github.com/snowarch/inir) - for ideas and inspiration (iNiR is literally the i used the most on my thinkpad).
- [AngelOS-Dotfiles](https://github.com/MixaDoDs/AngelOS-Dotfiles) - for showing me what claude code is capable of.
- distro logos in fastfetch: the [debian open use logo](https://www.debian.org/logos/) (© Software in the Public Interest, LGPLv3+ or CC-BY-SA 3.0+), the [arch linux logo](https://archlinux.org/art/) (a trademark of arch linux, icon cut from the official svg), and the [nixos logo](https://github.com/NixOS/nixos-artwork/tree/master/logo) (by Tim Cuthbertson, CC-BY 4.0).

---

<div align="center">
<sub>
  <a href="https://github.com/yujiqo/nixos">nixos</a> ·
  <a href="https://github.com/yujiqo/dotfiles">dotfiles</a> ·
  <a href="LICENSE">MIT</a>
</sub>
</div>
