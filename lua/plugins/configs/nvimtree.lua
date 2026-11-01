local options = {
  -- Показывает dotfiles и не даёт дереву заходить в пользовательский custom-каталог NvChad.
  filters = {
    dotfiles = false,
    exclude = { vim.fn.stdpath "config" .. "/lua/custom" },
  },

  -- nvim-tree заменяет стандартный netrw и синхронизируется с текущей директорией.
  disable_netrw = true,
  hijack_netrw = true,
  hijack_cursor = true,
  hijack_unnamed_buffer_when_opening = false,
  sync_root_with_cwd = true,
  update_focused_file = {
    enable = true,
    update_root = false,
  },

  -- Вид и ширина панели дерева.
  view = {
    adaptive_size = false,
    side = "left",
    width = 30,
    preserve_window_proportions = true,
  },

  -- Git-индикаторы скрыты, потому что за них отвечает gitsigns.
  git = {
    enable = false,
    ignore = true,
  },

  -- Следит за изменениями файловой системы и обновляет дерево.
  filesystem_watchers = {
    enable = true,
  },

  -- При открытии файла дерево может подстроить ширину окна.
  actions = {
    open_file = {
      resize_window = true,
    },
  },

  -- Отрисовка папок, файлов и иконок.
  renderer = {
    root_folder_label = false,
    highlight_git = false,
    highlight_opened_files = "none",

    indent_markers = {
      enable = false,
    },

    icons = {
      show = {
        file = true,
        folder = true,
        folder_arrow = true,
        git = false,
      },

      glyphs = {
        default = "󰈚",
        symlink = "",
        folder = {
          default = "",
          empty = "",
          empty_open = "",
          open = "",
          symlink = "",
          symlink_open = "",
          arrow_open = "",
          arrow_closed = "",
        },
        git = {
          unstaged = "✗",
          staged = "✓",
          unmerged = "",
          renamed = "➜",
          untracked = "★",
          deleted = "",
          ignored = "◌",
        },
      },
    },
  },
}

return options
