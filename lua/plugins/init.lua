-- Plugin entry point for lazy.nvim.
-- Each file in lua/plugins/*.lua returns a small list of plugin specs.
-- To add a plugin, pick the group that explains why the plugin exists.

local M = {}

-- Append every plugin spec from `source` into `target` without changing order.
local function extend(target, source)
  for _, plugin in ipairs(source) do
    table.insert(target, plugin)
  end
end

-- The order matches the old single-file config:
-- shared libraries -> UI -> editor tools -> language tools -> database tools.
local default_plugins = {}
extend(default_plugins, require "plugins.core")
extend(default_plugins, require "plugins.ui")
extend(default_plugins, require "plugins.editor")
extend(default_plugins, require "plugins.lang")
extend(default_plugins, require "plugins.database")

-- Plugin-dependent autocommands are loaded after plugin specs are known.
require "plugins.configs.autocmds"

local config = require("core.utils").load_config()

-- Optional user plugin module from lua/custom/chadrc.lua.
-- Example: M.plugins = "custom.plugins" imports lua/custom/plugins.lua.
if #config.plugins > 0 then
  table.insert(default_plugins, { import = config.plugins })
end

-- Start lazy.nvim with the full plugin list and the grouped lazy options.
require("lazy").setup(default_plugins, config.lazy_nvim)

return M

