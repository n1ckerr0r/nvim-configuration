local M = {}

local utils = require "core.utils"
local cmp_lsp = require "cmp_nvim_lsp"

-- Файловые типы рабочих областей Go и Go-шаблонов нужны gopls, но не всегда есть в стандартной базе Neovim.
vim.filetype.add {
  extension = {
    gowork = "gowork",
    gotmpl = "gotmpl",
    kt = "kotlin",
    kts = "kotlin",
    swift = "swift",
    typ = "typst",
  },
  filename = {
    ["go.work"] = "gowork",
    ["go.work.sum"] = "gowork",
  },
}

-- Общая функция подключения: маппинги LSP и подсказки сигнатуры.
M.on_attach = function(client, bufnr)
  utils.load_mappings("lspconfig", { buffer = bufnr })

  if client.server_capabilities.signatureHelpProvider then
    require("nvchad.signature").setup(client)
  end
end

-- Семантическая подсветка отключена по умолчанию, чтобы тема NvChad выглядела предсказуемо.
M.on_init = function(client)
  client.server_capabilities.semanticTokensProvider = nil
end

-- Возможности клиента дополняются nvim-cmp, чтобы LSP отдавал сниппеты и расширенные пункты автодополнения.
M.capabilities = cmp_lsp.default_capabilities(vim.lsp.protocol.make_client_capabilities())
M.capabilities.textDocument.completion.completionItem = {
  documentationFormat = { "markdown", "plaintext" },
  snippetSupport = true,
  preselectSupport = true,
  insertReplaceSupport = true,
  labelDetailsSupport = true,
  deprecatedSupport = true,
  commitCharactersSupport = true,
  tagSupport = { valueSet = { 1 } },
  resolveSupport = {
    properties = {
      "documentation",
      "detail",
      "additionalTextEdits",
    },
  },
}

local function path_exists(path)
  return path and vim.uv.fs_stat(path) ~= nil
end

local function find_compile_commands_dir(root_dir, file_path)
  local start_dir = file_path ~= "" and vim.fs.dirname(file_path) or root_dir or vim.uv.cwd()
  local current_dir = start_dir
  local candidates = {
    "",
    "build",
    "Build",
    ".build",
    "out/build",
    "cmake-build-debug",
    "cmake-build-release",
    "build/debug",
    "build/release",
  }

  while current_dir do
    for _, candidate in ipairs(candidates) do
      local dir = candidate == "" and current_dir or vim.fs.joinpath(current_dir, candidate)
      if path_exists(vim.fs.joinpath(dir, "compile_commands.json")) then
        return dir
      end
    end

    local parent = vim.fs.dirname(current_dir)
    if not parent or parent == current_dir then
      break
    end
    current_dir = parent
  end

  return nil
end

local function clangd_root_dir(bufnr)
  local file_path = vim.api.nvim_buf_get_name(bufnr or 0)
  local start_dir = file_path ~= "" and vim.fs.dirname(file_path) or vim.uv.cwd()
  local root_markers = { ".clangd", "compile_commands.json", "compile_flags.txt", "CMakeLists.txt", "Makefile", ".git" }

  return vim.fs.root(start_dir, root_markers) or start_dir
end

local function clangd_cmd(dispatchers, config)
  local cmd = { "clangd", "--background-index", "--clang-tidy", "--completion-style=detailed" }
  local compile_commands_dir = find_compile_commands_dir(config.root_dir, vim.api.nvim_buf_get_name(0))

  if compile_commands_dir then
    table.insert(cmd, "--compile-commands-dir=" .. compile_commands_dir)
  end

  return vim.lsp.rpc.start(cmd, dispatchers, {
    cwd = config.root_dir,
    env = config.cmd_env,
    detached = config.detached,
  })
end

-- Все команды берутся из PATH, который собирается через nixos-config.
vim.lsp.config.lua_ls = {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = { ".luarc.json", ".luarc.jsonc", ".git", "lua" },
  on_attach = M.on_attach,
  on_init = M.on_init,
  capabilities = M.capabilities,
  settings = {
    Lua = {
      diagnostics = {
        globals = { "vim" },
      },
      workspace = {
        library = {
          [vim.fn.expand "$VIMRUNTIME/lua"] = true,
          [vim.fn.expand "$VIMRUNTIME/lua/vim/lsp"] = true,
          [vim.fn.stdpath "data" .. "/lazy/ui/nvchad_types"] = true,
          [vim.fn.stdpath "data" .. "/lazy/lazy.nvim/lua/lazy"] = true,
        },
        maxPreload = 100000,
        preloadFileSize = 10000,
      },
    },
  },
}

vim.lsp.enable "lua_ls"

