-- Core editor options.
-- This file should contain only built-in Neovim settings, not plugin setup.

local constants = require "config.constants"
local config = require("core.utils").load_config()
local opt = vim.opt
local g = vim.g

-- NvChad/base46 reads these globals while building the UI theme.
g.nvchad_theme = config.ui.theme
g.base46_cache = constants.base46_cache
g.toggle_theme_icon = constants.toggle_theme_icon
g.transparency = config.ui.transparency

-- Use a single global statusline across the full Neovim window.
opt.laststatus = 3
opt.showmode = false

-- Share clipboard with the OS and highlight the current cursor line.
opt.clipboard = "unnamedplus"
opt.cursorline = true

-- Default indentation: two spaces, never literal tab characters.
opt.expandtab = true
opt.shiftwidth = 2
opt.smartindent = true
opt.tabstop = 2
opt.softtabstop = 2

-- Search is case-insensitive until the search text contains uppercase letters.
opt.ignorecase = true
opt.smartcase = true

-- Enable mouse support in all modes.
opt.mouse = "a"

-- Hide end-of-buffer tildes for a cleaner empty area.
opt.fillchars = { eob = " " }

-- Wrap long lines by words and visually indent wrapped parts.
opt.wrap = true
opt.linebreak = true
opt.breakindent = true
opt.breakindentopt = { "shift:2", "sbr" }
opt.showbreak = "↪ "

-- Show absolute line numbers; relative numbers are controlled by mappings.
opt.number = true
opt.numberwidth = 2
opt.ruler = false

-- Skip the default Neovim intro message.
opt.shortmess:append "sI"

-- Keep the sign column visible to avoid text jumping when diagnostics appear.
opt.signcolumn = "yes"

-- New splits open in the most natural directions.
opt.splitbelow = true
opt.splitright = true

-- Required for modern themes and true-color terminal rendering.
opt.termguicolors = true

-- Delay for mapped key sequences such as <leader> combinations.
opt.timeoutlen = 400

-- Persistent undo keeps undo history after closing a file.
opt.undofile = true

-- Background update frequency; also affects plugins like gitsigns.
opt.updatetime = 250

-- Allow h/l and arrow movement to cross line boundaries.
opt.whichwrap:append "<>[]hl"

-- Configure <leader> in one place.
g.mapleader = constants.leader

-- Disable unused language providers to avoid startup warnings and lookups.
for _, provider in ipairs(constants.disabled_providers) do
  vim.g["loaded_" .. provider .. "_provider"] = 0
end

-- External LSP servers, linters and formatters are expected from nixos-config.
-- Mason is intentionally not added to PATH on NixOS.

