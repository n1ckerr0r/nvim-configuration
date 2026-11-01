-- Hardcoded values are grouped here on purpose.
-- Change this file first when you want different global defaults.

local M = {}

-- Space is used as <leader>, so mappings look like "<leader>ff".
M.leader = " "

-- NvChad/base46 stores compiled highlight files in this directory.
M.base46_cache = vim.fn.stdpath "data" .. "/nvchad/base46/"

-- Icon shown by NvChad when toggling between configured themes.
M.toggle_theme_icon = "   "

-- Providers disabled because this config gets tools from Nix/system packages.
M.disabled_providers = { "node", "perl", "python3", "ruby" }

-- PlantUML file extensions that should all use the same filetype.
M.plantuml_extensions = {
  iuml = "plantuml",
  plantuml = "plantuml",
  pu = "plantuml",
  puml = "plantuml",
  uml = "plantuml",
}

-- Common diagnostic look used by LSP and none-ls.
M.diagnostics = {
  virtual_text = {
    prefix = "●",
    spacing = 2,
  },
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = true,
}

return M