vim.lsp.config.gopls = {
  cmd = { "gopls" },
  filetypes = { "go", "gomod", "gowork", "gotmpl" },
  root_markers = { "go.work", "go.mod", ".git" },

  on_attach = M.on_attach,
  capabilities = M.capabilities,

  settings = {
    gopls = {
      gofumpt = true,
      analyses = {
        unusedparams = true,
        shadow = true,
        unusedwrite = true,
      },
      staticcheck = true,
    },
  },
}

vim.lsp.enable "gopls"

vim.lsp.config.bashls = {
  cmd = { "bash-language-server", "start" },
  filetypes = { "sh", "bash" },
  root_markers = { ".git" },

  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "bashls"

vim.lsp.config.pyright = {
  cmd = { "pyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = { "pyproject.toml", "setup.py", "requirements.txt", "tox.ini", ".git" },

  on_attach = M.on_attach,
  capabilities = M.capabilities,
  settings = {
    python = {
      analysis = {
        autoImportCompletions = true,
        diagnosticMode = "workspace",
        typeCheckingMode = "basic",
      },
    },
  },
}

vim.lsp.enable "pyright"

vim.lsp.config.clangd = {
  cmd = clangd_cmd,
  filetypes = { "c", "cpp", "objc", "objcpp" },

  root_dir = clangd_root_dir,
  root_markers = { ".clangd", "compile_commands.json", "compile_flags.txt", "CMakeLists.txt", "Makefile", ".git" },

  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "clangd"

vim.lsp.config.kotlin_language_server = {
  cmd = { "kotlin-language-server" },
  filetypes = { "kotlin" },
  root_markers = {
    "gradlew",
    "settings.gradle",
    "settings.gradle.kts",
    "build.gradle",
    "build.gradle.kts",
    "mvnw",
    "pom.xml",
    ".git",
  },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
  init_options = {
    storagePath = vim.fn.stdpath "cache" .. "/kotlin-language-server",
  },
}

vim.lsp.enable "kotlin_language_server"

vim.lsp.config.sourcekit = {
  cmd = { "sourcekit-lsp" },
  filetypes = { "swift" },
  root_markers = {
    "Package.swift",
    "buildServer.json",
    ".git",
  },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "sourcekit"

vim.lsp.config.ts_ls = {
  cmd = { "typescript-language-server", "--stdio" },

  filetypes = {
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
  },

  root_markers = {
    "package.json",
    "tsconfig.json",
    "jsconfig.json",
    ".git",
  },

  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "ts_ls"

vim.lsp.config.html = {
  cmd = { "vscode-html-language-server", "--stdio" },
  filetypes = { "html", "templ" },
  root_markers = {
    "package.json",
    ".git",
  },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "html"

vim.lsp.config.cssls = {
  cmd = { "vscode-css-language-server", "--stdio" },
  filetypes = { "css", "scss", "less" },
  root_markers = {
    "package.json",
    ".git",
  },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
  settings = {
    css = {
      validate = true,
    },
    scss = {
      validate = true,
    },
    less = {
      validate = true,
    },
  },
}

vim.lsp.enable "cssls"

vim.lsp.config.nil_ls = {
  cmd = { "nil" },
  filetypes = { "nix" },
  root_markers = { "flake.nix", "default.nix", ".git" },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
  settings = {
    ["nil"] = {
      formatting = {
        command = { "nixfmt" },
      },
      nix = {
        flake = {
          autoArchive = true,
        },
      },
    },
  },
}

vim.lsp.enable "nil_ls"

vim.lsp.config.sqls = {
  cmd = { "sqls" },
  filetypes = { "sql", "mysql", "plsql" },
  root_markers = { ".sqls.yml", ".git" },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "sqls"

vim.lsp.config.texlab = {
  cmd = { "texlab" },
  filetypes = { "tex" },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
  settings = {
    texlab = {
      build = {
        executable = "latexmk",
        args = { "-pdf", "-interaction=nonstopmode", "-synctex=1", "%f" },
        onSave = true,
      },
      forwardSearch = {
        executable = "zathura",
        args = { "--synctex-forward", "%l:1:%f", "%p" },
      },
      chktex = {
        onOpenAndSave = true,
      },
      latexFormatter = "latexindent",
    },
  },
}

vim.lsp.enable "texlab"

vim.lsp.config.marksman = {
  cmd = { "marksman", "server" },
  filetypes = { "markdown", "markdown.mdx" },
  root_markers = { ".marksman.toml", ".git" },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
}

vim.lsp.enable "marksman"

vim.lsp.config.tinymist = {
  cmd = { "tinymist" },
  filetypes = { "typst" },
  root_markers = { "typst.toml", ".git" },
  on_attach = M.on_attach,
  capabilities = M.capabilities,
  settings = {
    tinymist = {
      formatterMode = "typstyle",
    },
  },
}

vim.lsp.enable "tinymist"

return M
