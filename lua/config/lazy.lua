-- lazy.nvim bootstrap and plugin loading.
-- This file is the only place that installs/starts the plugin manager.

local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

-- First run: install lazy.nvim and NvChad/base46 support files.
if not vim.uv.fs_stat(lazypath) then
  require("core.bootstrap").gen_chadrc_template()
  require("core.bootstrap").lazy(lazypath)
end

-- Make lazy.nvim available before plugin specs are required.
vim.opt.rtp:prepend(lazypath)

-- Load compiled NvChad/base46 defaults before custom highlights are applied.
dofile(vim.g.base46_cache .. "defaults")
require("core.highlights").apply()

-- Tell UI plugins that the terminal has Nerd Font icons available.
vim.g.have_nerd_font = true

-- Load all grouped plugin specs from lua/plugins/*.
require "plugins"

