-- Настройки nvim-treesitter: парсеры, подсветка и отступы.
local nix_parser_paths = {
  vim.env.NVIM_TREESITTER_PARSERS,
  "/run/current-system/sw/share/nvim-treesitter-parsers",
}

-- Парсеры должны приходить из nixconf. Добавляем и session env, и /run/current-system:
-- после rebuild env в старой сессии терминала может указывать на предыдущий store path.
for _, parser_path in ipairs(nix_parser_paths) do
  if parser_path and vim.uv.fs_stat(parser_path) then
    vim.opt.runtimepath:prepend(parser_path)
  end
end

local parser_aliases = {
  bash = { "sh", "shell", "zsh" },
  javascript = { "js", "jsx" },
  latex = { "tex" },
  python = { "py" },
  typescript = { "ts" },
  yaml = { "yml" },
}

for parser, filetypes in pairs(parser_aliases) do
  vim.treesitter.language.register(parser, filetypes)
end

local query_overrides = {
  latex = { "highlights" },
  markdown = { "highlights", "injections" },
  python = { "highlights" },
}

for language, query_names in pairs(query_overrides) do
  for _, query_name in ipairs(query_names) do
    local query_path = vim.fn.stdpath("config") .. "/queries/" .. language .. "/" .. query_name .. ".scm"
    if vim.uv.fs_stat(query_path) then
      local lines = vim.fn.readfile(query_path)
      vim.treesitter.query.set(language, query_name, table.concat(lines, "\n"))
    end
  end
end

local options = {
  -- Парсеры ставятся через nixconf, поэтому nvim-treesitter не должен ничего скачивать.
  ensure_installed = {},
  auto_install = false,
  sync_install = false,

  -- Подсветка строится по синтаксическому дереву.
  highlight = {
    enable = true,
    use_languagetree = true,
    -- Shell-скрипты сейчас падают на Neovim 0.12.1 при разборе через текущую
    -- комбинацию nvim-treesitter + Nix parser, поэтому оставляем regex highlight.
    disable = { "bash" },
  },

  -- Treesitter indent для JS/TS нестабилен на незавершённых блоках во время ввода.
  -- Штатные indent-файлы Neovim лучше держат закрывающую скобку на нужном уровне.
  indent = {
    enable = true,
    disable = { "javascript", "typescript", "tsx" },
  },
}

local has_autotag, autotag = pcall(require, "nvim-ts-autotag")

if has_autotag then
  -- Если плагин установлен через Nix, включаем авто-закрытие и переименование HTML/XML тегов.
  autotag.setup {
    opts = {
      enable_close = true,
      enable_rename = true,
      enable_close_on_slash = false,
    },
    per_filetype = {
      html = {
        enable_close = true,
        enable_rename = true,
      },
      templ = {
        enable_close = true,
        enable_rename = true,
      },
      javascriptreact = {
        enable_close = true,
        enable_rename = true,
      },
      typescriptreact = {
        enable_close = true,
        enable_rename = true,
      },
    },
  }
end

return options
