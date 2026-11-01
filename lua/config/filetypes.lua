-- Filetype rules that are independent from plugins.
-- Plugins and LSP use filetypes to decide when they should run.

local constants = require "config.constants"

-- Treat all common PlantUML extensions as the same filetype.
vim.filetype.add({
  extension = constants.plantuml_extensions,
})

-- Enable standard filetype detection, ftplugins and indentation scripts.
vim.cmd [[
  filetype on
  filetype plugin on
  filetype indent on
]]

