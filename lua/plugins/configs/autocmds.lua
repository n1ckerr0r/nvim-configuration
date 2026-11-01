local function format_with_lsp(name)
  vim.wait(1000, function()
    return vim.lsp.get_clients({ bufnr = 0, name = name })[1] ~= nil
  end, 50)

  vim.lsp.buf.format {
    async = false,
    timeout_ms = 5000,
    filter = function(client)
      return client.name == name
    end,
  }
end

local function organize_imports()
  local params = vim.lsp.util.make_range_params(0, "utf-8")
  params.context = { only = { "source.organizeImports" }, diagnostics = {} }

  local responses = vim.lsp.buf_request_sync(0, "textDocument/codeAction", params, 5000) or {}

  for client_id, response in pairs(responses) do
    local client = vim.lsp.get_client_by_id(client_id)
    for _, action in pairs(response.result or {}) do
      if action.edit then
        vim.lsp.util.apply_workspace_edit(action.edit, client and client.offset_encoding or "utf-8")
      end

      if action.command then
        vim.lsp.buf.execute_command(type(action.command) == "table" and action.command or action)
      end
    end
  end
end

local function format_with_null_ls()
  format_with_lsp "null-ls"
end

local diagnostics_quickfix_group = vim.api.nvim_create_augroup("diagnostics_quickfix_sync", { clear = true })

-- Если список diagnostics уже открыт, держим его синхронизированным с новыми сообщениями LSP/линтеров.
vim.api.nvim_create_autocmd("DiagnosticChanged", {
  group = diagnostics_quickfix_group,
  callback = function()
    vim.schedule(function()
      for _, win in ipairs(vim.fn.getwininfo()) do
        if win.quickfix == 1 and win.loclist == 0 then
          vim.diagnostic.setqflist({ open = false })
          return
        end
      end
    end)
  end,
})

-- Shell: форматирует через shfmt источник none-ls.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "sh", "bash", "zsh" },
  callback = function(args)
    vim.api.nvim_create_autocmd("BufWritePre", {
      buffer = args.buf,
      callback = format_with_null_ls,
    })
  end,
})

-- Go: при сохранении организует imports и форматирует код через gopls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.go",
  callback = function()
    organize_imports()
    format_with_lsp "gopls"
  end,
})

-- Python: форматирует через black/ruff источники none-ls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.py",
  callback = format_with_null_ls,
})

-- Kotlin: форматирует через ktlint источник none-ls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.kt", "*.kts" },
  callback = format_with_null_ls,
})

-- C/C++: форматирует через clang-format.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.c", "*.h", "*.cpp", "*.cc", "*.cxx", "*.hpp", "*.hh", "*.hxx" },
  callback = format_with_null_ls,
})

-- Lua: форматирует через stylua.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.lua",
  callback = format_with_null_ls,
})

-- Nix: форматирует через nixfmt источник none-ls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.nix",
  callback = format_with_null_ls,
})

-- SQL: форматирует через sqlfluff с postgres dialect по умолчанию.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.sql",
  callback = format_with_null_ls,
})

-- Java: при открытии файла запускает jdtls через отдельную настройку nvim-jdtls.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "java",
  callback = function()
    require("plugins.configs.java").start_or_attach()
  end,
})

-- LaTeX: форматирует файл перед сохранением.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.tex",
  callback = function()
    vim.lsp.buf.format { async = false }
  end,
})

-- Typst: форматирует файл перед сохранением через typstyle.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.typ",
  callback = format_with_null_ls,
})

-- Swift: форматирует через swift-format источник none-ls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.swift",
  callback = format_with_null_ls,
})

-- JavaScript и TypeScript: форматирует файл перед сохранением.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.js", "*.jsx", "*.ts", "*.tsx", "*.mjs", "*.cjs" },
  callback = format_with_null_ls,
})

-- HTML и CSS: форматирует файл перед сохранением через prettier источник none-ls.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.html", "*.htm", "*.css", "*.scss", "*.less" },
  callback = format_with_null_ls,
})

-- Java: перед сохранением организует imports и форматирует файл.
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.java",
  callback = function()
    local supports_code_action = vim.lsp.get_clients({ bufnr = 0, method = "textDocument/codeAction" })[1] ~= nil

    if supports_code_action then
      vim.lsp.buf.code_action {
        context = { only = { "source.organizeImports" } },
        apply = true,
      }
    end

    vim.lsp.buf.format { async = false }
  end,
})
