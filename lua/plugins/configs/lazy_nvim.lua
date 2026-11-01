return {
  defaults = { lazy = true },
  install = { colorscheme = { "nvchad" } },

  -- LuaRocks в этом конфиге не нужен, поэтому lazy.nvim не будет проверять hererocks.
  rocks = { enabled = false },

  -- Иконки в окне lazy.nvim.
  ui = {
    icons = {
      ft = "",
      lazy = "󰂠 ",
      loaded = "",
      not_loaded = "",
    },
  },

  -- Отключает стандартные runtime-плагины, которые заменены Lua-конфигом и lazy.nvim.
  performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "tohtml",
        "getscript",
        "getscriptPlugin",
        "gzip",
        "logipat",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "matchit",
        "tar",
        "tarPlugin",
        "rrhelper",
        "spellfile_plugin",
        "vimball",
        "vimballPlugin",
        "zip",
        "zipPlugin",
        "tutor",
        "rplugin",
        "syntax",
        "synmenu",
        "optwin",
        "compiler",
        "bugreport",
        "ftplugin",
      },
    },
  },
}
