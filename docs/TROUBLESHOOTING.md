# Troubleshooting

When something looks wrong, start with the shell's log. Most problems leave a line there.

## Reading the logs

```sh
qs log              # the running shell's log
qs log -f           # keep following it
qs list             # is the shell running at all?
```

If you started it from niri (the default), niri's own output goes to the journal:

```sh
journalctl --user -b | grep -i niri
```

## The shell is gone or frozen

Restart it from a terminal (`Mod+T`):

```sh
qs kill; qs -d
```

`-d` runs it in the background, so you can close the terminal afterwards. If even that doesn't help, I prepared a harder reset that kills every instance and starts a fresh one:

```sh
sh ~/.config/quickshell/scripts/recover-session.sh
```

The lock screen runs this script by itself if it ever fails to lock properly, so you can't get stuck in front of a broken lock.

## Resetting state

Everything the shell _remembers_ is in `~/.local/state/yurice/`: the current wallpaper, theme, mode, launcher history and search filters. Your settings are in `custom/`, so deleting state never loses them:

```sh
rm -rf ~/.local/state/yurice/*.json
qs kill; qs -d
```

Don't delete `~/.local/state/yurice/installed` or `backup/` if you used `install.sh`, because `--uninstall` needs them.

Generated colors and thumbnails are in `~/.cache/yurice/` and can always be deleted.

## Colors didn't change with the wallpaper

The palette comes from matugen. Run it by hand to see the error:

```sh
qs ipc call wallpaper regenerate
qs log | grep -i matugen
```

If `~/.cache/yurice/colors.json` doesn't exist, the shell falls back to built-in colors. The usual cause is matugen missing from `PATH`.

## Wallpaper upscaling doesn't work

Upscaling uses `realesrgan-ncnn-vulkan`, which needs a working Vulkan driver:

```sh
command -v realesrgan-ncnn-vulkan   # is it installed?
vulkaninfo --summary                # does Vulkan see your GPU?
```

- If you installed with `--upscaler=none`, re-run `./install.sh desktop --upscaler=build` (Arch) or `--upscaler=release` (Debian, x86_64 only).
- Without a GPU driver, install your distro's Vulkan package (`vulkan-intel`, `vulkan-radeon`, `mesa-vulkan-drivers`, `nvidia-utils`…).
- If the result comes out black or broken, the script notices, and the original wallpaper is kept.

## Danbooru says something's wrong

The danbooru panel shows the reason:

