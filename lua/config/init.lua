-- Loads the whole configuration in a predictable order.
-- If Neovim breaks during startup, check these files from top to bottom.

-- Shared values used by other modules must be prepared first.
require "config.options"

-- Filetype rules should exist before plugins and LSP start reading buffers.
require "config.filetypes"

-- Diagnostics are global UI rules for LSP, linters and formatters.
require "config.diagnostics"

-- Autocommands react to editor events such as opening or saving files.
require "config.autocmds"

-- User commands add custom :Commands to Neovim.
require "config.commands"

-- Optional local config is loaded after base settings, before plugins.
require "config.local_init"

-- Keymaps are loaded before plugins, so plugin modules can extend them later.
require("core.utils").load_mappings()

-- lazy.nvim bootstrap, theme cache loading and plugin setup live here.
require "config.lazy"

