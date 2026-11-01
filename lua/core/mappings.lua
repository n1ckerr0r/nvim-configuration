-- Обозначения режимов: n — обычный, v — визуальный, i — ввод, t — терминал.

local M = {}

local function toggle_diagnostic_quickfix()
  for _, win in ipairs(vim.fn.getwininfo()) do
    if win.quickfix == 1 and win.loclist == 0 then
      vim.cmd "cclose"
      return
    end
  end

  if vim.tbl_isempty(vim.diagnostic.get(nil)) then
    vim.notify("No diagnostics", vim.log.levels.INFO)
    return
  end

  vim.diagnostic.setqflist({ open = false })
  vim.cmd "botright copen"
end

local function paste_clipboard_image()
  local supported_filetypes = {
    markdown = true,
    ["markdown.mdx"] = true,
    tex = true,
    plaintex = true,
    typst = true,
  }

  local filetype = vim.bo.filetype
  if not supported_filetypes[filetype] then
    vim.notify("Image paste is only configured for .md, .tex and .typ files", vim.log.levels.WARN)
    return
  end

  local current_file = vim.api.nvim_buf_get_name(0)
  if current_file == "" then
    vim.notify("Save the current file before pasting an image", vim.log.levels.WARN)
    return
  end

  if vim.fn.executable("wl-paste") ~= 1 then
    vim.notify("wl-paste is not available", vim.log.levels.ERROR)
    return
  end

  local types = vim.system({ "wl-paste", "--list-types" }, { text = true }):wait()
  if types.code ~= 0 then
    vim.notify("Could not read clipboard types", vim.log.levels.ERROR)
    return
  end

  local mime_to_ext = {
    ["image/png"] = "png",
    ["image/jpeg"] = "jpg",
    ["image/jpg"] = "jpg",
    ["image/webp"] = "webp",
    ["image/gif"] = "gif",
    ["image/bmp"] = "bmp",
    ["image/svg+xml"] = "svg",
  }

  local mime
  for clipboard_type in types.stdout:gmatch("[^\r\n]+") do
    if mime_to_ext[clipboard_type] then
      mime = clipboard_type
      break
    end
  end

  if not mime then
    vim.notify("Clipboard does not contain a supported image", vim.log.levels.WARN)
    return
  end

  local dir = vim.fs.dirname(current_file)
  local ext = mime_to_ext[mime]
  local timestamp = os.date("%Y%m%d-%H%M%S")
  local basename = "image-" .. timestamp .. "." .. ext
  local path = vim.fs.joinpath(dir, basename)
  local index = 1

  while vim.uv.fs_stat(path) do
    basename = string.format("image-%s-%02d.%s", timestamp, index, ext)
    path = vim.fs.joinpath(dir, basename)
    index = index + 1
  end

  local image_file = assert(vim.uv.fs_open(path, "w", 438))
  local paste = vim.system({ "wl-paste", "--no-newline", "--type", mime }, {
    stdout = function(_, data)
      if data then
        vim.uv.fs_write(image_file, data, -1)
      end
    end,
  }):wait()
  vim.uv.fs_close(image_file)
  if paste.code ~= 0 then
    vim.notify("Could not save clipboard image", vim.log.levels.ERROR)
    return
  end

  local link
  if filetype == "tex" or filetype == "plaintex" then
    link = "\\includegraphics{" .. basename .. "}"
  elseif filetype == "typst" then
    link = '#image("' .. basename .. '")'
  else
    link = "![](" .. basename .. ")"
  end

  vim.api.nvim_put({ link }, "c", true, true)
  vim.notify("Saved " .. basename, vim.log.levels.INFO)
end

local function paste_clipboard_to_terminal()
  local job_id = vim.b.terminal_job_id
  if not job_id then
    vim.notify("Current buffer is not a terminal", vim.log.levels.WARN)
    return
  end

  local text = vim.fn.getreg "+"
  if text == "" then
    text = vim.fn.getreg "*"
  end

  if text == "" then
    vim.notify("Clipboard is empty", vim.log.levels.WARN)
    return
  end

  vim.api.nvim_chan_send(job_id, text)
end

local function is_nvim_tree_window(win)
  local buf = vim.api.nvim_win_get_buf(win)
  return vim.bo[buf].filetype == "NvimTree"
end

local function focus_non_tree_window()
  if not is_nvim_tree_window(0) then
    return
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if win ~= vim.api.nvim_get_current_win() and not is_nvim_tree_window(win) then
      vim.api.nvim_set_current_win(win)
      return
    end
  end

  vim.cmd "rightbelow vnew"
end

local function toggle_terminal(type)
  focus_non_tree_window()
  require("nvterm.terminal").toggle(type)
end

local function new_terminal(type)
  focus_non_tree_window()
  require("nvterm.terminal").new(type)
