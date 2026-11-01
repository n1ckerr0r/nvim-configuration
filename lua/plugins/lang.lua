-- Language, code intelligence and debugging plugins.
-- LSP, completion, Treesitter, formatters, debuggers and filetype tools live here.

return {

  -- Treesitter даёт подсветку и разбор кода через AST.
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    branch = "master",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TSInstall", "TSBufEnable", "TSBufDisable", "TSModuleInfo" },
    opts = function()
      return require "plugins.configs.treesitter"
    end,
    config = function(_, opts)
      -- Ошибки Treesitter должны быть видны сразу, иначе подсветка ломается молча.
      dofile(vim.g.base46_cache .. "syntax")
      require("core.highlights").apply()
      require("nvim-treesitter.configs").setup(opts)
    end,
  },

  -- Показывает изменения Git прямо в колонке знаков.
  {
    "lewis6991/gitsigns.nvim",
    event = "User FilePost",
    opts = function()
      return require("plugins.configs.others").gitsigns
    end,
    config = function(_, opts)
      dofile(vim.g.base46_cache .. "git")
      require("gitsigns").setup(opts)
    end,
  },

  -- Подключает LSP-клиенты; сами бинарники ставятся через nixos-config.
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    config = function()
      require "plugins.configs.lspconfig"
    end,
  },

  -- Автодополнение, сниппеты и интеграция completion с LSP.
  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
      {
        -- Сниппеты в формате LuaSnip и VSCode.
        "L3MON4D3/LuaSnip",
        dependencies = "rafamadriz/friendly-snippets",
        opts = { history = true, updateevents = "TextChanged,TextChangedI" },
        config = function(_, opts)
          require("plugins.configs.others").luasnip(opts)
        end,
      },

      -- Автозакрытие парных символов и скобок.
      {
        "windwp/nvim-autopairs",
        opts = {
          fast_wrap = {},
          disable_filetype = { "TelescopePrompt", "vim" },
        },
        config = function(_, opts)
          local npairs = require "nvim-autopairs"
          local Rule = require "nvim-autopairs.rule"

          npairs.setup(opts)
          npairs.add_rules {
            Rule("then", "fi", { "sh", "bash", "zsh" }):end_wise(function(pair_opts)
              return pair_opts.line:match "^%s*if%s" ~= nil
            end),
            Rule("do", "done", { "sh", "bash", "zsh" }):end_wise(function(pair_opts)
              local line = pair_opts.line
              return line:match "^%s*for%s" ~= nil
                or line:match "^%s*while%s" ~= nil
                or line:match "^%s*until%s" ~= nil
                or line:match "^%s*select%s" ~= nil
            end),
            Rule("in", "esac", { "sh", "bash", "zsh" }):end_wise(function(pair_opts)
              return pair_opts.line:match "^%s*case%s" ~= nil
            end),
          }

          local cmp_autopairs = require "nvim-autopairs.completion.cmp"
          require("cmp").event:on("confirm_done", cmp_autopairs.on_confirm_done())
        end,
      },

      {
        "saadparwaiz1/cmp_luasnip",
        "hrsh7th/cmp-nvim-lua",
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",

        "kristijanhusak/vim-dadbod-completion",
      },
    },
    opts = function()
      return require "plugins.configs.cmp"
    end,
    config = function(_, opts)
      require("cmp").setup(opts)
    end,
  },
  -- Форматтеры и линтеры как LSP-источники через none-ls.
  {
    "nvimtools/none-ls.nvim",
    lazy = false,
    config = function()
      require("plugins.configs.null-ls")
    end,
  },

  -- Debug Adapter Protocol: точки останова, пошаговый запуск и UI дебага.
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "leoluz/nvim-dap-go",
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
    },
    keys = {
      {
        "<F5>",
        function()
          require("dap").continue()
        end,
        desc = "Дебаг: старт/продолжить",
      },
      {
        "<F10>",
        function()
          require("dap").step_over()
        end,
        desc = "Дебаг: шаг с обходом",
      },
      {
        "<F11>",
        function()
          require("dap").step_into()
        end,
        desc = "Дебаг: шаг внутрь",
      },
      {
        "<F12>",
        function()
          require("dap").step_out()
        end,
        desc = "Дебаг: шаг наружу",
      },
      {
        "<leader>db",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Дебаг: точка останова",
      },
      {
        "<leader>dB",
        function()
          require("dap").set_breakpoint(vim.fn.input "Условие точки останова: ")
        end,
        desc = "Дебаг: условная точка",
      },
      {
        "<leader>du",
        function()
          require("dapui").toggle()
        end,
        desc = "Дебаг: интерфейс",
      },
      {
        "<leader>dt",
        function()
          require("dap").terminate()
        end,
        desc = "Дебаг: завершить",
      },
      {
        "<leader>dr",
        function()
          require("dap").repl.open()
        end,
        desc = "Дебаг: REPL",
      },
      {
        "<leader>dR",
        function()
          require("dap").run_last()
        end,
        desc = "Дебаг: повторить",
      },
      {
        "<leader>dl",
        function()
          local ok, osv = pcall(require, "osv")
          if ok then
            osv.launch({ port = 8086 })
          else
            vim.notify("OSV недоступен: сделай rebuild nixconf и перезапусти Neovim", vim.log.levels.WARN)
          end
        end,
        ft = "lua",
        desc = "Дебаг: Lua OSV server",
      },
      {
        "<leader>dg",
        function()
          require("dap-go").debug_test()
        end,
        ft = "go",
        desc = "Дебаг: Go-тест",
      },
      {
        "<leader>dG",
        function()
          require("dap-go").debug_last_test()
        end,
        ft = "go",
        desc = "Дебаг: повторить Go-тест",
      },
    },
    config = function()
      require "plugins.configs.dap"
    end,
  },

  -- Отдельная интеграция Java LSP, потому что jdtls требует workspace-директорию.
  {
    "mfussenegger/nvim-jdtls",
    ft = { "java" },
  },
  -- Красивый предпросмотр Markdown прямо в буфере.
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    init = function()
      -- Локальный query override убирает падающий #set-lang-from-info-string! на Neovim 0.12.
      local markdown_injections = vim.fn.stdpath("config") .. "/queries/markdown/injections.scm"
      if vim.uv.fs_stat(markdown_injections) then
        local lines = vim.fn.readfile(markdown_injections)
        vim.treesitter.query.set("markdown", "injections", table.concat(lines, "\n"))
      end
    end,
    opts = {
      nested = false,
    },
  },

  -- Preview PlantUML диаграмм в браузере с автообновлением при сохранении.
  {
    "aklt/plantuml-syntax",
    ft = { "plantuml" },
  },
  {
    "tyru/open-browser.vim",
    ft = { "plantuml" },
  },
  {
    "weirongxu/plantuml-previewer.vim",
    ft = { "plantuml" },
    dependencies = {
      "aklt/plantuml-syntax",
      "tyru/open-browser.vim",
    },
    init = function()
      vim.g["plantuml_previewer#save_format"] = "svg"
    end,
  },
  -- Более стабильная подсветка и навигация по CSV прямо при открытии файла.
  {
    "mechatroner/rainbow_csv",
    lazy = false,
  },

  -- LaTeX-команды, компиляция и интеграция с просмотрщиком PDF.
  {
    "lervag/vimtex",
    ft = "tex",
    config = function()
      vim.g.vimtex_view_method = "zathura"
      vim.g.vimtex_compiler_method = "latexmk"
    end,
  },
}
