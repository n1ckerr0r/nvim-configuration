local null_ls = require "null-ls"
local h = require "null-ls.helpers"
local cmd_resolver = require "null-ls.helpers.command_resolver"
local methods = require "null-ls.methods"
local sources = {}

local DIAGNOSTICS = methods.internal.DIAGNOSTICS

local function builtin(kind, name)
  local ok, source = pcall(require, "null-ls.builtins." .. kind .. "." .. name)
  return ok and source or nil
end

local function add(source)
  if source then
    table.insert(sources, source)
  end
end

local function with(source, opts)
  return source and source.with(opts)
end

local function make_eslint_source()
  return h.make_builtin({
    name = "eslint",
    meta = {
      url = "https://eslint.org/",
      description = "Find and fix problems in your JavaScript code.",
    },
    method = DIAGNOSTICS,
    filetypes = {
      "javascript",
      "javascriptreact",
      "typescript",
      "typescriptreact",
    },
    generator_opts = {
      command = "eslint",
      args = { "--format", "json", "--stdin", "--stdin-filename", "$FILENAME" },
      to_stdin = true,
      format = "json_raw",
      from_stderr = true,
      dynamic_command = cmd_resolver.from_node_modules(),
      check_exit_code = function(code)
        return code <= 1
      end,
      on_output = function(params)
        local report = params.output and params.output[1]
        local messages = report and report.messages or {}
        local diagnostics = {}

        for _, message in ipairs(messages) do
          table.insert(diagnostics, {
            row = message.line,
            col = math.max((message.column or 1) - 1, 0),
            end_row = message.endLine,
            end_col = message.endColumn and math.max(message.endColumn - 1, 0) or nil,
            code = message.ruleId,
            severity = (message.severity == 2) and 1 or 2,
            source = "eslint",
            message = message.message,
          })
        end

        return diagnostics
      end,
    },
    factory = h.generator_factory,
  })
end

local function make_htmlhint_source()
  return h.make_builtin({
    name = "htmlhint",
    meta = {
      url = "https://htmlhint.com/",
      description = "HTMLHint is a static code analysis tool for HTML.",
    },
    method = DIAGNOSTICS,
    filetypes = { "html" },
    generator_opts = {
      command = "htmlhint",
      args = { "--format", "json", "$FILENAME" },
      format = "json_raw",
      from_stderr = true,
      to_temp_file = true,
      dynamic_command = cmd_resolver.from_node_modules(),
      check_exit_code = function(code)
        return code <= 1
      end,
      on_output = function(params)
        local report = params.output and params.output[1]
        local messages = report and report.messages or {}
        local diagnostics = {}

        for _, message in ipairs(messages) do
          table.insert(diagnostics, {
            row = message.line,
            col = math.max((message.col or 1) - 1, 0),
            code = message.rule and message.rule.id or nil,
            severity = message.type == "error" and 1 or 2,
            source = "htmlhint",
            message = message.message,
          })
        end

        return diagnostics
      end,
    },
    factory = h.generator_factory,
  })
end

-- Некоторые builtins вынесены из none-ls в отдельные пакеты. Пропускаем отсутствующие источники без ошибки.
add(builtin("diagnostics", "shellcheck"))
add(builtin("formatting", "shfmt"))

add(with(builtin("formatting", "prettier"), {
  extra_args = { "--prose-wrap", "preserve" },
  filetypes = {
    "css",
    "graphql",
    "html",
    "javascript",
    "javascriptreact",
    "json",
    "jsonc",
    "less",
    "scss",
    "typescript",
    "typescriptreact",
    "vue",
    "yaml",
  },
}))
add(make_eslint_source())
add(make_htmlhint_source())
add(with(builtin("diagnostics", "stylelint"), {
  filetypes = { "css", "scss", "less" },
}))

add(builtin("diagnostics", "golangci_lint"))

add(with(builtin("formatting", "ktlint"), {
  filetypes = { "kotlin" },
}))
add(with(builtin("diagnostics", "ktlint"), {
  filetypes = { "kotlin" },
}))

add(with(builtin("formatting", "black"), {
  filetypes = { "python" },
}))

add(with(builtin("diagnostics", "ruff"), {
  filetypes = { "python" },
}))

add(builtin("formatting", "clang_format"))
add(builtin("diagnostics", "cppcheck"))

add(with(builtin("formatting", "stylua"), {
  filetypes = { "lua" },
}))

add(with(builtin("formatting", "nixfmt"), {
  command = "nixfmt",
  filetypes = { "nix" },
}))

add(with(builtin("diagnostics", "statix"), {
  filetypes = { "nix" },
}))

add(with(builtin("diagnostics", "deadnix"), {
  filetypes = { "nix" },
}))

add(with(builtin("formatting", "sqlfluff"), {
  extra_args = { "--dialect", "postgres" },
  filetypes = { "sql" },
}))

add(with(builtin("diagnostics", "sqlfluff"), {
  extra_args = { "--dialect", "postgres" },
  filetypes = { "sql" },
}))

add(with(builtin("formatting", "google_java_format"), {
  command = "google-java-format",
}))

add(with(builtin("formatting", "latexindent"), {
  extra_args = { "--local", "./.latexindent.yaml" },
}))

add(with(builtin("formatting", "typstyle"), {
  filetypes = { "typst" },
}))

add(with(builtin("formatting", "swift_format"), {
  filetypes = { "swift" },
}))
add(with(builtin("diagnostics", "swiftlint"), {
  filetypes = { "swift" },
}))

null_ls.setup {
  debug = true,

  -- Все команды берутся из системного PATH, который собирается через nixos-config.
  sources = sources,
}