end

local resize_mode = {
  active = false,
  buf = nil,
}

local function stop_resize_mode()
  if not resize_mode.active or not resize_mode.buf then
    return
  end

  resize_mode.active = false

  for _, lhs in ipairs { "h", "j", "k", "l", "<Esc>" } do
    pcall(vim.keymap.del, "n", lhs, { buffer = resize_mode.buf })
  end

  resize_mode.buf = nil
end

local function resize_current_window(direction)
  local commands = {
    h = "vertical resize -4",
    l = "vertical resize +4",
    j = "resize -3",
    k = "resize +3",
  }

  vim.cmd(commands[direction])
end

local function start_resize_mode()
  if vim.api.nvim_get_mode().mode == "t" then
    vim.cmd "stopinsert"
  end

  local buf = vim.api.nvim_get_current_buf()

  if resize_mode.active and resize_mode.buf ~= buf then
    stop_resize_mode()
  end

  if not resize_mode.active then
    resize_mode.active = true
    resize_mode.buf = buf

    for _, lhs in ipairs { "h", "j", "k", "l" } do
      vim.keymap.set("n", lhs, function()
        resize_current_window(lhs)
      end, { buffer = buf, silent = true, nowait = true, desc = "Resize mode" })
    end

    vim.keymap.set("n", "<Esc>", stop_resize_mode, {
      buffer = buf,
      silent = true,
      nowait = true,
      desc = "Exit resize mode",
    })
  end
end

M.general = {
  i = {
    -- Быстрый переход в начало и конец строки из insert-режима.
    ["<C-b>"] = { "<ESC>^i", "Beginning of line" },
    ["<C-e>"] = { "<End>", "End of line" },

    -- Перемещение курсора без выхода из insert-режима.
    ["<C-h>"] = { "<Left>", "Move left" },
    ["<C-l>"] = { "<Right>", "Move right" },
    ["<C-k>"] = { "<Up>", "Move up" },
    ["<C-S-v>"] = { paste_clipboard_image, "Paste clipboard image" },
  },

  n = {
    ["<Esc>"] = { "<cmd> noh <CR>", "Clear highlights" },
    -- Переключение между окнами.
    ["<C-h>"] = { "<C-w>h", "Window left" },
    ["<C-l>"] = { "<C-w>l", "Window right" },
    ["<C-j>"] = { "<C-w>j", "Window down" },
    ["<C-k>"] = { "<C-w>k", "Window up" },

    -- Сохранение текущего файла.
    ["<C-s>"] = { "<cmd> w <CR>", "Save file" },

    -- Копирование всего файла в системный буфер.
    ["<C-c>"] = { "<cmd> %y+ <CR>", "Copy whole file" },
    ["<C-S-v>"] = { paste_clipboard_image, "Paste clipboard image" },

    -- Переключение обычных и относительных номеров строк.
    ["<leader>n"] = { "<cmd> set nu! <CR>", "Toggle line number" },
    ["<leader>rn"] = { "<cmd> set rnu! <CR>", "Toggle relative number" },

    -- Для длинных строк j/k идут по экранным строкам, но счётчики и режим оператора работают как обычно.
    ["j"] = { 'v:count || mode(1)[0:1] == "no" ? "j" : "gj"', "Move down", opts = { expr = true } },
    ["k"] = { 'v:count || mode(1)[0:1] == "no" ? "k" : "gk"', "Move up", opts = { expr = true } },
    ["<Up>"] = { 'v:count || mode(1)[0:1] == "no" ? "k" : "gk"', "Move up", opts = { expr = true } },
    ["<Down>"] = { 'v:count || mode(1)[0:1] == "no" ? "j" : "gj"', "Move down", opts = { expr = true } },

    -- Новый пустой буфер и справка по маппингам.
    ["<leader>b"] = { "<cmd> enew <CR>", "New buffer" },
    ["<leader>ch"] = { "<cmd> NvCheatsheet <CR>", "Mapping cheatsheet" },

    ["<leader>fm"] = {
      function()
        vim.lsp.buf.format { async = true }
      end,
      "LSP formatting",
    },

    ["<leader>q"] = {
      toggle_diagnostic_quickfix,
      "Toggle diagnostic quickfix",
    },

    -- После <leader>r можно удерживать hjkl для изменения размера окна.
    ["<leader>r"] = { start_resize_mode, "Resize mode" },
  },

  t = {
    ["<C-x>"] = { vim.api.nvim_replace_termcodes("<C-\\><C-N>", true, true, true), "Escape terminal mode" },
    ["<C-S-v>"] = { paste_clipboard_to_terminal, "Paste clipboard to terminal" },
    ["<leader>r"] = { start_resize_mode, "Resize mode" },
  },

  v = {
    ["<Up>"] = { 'v:count || mode(1)[0:1] == "no" ? "k" : "gk"', "Move up", opts = { expr = true } },
    ["<Down>"] = { 'v:count || mode(1)[0:1] == "no" ? "j" : "gj"', "Move down", opts = { expr = true } },
    -- После изменения отступа выделение остаётся активным.
    ["<"] = { "<gv", "Indent line" },
    [">"] = { ">gv", "Indent line" },
  },

  x = {
    ["j"] = { 'v:count || mode(1)[0:1] == "no" ? "j" : "gj"', "Move down", opts = { expr = true } },
    ["k"] = { 'v:count || mode(1)[0:1] == "no" ? "k" : "gk"', "Move up", opts = { expr = true } },
    -- В визуальном режиме вставка не затирает последний скопированный текст заменённым текстом.
    ["p"] = { 'p:let @+=@0<CR>:let @"=@0<CR>', "Dont copy replaced text", opts = { silent = true } },
  },
}