| Message                                     | What to do                                                                                                    |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| _Wrong username or API key_                 | Check `~/.config/yurice/danbooru.key`: username on line 1, key on line 2, nothing else.                       |
| A permission error                          | The key needs `counts:posts`, `posts:index` and `users:profile` (see [CUSTOMIZING](CUSTOMIZING.md#api-keys)). |
| _Too many requests_                         | Wait a minute.                                                                                                |
| _No connection_ / _Danbooru is unavailable_ | The shell checks again every 30 seconds and comes back by itself.                                             |

If the island is missing completely, you're probably in the second mode, which hides it by default.

## Something is missing from the bar

An island can be hidden for three reasons:

- **You hid it** in the user panel's settings. It's in `hiddenIslands` in `settings.json`.
- **The current mode hides it.** Check the mode panel (`Mod+Z`).
- **There's nothing to show.** The media island only appears while something is playing, the tray island only while an app is in the tray, and the battery island only on machines with a battery. If a tray app is running but the tray stays empty, another program (a second bar like waybar, or a standalone tray) is probably the StatusNotifier watcher. Only one can be, so stop it and restart the app.

## The greeter doesn't start

Switch to a text console with `Ctrl+Alt+F2`, log in, and look at greetd:

```sh
journalctl -b -u greetd
```

To get your old login manager back:

- **Arch / Debian:** `./install.sh --uninstall` restores `/etc/greetd/config.toml` and re-enables the display manager that was there before. To remove only the greeter, disable greetd and enable your old one by hand (`sudo systemctl disable greetd && sudo systemctl enable gdm`, for example).
- **NixOS:** set `programs.yurice.greeter.enable = false;` and rebuild, or boot the previous generation.

If the greeter starts but at the wrong scale, see [CUSTOMIZING → The greeter](CUSTOMIZING.md#the-greeter).

## "The login keyring did not get unlocked"

This dialog comes from gnome-keyring, which keeps saved passwords for apps like browsers and NetworkManager. It asks for your own password, not root's. Logging in and unlocking the lock screen should unlock the keyring for you, so the dialog means that didn't happen. Check the journal:

```sh
journalctl -b | grep gkr-pam
```

- `stashed password to try later in open session`: the keyring daemon had stopped, and the lock screen couldn't start it again. The NixOS module handles this. On Arch and Debian, find the `auth optional pam_gnome_keyring.so` line in `/etc/pam.d/login` or a file it includes, and add `auto_start` to the end of it.
- `the password for the login keyring was invalid` with no successful unlock after it: the keyring's password isn't your login password anymore, usually after you changed it with `passwd`. Open Passwords and Keys (`seahorse`), unlock the Login keyring with the old password, and change its password to your current one.
- No `gkr-pam` lines at all: PAM doesn't load gnome-keyring. On NixOS, set `services.gnome.gnome-keyring.enable = true;`. On Arch and Debian, see your distribution's gnome-keyring page.

## Nautilus can't open the trash or a drive

Nautilus needs gvfs for the trash, phones and network shares, udisks2 to see and mount drives, and a polkit agent to ask for your password when a partition needs it. Without the agent, those mounts fail with "Not authorized" and no prompt ever appears.

Check that the agent is running:

```sh
systemctl --user status yurice-polkit-agent            # Arch / Debian
systemctl --user status polkit-gnome-authentication-agent-1   # NixOS
```

- **Arch / Debian:** if `install.sh` warned that no polkit agent was found, install `polkit-gnome` (Arch) or `mate-polkit` (Debian) and run `./install.sh` again.
- **NixOS:** gvfs and udisks2 come from `programs.yurice.enable` and the agent from `programs.yurice.desktop.enable`, so make sure you didn't turn them off in your host config.

## Office file previews are slow

Pressing space on a docx or pptx in Nautilus should take under 2 seconds. If it takes longer, the preview is starting a new LibreOffice instead of using the one `yurice-office.service` keeps running. Check the service:

```sh
systemctl --user status yurice-office
```

- **Arch / Debian:** `install.sh` only sets this up when LibreOffice is installed and its Python bridge works. On Debian, install `python3-uno` and run `./install.sh` again.
- **NixOS:** set `programs.yurice.desktop.libreofficePackage = pkgs.libreoffice;` in your home config.

A previewer that is already running keeps its old `PATH`, so after the first setup, run `pkill -f org.gnome.NautilusPreviewer` or log out and back in.

## Wi-Fi sign-in page never shows up

Hotel, café and airport networks that need a sign-in page are found by NetworkManager's connectivity check. When it sees one, the Wi-Fi segment reads "Sign in" and the Wi-Fi panel has a row that opens the page. If that never happens, check whether the check is on:

```sh
nmcli networking connectivity check   # prints portal, limited, full, none or unknown
NetworkManager --print-config | grep -A2 '\[connectivity\]'
```

An empty `uri` means the check is off. `install.sh` adds `/etc/NetworkManager/conf.d/90-yurice-connectivity.conf` when your distribution hasn't set one, and the NixOS module sets `networking.networkmanager.settings.connectivity.uri`. Without the check you can still sign in by opening any `http://` page (not `https://`) in your browser.

The check fetches a small file from `nmcheck.gnome.org` every 5 minutes. To turn it off, set `enabled=false` under `[connectivity]` in a file in `/etc/NetworkManager/conf.d/`, or on NixOS:

```nix
networking.networkmanager.settings.connectivity.enabled = false;
```

## Can't join an enterprise or eduroam network

Enterprise networks ask for a username and password. Most use PEAP with MSCHAPv2, which is the default. If yours uses TTLS, pick TTLS and the method your IT page lists (usually PAP). For eduroam, the username is your full address, like `name@university.edu`, and the IT page usually names a server domain and sometimes a CA certificate. Put them under Advanced. Without either, you have to turn on "Skip certificate check". Then a fake access point with the same name could collect your password, so prefer the domain.

If joining fails, the row shows a short reason. The full error is in the journal:

```sh
journalctl -b -u NetworkManager | tail -n 50
```

Joining adds a NetworkManager connection, which needs the `org.freedesktop.NetworkManager.settings.modify.system` permission. `nmcli general permissions` shows whether you have it. Active local sessions get it by default.

## A Bluetooth device won't pair

Open the Bluetooth panel, put the device in pairing mode and click it. Depending on the device, the panel asks you to compare a code, type a code on a keyboard, or enter a PIN. Older devices often use `0000` or `1234`. If the device asks for nothing and pairing still fails, remove it from the list with the trash button, turn it off and on, and try again.

If the panel says Bluetooth is blocked, airplane mode or a hardware switch turned the radio off. The panel can undo the first one. You can also do it yourself:

```sh
rfkill list                  # shows soft and hard blocks
rfkill unblock bluetooth
```

A hard block only goes away with the laptop's switch or key.

## Wrong shell in kitty

kitty reads the path to fish from `~/.config/kitty/kitty.local.conf`. Make sure it points at the real binary (`command -v fish`). See [CUSTOMIZING → The kitty quirk](CUSTOMIZING.md#the-kitty-quirk-kittylocalconf).

## Uninstalling

```sh
./install.sh --uninstall
```

This replays `~/.local/state/yurice/installed` backwards:

- removes every link, file and unit the installer created
- restores everything it backed up
- puts your greetd config and previous display manager back

Packages stay installed, because the script can't know which ones you already had. Your `~/.config/yurice/` (custom files and keys) is left alone too.

On NixOS, remove the `programs.yurice` options and the flake input, then rebuild.

## Still stuck?

Open an issue with:

- your distro
- how you installed: flake or `install.sh`, and with which components
- the relevant part of `qs log`
