-- Database plugins.
-- SQL UI and database completion are grouped separately because they are optional tools.

return {

  -- Базовый доступ к базам данных из Neovim.
  {
    "tpope/vim-dadbod",
    lazy = false,
  },

  -- UI для vim-dadbod.
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies = { "tpope/vim-dadbod" },
    cmd = { "DBUI" },
    lazy = false,
    config = function()
      require("plugins.configs.dadbod").config()
    end,
  },

  -- SQL-автодополнение для vim-dadbod.
  {
    "kristijanhusak/vim-dadbod-completion",
    ft = { "sql" },
    dependencies = { "hrsh7th/nvim-cmp" },
  },
}