M.tabufline = {
  plugin = true,

  n = {
    -- Переключение между буферами.
    ["<tab>"] = {
      function()
        require("nvchad.tabufline").tabuflineNext()
      end,
      "Goto next buffer",
    },

    ["<S-tab>"] = {
      function()
        require("nvchad.tabufline").tabuflinePrev()
      end,
      "Goto prev buffer",
    },

    -- Закрытие обычного буфера и скрытие терминального буфера.
    ["<leader>x"] = {
      function()
        require("nvchad.tabufline").close_buffer()
      end,
      "Close buffer",
    },
  },
}

M.comment = {
  plugin = true,

  -- Комментирование строки или выделенного блока.
  n = {
    ["<leader>/"] = {
      function()
        require("Comment.api").toggle.linewise.current()
      end,
      "Toggle comment",
    },
  },

  v = {
    ["<leader>/"] = {
      "<ESC><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<CR>",
      "Toggle comment",
    },
  },
}

M.lspconfig = {
  plugin = true,

  n = {
    -- Переходы по символам и справка от LSP.
    ["gD"] = {
      function()
        vim.lsp.buf.declaration()
      end,
      "LSP declaration",
    },

    ["gd"] = {
      function()
        vim.lsp.buf.definition()
      end,
      "LSP definition",
    },

    ["K"] = {
      function()
        vim.lsp.buf.hover()
      end,
      "LSP hover",
    },

    ["gi"] = {
      function()
        vim.lsp.buf.implementation()
      end,
      "LSP implementation",
    },

    ["<leader>ls"] = {
      function()
        vim.lsp.buf.signature_help()
      end,
      "LSP signature help",
    },

    ["<leader>D"] = {
      function()
        vim.lsp.buf.type_definition()
      end,
      "LSP definition type",
    },

    ["<leader>ra"] = {
      function()
        require("nvchad.renamer").open()
      end,
      "LSP rename",
    },

    -- Диагностика и действия исправления от LSP.
    ["<leader>ca"] = {
      function()
        vim.lsp.buf.code_action()
      end,
      "LSP code action",
    },

    ["gr"] = {
      "<cmd>Telescope lsp_references<CR>",
      "LSP references",
    },

    ["<leader>lf"] = {
      function()
        vim.diagnostic.open_float { border = "rounded" }
      end,
      "Floating diagnostic",
    },

    ["[d"] = {
      function()
        vim.diagnostic.jump { count = -1, float = { border = "rounded" } }
      end,
      "Goto prev",
    },

    ["]d"] = {
      function()
        vim.diagnostic.jump { count = 1, float = { border = "rounded" } }
      end,
      "Goto next",
    },

    -- Управление рабочими папками для LSP-серверов.
    ["<leader>wa"] = {
      function()
        vim.lsp.buf.add_workspace_folder()
      end,
      "Add workspace folder",
    },

    ["<leader>wr"] = {
      function()
        vim.lsp.buf.remove_workspace_folder()
      end,
      "Remove workspace folder",
    },

    ["<leader>wl"] = {
      function()
        print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
      end,
      "List workspace folders",
    },
  },

  v = {
    ["<leader>ca"] = {
      function()
        vim.lsp.buf.code_action()
      end,
      "LSP code action",
    },
  },
}

M.nvimtree = {
  plugin = true,

  n = {
    -- Открытие и фокус файлового дерева.
    ["<C-n>"] = { "<cmd> NvimTreeToggle <CR>", "Toggle nvimtree" },
    ["<leader>e"] = { "<cmd> NvimTreeFocus <CR>", "Focus nvimtree" },
  },
}

