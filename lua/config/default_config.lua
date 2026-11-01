-- Default NvChad-compatible configuration values.
-- Hard UI/plugin defaults are grouped here so custom overrides stay small.

local M = {}

M.options = {
  nvchad_branch = "v2.0",
}

M.ui = {
  ------------------------------- Настройки base46 -------------------------------------
  -- Пользовательские группы подсветки для темы.
  hl_add = {},
  hl_override = {},
  changed_themes = {},
  theme_toggle = { "tokyodark", "one_light" },
  theme = "tokyodark", -- Контрастная тема по умолчанию.
  transparency = false,
  lsp_semantic_tokens = false, -- Семантическая подсветка LSP отключена ради стабильного вида темы.

  -- Дополнительные интеграции base46, которые нужно скомпилировать явно.
  extended_integrations = {},

  -- Внешний вид меню автодополнения.
  cmp = {
    icons = true,
    lspkind_text = true,
    style = "default", -- Стили: default, flat_light, flat_dark, atom, atom_colored.
    border_color = "grey_fg", -- Цвет рамки для стиля default.
    selected_item_bg = "colored", -- Фон выбранного пункта: colored или simple.
  },

  telescope = { style = "borderless" }, -- Оформление Telescope: borderless или bordered.

  ------------------------------- Модули интерфейса NvChad -----------------------------
  statusline = {
    theme = "default", -- Стили: default, vscode, vscode_colored, minimal.
    -- Разделители зависят от выбранной темы строки статуса.
    separator_style = "default",
    overriden_modules = nil,
  },

  -- Строка буферов загружается после появления первого буфера.
  tabufline = {
    show_numbers = false,
    enabled = true,
    lazyload = true,
    overriden_modules = nil,
  },

  -- Стартовый экран NvDash.
  nvdash = {
    load_on_startup = false,

    header = {
      "           ▄ ▄                   ",
      "       ▄   ▄▄▄     ▄ ▄▄▄ ▄ ▄     ",
      "       █ ▄ █▄█ ▄▄▄ █ █▄█ █ █     ",
      "    ▄▄ █▄█▄▄▄█ █▄█▄█▄▄█▄▄█ █     ",
      "  ▄ █▄▄█ ▄ ▄▄ ▄█ ▄▄▄▄▄▄▄▄▄▄▄▄▄▄  ",
      "  █▄▄▄▄ ▄▄▄ █ ▄ ▄▄▄ ▄ ▄▄▄ ▄ ▄ █ ▄",
      "▄ █ █▄█ █▄█ █ █ █▄█ █ █▄█ ▄▄▄ █ █",
      "█▄█ ▄ █▄▄█▄▄█ █ ▄▄█ █ ▄ █ █▄█▄█ █",
      "    █▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█ █▄█▄▄▄█    ",
    },

    buttons = {
      { "  Find File", "Spc f f", "Telescope find_files" },
      { "󰈚  Recent Files", "Spc f o", "Telescope oldfiles" },
      { "󰈭  Find Word", "Spc f w", "Telescope live_grep" },
      { "  Bookmarks", "Spc m a", "Telescope marks" },
      { "  Themes", "Spc t h", "Telescope themes" },
      { "  Mappings", "Spc c h", "NvCheatsheet" },
    },
  },

  cheatsheet = { theme = "grid" }, -- Вид подсказки маппингов: simple или grid.

  lsp = {
    -- Подсказка сигнатуры функции во время ввода аргументов.
    signature = {
      disabled = false,
      silent = true, -- Не показывает сообщение, когда сигнатура недоступна.
    },
  },
}

M.plugins = "" -- Модуль с дополнительными плагинами, например "custom.plugins".

M.lazy_nvim = require "plugins.configs.lazy_nvim" -- Настройки lazy.nvim.

M.mappings = require "core.mappings"

return M
