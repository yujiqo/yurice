# 22. The terminal

The terminal half of yurice is a set of plain config files: kitty, fish, starship, tmux, neovim, lazygit, less and fastfetch. None of them depends on the shell. You can install them alone with `./install.sh terminal`, or link them by hand on a system the installer doesn't support, like macOS. What ties them to the desktop is two shared habits, which this chapter follows through each program:

- each one reads a color file that matugen generates from your wallpaper, and reloads it when it changes;
- each one ends by loading an optional file from `~/.config/yurice/custom/`, so you can override anything without editing the repo.

## How they're installed

The installer links the repo's files into `~/.config` (chapter 23). Most programs get their whole folder linked: `fish`, `tmux`, `nvim`, `lazygit`, `fastfetch`. Two are linked file by file instead. Starship only needs `starship.toml`. kitty gets `kitty.conf` and `current-theme.conf` linked, but its folder stays a real directory, because one file in it has to be different on every machine.

That file is `kitty.local.conf`. It holds a single line, the path to fish:

```conf
shell /usr/bin/fish
```

fish lives in `/usr/bin` on Arch and Debian and in the Nix store on NixOS, so the path can't be written into the shared `kitty.conf`. The installer writes the right one for your system, and the Nix home module does the same. It's also in `.gitignore`, along with fish's `fish_variables`, the other file that's always machine-specific.

## kitty

[`config/kitty/kitty.conf`](../../config/kitty/kitty.conf) sets the font (Agave Nerd Font at 15, ligatures off), a block cursor with a short trail, 30 pixels of padding, 80% background opacity with blur, and no title bar. The end of the file is the part that matters for yurice:

```conf
include current-theme.conf

include ${HOME}/.cache/yurice/kitty-colors.conf

cursor none

include kitty.local.conf

include ${HOME}/.config/yurice/custom/kitty/kitty.conf
```