M.telescope = {
  plugin = true,

  n = {
    -- Поиск файлов, текста, буферов и справки.
    ["<leader>ff"] = { "<cmd> Telescope find_files <CR>", "Find files" },
    ["<leader>fa"] = { "<cmd> Telescope find_files follow=true no_ignore=true hidden=true <CR>", "Find all" },
    ["<leader>fw"] = { "<cmd> Telescope live_grep <CR>", "Live grep" },
    ["<leader>fb"] = { "<cmd> Telescope buffers <CR>", "Find buffers" },
    ["<leader>fh"] = { "<cmd> Telescope help_tags <CR>", "Help page" },
    ["<leader>fo"] = { "<cmd> Telescope oldfiles <CR>", "Find oldfiles" },
    ["<leader>fz"] = { "<cmd> Telescope current_buffer_fuzzy_find <CR>", "Find in current buffer" },

    -- Поиск по Git.
    ["<leader>cm"] = { "<cmd> Telescope git_commits <CR>", "Git commits" },
    ["<leader>gt"] = { "<cmd> Telescope git_status <CR>", "Git status" },

    -- Выбор скрытого терминала.
    ["<leader>pt"] = { "<cmd> Telescope terms <CR>", "Pick hidden term" },

    -- Переключение тем NvChad.
    ["<leader>th"] = { "<cmd> Telescope themes <CR>", "Nvchad themes" },

    ["<leader>ma"] = { "<cmd> Telescope marks <CR>", "telescope bookmarks" },
  },
}

M.nvterm = {
  plugin = true,

  t = {
    -- Переключение терминалов из режима терминала.
    ["<A-i>"] = {
      function()
        toggle_terminal "float"
      end,
      "Toggle floating term",
    },

    ["<A-h>"] = {
      function()
        toggle_terminal "horizontal"
      end,
      "Toggle horizontal term",
    },

    ["<A-v>"] = {
      function()
        toggle_terminal "vertical"
      end,
      "Toggle vertical term",
    },
  },

  n = {
    -- Переключение терминалов из обычного режима.
    ["<A-i>"] = {
      function()
        toggle_terminal "float"
      end,
      "Toggle floating term",
    },

    ["<A-h>"] = {
      function()
        toggle_terminal "horizontal"
      end,
      "Toggle horizontal term",
    },

    ["<A-v>"] = {
      function()
        toggle_terminal "vertical"
      end,
      "Toggle vertical term",
    },

    -- Создание нового терминала.
    ["<leader>h"] = {
      function()
        new_terminal "horizontal"
      end,
      "New horizontal term",
    },

    ["<leader>v"] = {
      function()
        new_terminal "vertical"
      end,
      "New vertical term",
    },
  },
}

M.whichkey = {
  plugin = true,

  n = {
    ["<leader>wK"] = {
      function()
        vim.cmd "WhichKey"
      end,
      "Which-key all keymaps",
    },
    ["<leader>wk"] = {
      function()
        local input = vim.fn.input "WhichKey: "
        vim.cmd("WhichKey " .. input)
      end,
      "Which-key query lookup",
    },
  },
}

M.blankline = {
  plugin = true,

  n = {
    ["<leader>cc"] = {
      function()
        local ok, start = require("indent_blankline.utils").get_current_context(
          vim.g.indent_blankline_context_patterns,
          vim.g.indent_blankline_use_treesitter_scope
        )

        if ok then
          vim.api.nvim_win_set_cursor(vim.api.nvim_get_current_win(), { start, 0 })
          vim.cmd [[normal! _]]
        end
      end,

      "Jump to current context",
    },
  },
}

M.gitsigns = {
  plugin = true,

  n = {
    -- Переход по изменённым Git-фрагментам без поломки стандартной навигации в diff-режиме.
    ["]c"] = {
      function()
        if vim.wo.diff then
          return "]c"
        end
        vim.schedule(function()
          require("gitsigns").next_hunk()
        end)
        return "<Ignore>"
      end,
      "Jump to next hunk",
      opts = { expr = true },
    },

    ["[c"] = {
      function()
        if vim.wo.diff then
          return "[c"
        end
        vim.schedule(function()
          require("gitsigns").prev_hunk()
        end)
        return "<Ignore>"
      end,
      "Jump to prev hunk",
      opts = { expr = true },
    },

    -- Действия над текущим Git-фрагментом.
    ["<leader>rh"] = {
      function()
        require("gitsigns").reset_hunk()
      end,
      "Reset hunk",
    },

    ["<leader>ph"] = {
      function()
        require("gitsigns").preview_hunk()
      end,
      "Preview hunk",
    },

    ["<leader>gb"] = {
      function()
        package.loaded.gitsigns.blame_line()
      end,
      "Blame line",
    },

    ["<leader>td"] = {
      function()
        require("gitsigns").toggle_deleted()
      end,
      "Toggle deleted",
    },
  },
}

return M
