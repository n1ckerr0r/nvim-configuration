-- Compatibility wrapper.
-- New config starts from lua/config/init.lua, but old modules may still call
-- `require("core")`. Keeping this wrapper avoids breaking those references.
require "config.options"
require "config.autocmds"
require "config.commands"
