require("rose-pine").setup({
	variant = "moon",
	styles = {
		bold = false,
		italic = false,
		transparency = true,
	},
})

local palette_file = vim.fn.expand("~/.cache/yurice/nvim-colors.lua")
local fade_ms = 800
local fade = vim.uv.new_timer()
local shown

local function read()
	local ok, palette = pcall(dofile, palette_file)
	if ok and type(palette) == "table" then
		return palette
	end
end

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

local function mix(from, to, t)
	local out = {}
	for name, color in pairs(to) do
		local old = from[name] or color
		local hex = "#"
		for i = 2, 6, 2 do
			local a, b = tonumber(old:sub(i, i + 1), 16), tonumber(color:sub(i, i + 1), 16)
			hex = hex .. string.format("%02x", math.floor(a + (b - a) * t + 0.5))
		end
		out[name] = hex
	end
	return out
end

apply(read())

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