[`config/kitty/kitty.conf:41-51`](../../config/kitty/kitty.conf#L41-L51)

The includes go from general to specific, and later lines win. `current-theme.conf` is Rosé Pine, a fixed theme used until matugen has run once. `kitty-colors.conf` holds the colors from matugen and overrides it. Then the local shell, then your custom file. kitty ignores includes that don't exist, so all of them are optional.

kitty has no color transition of its own, so [`config/kitty/fade-colors.sh`](../../config/kitty/fade-colors.sh) makes one. matugen writes the new colors to `kitty-colors-next.conf`, not to the file kitty includes, and its post hook starts the script in the background, so matugen and the other hooks don't wait for it:

```toml
post_hook = '''sh -c 'sh "$(dirname "$(readlink -f "$HOME/.config/kitty/kitty.conf")")/fade-colors.sh"' >/dev/null 2>&1 &'''
```

[`config/matugen/config.toml:24`](../../config/matugen/config.toml#L24)

matugen runs hooks with your login shell, which may be fish, so the command is wrapped in `sh -c`. The script isn't linked into `~/.config`. The hook finds it next to the real `kitty.conf`, which is a link into the repo however yurice was installed.

The fade itself doesn't reload kitty's config. A reload costs kitty about 26 ms of CPU, which limits a fade to about 16 frames per second. Instead the script writes OSC 21, kitty's escape sequence for setting colors, to the tty of every kitty window. That costs kitty about 2 ms. First one `awk` run computes all 36 frames, each a line like `foreground=#e2e2e9;background=#121318;1=#ffb1c1;...`, with every color blended between the old and the new palette on the same in-out cubic curve as `Theme.easeInOut`. Then a loop writes one frame about every 22 ms, about 45 frames per second, so the terminal and the shell fade together in about 800 ms.

Each frame also sends OSC 11, the older sequence for the background, with the same background color. kitty doesn't repaint after OSC 21, so without it a window whose program draws nothing, like an idle prompt or lazygit, only showed the new colors on the next cursor blink or keypress. OSC 11 marks the window for a repaint.

OSC 21 only covers the text colors: foreground, background, selection, cursor and the 16 ANSI colors (as `0` to `15`). Borders, tab colors and `url_color` don't fade. After the last frame the script copies the new colors to `kitty-colors.conf` and sends `SIGUSR1` to every kitty. That reload switches the rest and drops the colors OSC 21 set, so kitty is back to plain config colors that match the last frame.

The windows' ttys come from `ps -A -o ppid= -o tty=`: every child of a kitty process that has a tty is a window's shell. This works on Linux and macOS. Two fades can overlap when you flick through wallpapers. Each run writes its process id to `kitty-fade.token`, and a run stops as soon as the token isn't its own. The loop writes every frame it shows to `kitty-fade.current`, so a new run starts from the colors on screen and turns toward the new target instead of jumping.

The script writes into the same ttys that programs like nvim write to. The kernel doesn't mix two `write` calls to one tty, so a frame only lands inside another program's escape sequence if that program splits one sequence across two writes. Terminal programs rarely do that, and the worst case is one wrong-looking sequence.

Programs that draw with the 16 ANSI colors, like fish, starship and lazygit, fade with kitty for free. Programs that set their own RGB colors don't.

The 16 ANSI colors come from matugen's custom colors (chapter 3), blended toward the wallpaper: red is the `bad` color, green is `good`, blue is `wifi`, and so on, with the bright variants from their matching "on container" colors. Red stays recognizably red for errors and green for success, while still matching the theme.

## fish

[`config/fish/config.fish`](../../config/fish/config.fish) is short. In interactive shells it starts starship, sets `EDITOR` to nvim, and replaces a few commands with nicer ones:

```fish
  alias ls="eza --icons --group-directories-first"
  alias ll="eza -lah --icons --group-directories-first"
  alias l="eza -lh --icons --group-directories-first"
  alias tree="eza --tree --icons --group-directories-first"
  alias less="less -S"
  alias cat="bat --theme base16-256 -S"
  alias top="btop"
  alias lgit="lazygit"
```

[`config/fish/config.fish:6-13`](../../config/fish/config.fish#L6-L13)

It also adds two abbreviations for rsync:

```fish
  abbr -a rsync "rsync -ahzP --info=progress2"
  abbr -a rsyncg "rsync -ahzP --info=progress2 --filter=':- .gitignore' --exclude=.git"
```

[`config/fish/config.fish:15-16`](../../config/fish/config.fish#L15-L16)

Typing `rsync` and a space expands it to a copy that keeps permissions and times (`-a`), compresses over the network (`-z`), resumes partial files (`-P`) and shows one overall progress bar with human-readable sizes (`-h`, `--info=progress2`). Then you add the source and target, like `user@host:~/videos/ .`. A trailing `/` on the source copies its contents instead of the folder itself.

`rsyncg` does the same but skips the `.git` folder and anything listed in a `.gitignore`, which rsync reads from every folder on the source side, so it works for downloads from a server too. rsync's patterns are close to git's but not identical: a line starting with `!` clears the rules in rsync instead of un-ignoring a file, and `.git/info/exclude` and the global gitignore aren't read.

`bat --theme base16-256` uses the terminal's own 16 colors instead of a built-in theme, so `cat` output follows the wallpaper through kitty. `files` opens Nautilus in the current folder detached from the terminal. The greeting is turned off.

The last two lines load your custom file:

```fish
set -l custom ~/.config/yurice/custom/fish/config.fish
test -f $custom; and source $custom
```

[`config/fish/config.fish:63-64`](../../config/fish/config.fish#L63-L64)

That's the place for your own aliases, abbreviations and `PATH` entries.

## starship

[`config/starship/starship.toml`](../../config/starship/starship.toml) keeps the prompt to one line: the Python virtualenv if there is one, the directory (shortened to 4 parts and to the repo root), the git branch and status, and a `❯` that turns red after a failed command. Username, hostname and package versions are off. Its colors are plain terminal colors (`green`, `red`, `purple`), so they also come from kitty's palette.

## tmux

[`config/tmux/tmux.conf`](../../config/tmux/tmux.conf) moves the prefix to `Ctrl+A`, splits with `prefix h` and `prefix v` in the current folder, turns the mouse on, and loads [tpm](https://github.com/tmux-plugins/tpm) with tmux-yank for copying.

The pane navigation is shared with neovim:

```conf
is_vim="ps -o state= -o comm= -t '#{pane_tty}' \
    | grep -iqE '^[^TXZ ]+ +(\\S+\\/)?g?(view|l?n?vim?x?|fzf)(diff)?$'"
bind-key -n "C-h" if-shell "$is_vim" "send-keys C-h"  "select-pane -L"
bind-key -n "C-j" if-shell "$is_vim" "send-keys C-j"  "select-pane -D"
bind-key -n "C-k" if-shell "$is_vim" "send-keys C-k"  "select-pane -U"
bind-key -n "C-l" if-shell "$is_vim" "send-keys C-l"  "select-pane -R"
```

[`config/tmux/tmux.conf:20-25`](../../config/tmux/tmux.conf#L20-L25)

`Ctrl+hjkl` moves between tmux panes, unless the current pane is running vim or fzf, in which case the keys are passed through. On the neovim side, vim-tmux-navigator does the opposite: it moves between vim splits and hands off to tmux at the edge. Together, `Ctrl+hjkl` moves across vim splits and tmux panes as if they were one grid. It's the same `hjkl` habit as niri's `Mod+hjkl` and the panels' `hjkl` (chapter 12), one level down.

Colors come from `~/.cache/yurice/tmux-colors.conf`, loaded with `source-file -q` so a missing file is fine. matugen's post hook runs `tmux source-file` on it, so running tmux sessions recolor too. The custom file is loaded the same way, just before plugins start.

## neovim

[`config/nvim/init.lua`](../../config/nvim/init.lua) just loads modules in order: transparency, options, keymaps, autocmds, plugins, a splash screen, LSP, linting and formatting, completion, and finally your custom file:

```lua
local custom = vim.fn.expand("~/.config/yurice/custom/nvim/init.lua")
if vim.fn.filereadable(custom) == 1 then
	dofile(custom)
end
```

[`config/nvim/init.lua:49-52`](../../config/nvim/init.lua#L49-L52)

### Plugins with vim.pack

There's no plugin manager plugin. Neovim 0.12 has a built-in one, `vim.pack`:

```lua
vim.pack.add({
	{ src = github .. "rose-pine/neovim", name = "rose-pine" },
	{ src = github .. "echasnovski/mini.nvim" },
	{ src = github .. "ibhagwan/fzf-lua" },
	{ src = github .. "christoomey/vim-tmux-navigator" },
	...
	{ src = github .. "neovim/nvim-lspconfig" },
	{ src = github .. "mason-org/mason.nvim" },
	{ src = github .. "creativenull/efmls-configs-nvim" },
	{ src = github .. "saghen/blink.lib" },
	{ src = github .. "saghen/blink.cmp" },
})
```

[`config/nvim/lua/plugins/init.lua:3-16`](../../config/nvim/lua/plugins/init.lua#L3-L16)

`vim.pack` clones missing plugins on first start, and records the exact commit of each in [`nvim-pack-lock.json`](../../config/nvim/nvim-pack-lock.json), which is committed. Everyone who installs yurice gets the same plugin versions. On Debian, where the packaged neovim is too old, the installer downloads a pinned upstream release (v0.12.6) and checks its checksum (chapter 23).

The plugins are few. mini.nvim provides comments, surround, indent guides, trailing space, icons, a file explorer and git signs in one package. fzf-lua does finding (`Space ff` files, `Space fg` grep, `Space fb` buffers). [bloknot.nvim](https://github.com/yujiqo/bloknot.nvim) is for notes, plain markdown files in `~/Notes`: `Space nn` makes a new note, `Space nl` lists them and `Space ns` searches them. If that folder is a git repo with an `origin` remote, it also syncs them. In every markdown file it renders the text, shows images in kitty and adds editing keys that start with `Space m`. `Space no` switches between the rendered view and the markdown code.

### Colors

[`lua/plugins/colorscheme.lua`](../../config/nvim/lua/plugins/colorscheme.lua) uses matugen's palette when it exists and Rosé Pine when it doesn't:

```lua
local function apply(palette)
	if palette then
		vim.cmd("highlight clear")
		require("mini.base16").setup({ palette = palette, use_cterm = true })
		vim.g.colors_name = "yurice"
	else
		vim.cmd("colorscheme rose-pine")
	end
	require("transparency").apply()
	shown = palette
end
```

[`config/nvim/lua/plugins/colorscheme.lua:22-32`](../../config/nvim/lua/plugins/colorscheme.lua#L22-L32)

matugen's [`nvim.lua` template](../../config/matugen/templates/nvim.lua) writes a Lua file that returns a base16 palette: 16 colors, `base00` to `base0F`, that the `mini.base16` plugin turns into a full colorscheme. The first eight are backgrounds and text from the Material roles. The last eight are accents, mostly from matugen's custom colors, used for errors, warnings, strings and so on.

Neovim has a `Signal` autocmd for `SIGUSR1`. matugen's post hook sends that signal to every running nvim (`pkill -USR1 -x nvim`), and each one fades to the new palette:

```lua
vim.api.nvim_create_autocmd("Signal", {
	pattern = "SIGUSR1",
	desc = "fade to the new wallpaper colors",
	callback = function()
		local target = read()
		if not (target and shown) then
			fade:stop()
			apply(target)
			vim.cmd("redraw!")
			return
		end
		local from, start = shown, vim.uv.now()
		fade:start(
			0,
			16,
			vim.schedule_wrap(function()
				local p = math.min((vim.uv.now() - start) / fade_ms, 1)
				apply(mix(from, target, p < 0.5 and 4 * p ^ 3 or 1 - (2 - 2 * p) ^ 3 / 2))
				if p < 1 then
					vim.cmd("redraw")
				else
					fade:stop()
					vim.cmd("redraw!")
				end
			end)
		)
	end,
})
```

[`config/nvim/lua/plugins/colorscheme.lua:50-77`](../../config/nvim/lua/plugins/colorscheme.lua#L50-L77)

`shown` is the palette on screen. A `vim.uv` timer fires every 16 ms, and each tick blends every color from the old palette toward the new one with `mix`, on the same in-out cubic curve and over the same 800 ms as the shell and kitty, then builds the whole colorscheme again from the blend. That takes about 4 ms for the roughly 1000 highlight groups, and `mini.base16` doesn't fire `ColorScheme`, so no plugin reacts to every frame. Progress comes from the clock, not from counting ticks, so a slow frame doesn't make the fade longer. A new palette during a fade starts from the colors on screen, so it turns toward the new target instead of jumping. Without a palette file, or on the very first one, it switches at once.

`transparency.lua` then clears the background of every highlight group that used the normal background color, so kitty's translucent background and blur show through the editor.

### Borders

Floating windows have rounded borders, or square ones in box mode (chapter 3). Every float follows one option, `winborder`: neovim's own hover and diagnostic windows, blink.cmp's menu and mini.files use it when no border is given, and fzf-lua gets a function that returns it, so it's read each time a picker opens. [`lua/options.lua`](../../config/nvim/lua/options.lua) sets it from a file the shell writes, `~/.cache/yurice/nvim-border`, which holds `single` in box mode and `rounded` otherwise:

```lua
local border_file = vim.fn.expand("~/.cache/yurice/nvim-border")

local function read_border()
	local ok, lines = pcall(vim.fn.readfile, border_file)
	vim.o.winborder = ok and lines[1] == "single" and "single" or "rounded"
end

read_border()

vim.api.nvim_create_autocmd("Signal", {
	pattern = "SIGUSR1",
	desc = "follow box mode from the shell",
	callback = read_border,
})
```

[`config/nvim/lua/options.lua:79-92`](../../config/nvim/lua/options.lua#L79-L92)

When box mode changes, the shell sends the same `SIGUSR1` as matugen, so running editors switch right away.

### Language servers

[`lua/lsp.lua`](../../config/nvim/lua/lsp.lua) enables servers with neovim's built-in `vim.lsp.enable`, using configs from nvim-lspconfig: Lua, Rust, Nix, Python, Svelte, QML (`qmlls`, which reads the `.qmlls.ini` quickshell generates), Markdown and SQL. mason.nvim can install them on systems that don't package them.

Formatting and linting go through one more server, efm-langserver, set up in [`lua/efmls.lua`](../../config/nvim/lua/efmls.lua). It runs stylua and selene for Lua, alejandra for Nix, rustfmt, prettier for Markdown, ruff for Python, sql-formatter, and `qmlformat -w 2` for QML. That last one is how yurice's own QML stays formatted with two-space indents. Completion is blink.cmp.

## lazygit and less

[`config/lazygit/config.yml`](../../config/lazygit/config.yml) has one setting: don't ask "press enter to return" after running a command.

[`config/less/key`](../../config/less/key) is linked to `~/.lesskey` and binds `h` and `l` to scroll sideways. fish's `less` alias adds `-S`, which turns off line wrapping, so long lines can be scrolled with `h` and `l` like in vim.

## fastfetch

fastfetch is the system info printout. Its config is a matugen template, [`fastfetch.jsonc`](../../config/matugen/templates/fastfetch.jsonc), so its key and title colors are the wallpaper's primary color, written as 24-bit escape codes (`38;2;r;g;b`). It's grouped into system, desktop and hardware sections. The terminal and font rows are small scripts: [`terminal-name.sh`](../../config/fastfetch/terminal-name.sh) reports kitty even inside tmux, where fastfetch would otherwise just see "tmux", and [`kitty-font.sh`](../../config/fastfetch/kitty-font.sh) reads the font from kitty's config files, your custom one included.

The `fastfetch` command is replaced by a fish function. When run plainly in a terminal, it plays your distro's logo from [`config/fastfetch/logos/`](../../config/fastfetch/logos) as a 3D slab tumbling in colored ASCII. Each file holds 120 prerendered frames, one per line, 32 columns by 16 rows, with the rows joined by `\e[1E` (cursor to the start of the next line). Over the loop the logo turns once around the x axis and once around the y axis, so the last frame leads back into the first. The frames are rendered from the PNGs in [`config/fastfetch/images/`](../../config/fastfetch/images) by [`fastfetch-ascii.py`](../../tools/fastfetch-ascii.py). It extrudes the logo into a slab, casts a ray from the eye through 4 by 8 points per character cell, and lights what it hits with one point light. The average brightness of a cell picks a character from ` .,-~:;=!*#$@`, and the logo's one or two main colors (darker on the sides) pick the color. To render a logo again after changing its PNG:

```sh
nix-shell -p 'python3.withPackages (ps: [ps.numpy ps.pillow])' --run \
  'python3 tools/fastfetch-ascii.py config/fastfetch/images/arch.png config/fastfetch/logos/arch.txt'
```

The function prints fastfetch with a blank 32 by 16 logo, vertically centered next to the text, and hands the rest to [`spin.sh`](../../config/fastfetch/spin.sh). That script asks the terminal for the cursor row (`\e[6n`), works out the logo's top row from it, and starts a detached loop that draws a frame every 50 ms. Each frame saves the cursor, jumps to that row, draws, and restores the cursor, so you can type at the prompt while it spins. While it spins, the function also binds every key that types a character (fish's generic `bind ''`) to stop the loop and clear the screen before the character is inserted, so you don't see the logo freeze. The binding removes itself after the first key. Resizing the window or changing kitty's font size does the same, through a handler on `COLUMNS` and `LINES`, since the terminal reflows the text and the logo's row is no longer right. A fixed row is only right until the screen scrolls, so the loop is also stopped without clearing when you run a command without typing (from history with the arrow keys or `ctrl+r`), press Enter on an empty prompt or exit fish. In those cases the logo stays at the frame it was on. If the output is as tall as the window, the logo's row would be in scrollback, so it shows fastfetch's small logo instead. The function also wraps long lines with [`wrap.awk`](../../config/fastfetch/wrap.awk) so the text never runs into the logo. With arguments, or when its output isn't a terminal, it falls back to normal fastfetch with the generated config.

That's the end of Part V. Everything yurice puts on your screen is now covered. Part VI is about getting it onto a machine and keeping it working.
