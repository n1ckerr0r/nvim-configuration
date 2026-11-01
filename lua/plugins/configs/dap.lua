local dap = require "dap"
local dapui = require "dapui"

local function first_existing(paths)
  for _, path in ipairs(paths) do
    if path and path ~= "" and vim.uv.fs_stat(path) then
      return path
    end
  end

  return nil
end

local function split_args(input)
  local args = {}

  for arg in string.gmatch(input or "", "%S+") do
    table.insert(args, arg)
  end

  return args
end

local function prompt_args()
  return split_args(vim.fn.input "Args: ")
end

local function prompt_program(default)
  return vim.fn.input("Executable: ", default or (vim.fn.getcwd() .. "/"), "file")
end

local osv_plugin = vim.env.NVIM_OSV_PLUGIN or "/run/current-system/sw/share/nvim/site/pack/nix/start/one-small-step-for-vimkind"
if vim.uv.fs_stat(osv_plugin) then
  vim.opt.runtimepath:append(osv_plugin)
end

-- Знаки в колонке слева показывают точки останова и текущую строку выполнения.
vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticSignError", linehl = "", numhl = "" })
vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticSignWarn", linehl = "", numhl = "" })
vim.fn.sign_define("DapLogPoint", { text = "◆", texthl = "DiagnosticSignInfo", linehl = "", numhl = "" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticSignHint", linehl = "Visual", numhl = "" })

-- Inline-подсказки показывают значения переменных рядом с кодом во время дебага.
require("nvim-dap-virtual-text").setup({
  commented = true,
})

-- Панели DAP показывают стек вызовов, переменные, watches и REPL.
dapui.setup()

-- Go-дебаг работает через delve из PATH, который устанавливается через nixos-config.
local dlv_path = vim.fn.exepath("dlv")

if dlv_path == "" then
  dlv_path = "dlv"
  vim.schedule(function()
    vim.notify("Go-дебаггеру нужен dlv в PATH", vim.log.levels.WARN)
  end)
end

require("dap-go").setup({
  delve = {
    path = dlv_path,
    initialize_timeout_sec = 20,
  },
})

-- Python: debugpy ставится через nixconf в системный python.
dap.adapters.python = {
  type = "executable",
  command = "python",
  args = { "-m", "debugpy.adapter" },
}

dap.configurations.python = {
  {
    type = "python",
    request = "launch",
    name = "Python: current file",
    program = "${file}",
    pythonPath = "python",
    console = "integratedTerminal",
  },
  {
    type = "python",
    request = "launch",
    name = "Python: pytest current file",
    module = "pytest",
    args = { "${file}" },
    pythonPath = "python",
    console = "integratedTerminal",
  },
  {
    type = "python",
    request = "attach",
    name = "Python: attach 127.0.0.1:5678",
    connect = {
      host = "127.0.0.1",
      port = 5678,
    },
  },
}

-- C/C++: codelldb приходит из Nix VSCode extension.
local codelldb_path = first_existing({
  vim.env.NVIM_CODELLDB,
  vim.fn.exepath("codelldb"),
  "/run/current-system/sw/share/vscode/extensions/vadimcn.vscode-lldb/adapter/codelldb",
  vim.fn.glob("/nix/store/*vscode-extension-vadimcn-vscode-lldb*/share/vscode/extensions/vadimcn.vscode-lldb/adapter/codelldb", false, true)[1],
})

if codelldb_path then
  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = {
      command = codelldb_path,
      args = { "--port", "${port}" },
    },
  }

  local native_configs = {
    {
      name = "Launch executable",
      type = "codelldb",
      request = "launch",
      program = function()
        return prompt_program(vim.fn.getcwd() .. "/build/")
      end,
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      args = prompt_args,
    },
    {
      name = "Attach process",
      type = "codelldb",
      request = "attach",
      pid = require("dap.utils").pick_process,
      cwd = "${workspaceFolder}",
    },
  }

  dap.configurations.c = native_configs
  dap.configurations.cpp = native_configs
else
  vim.schedule(function()
    vim.notify("codelldb не найден; сделай rebuild nixconf", vim.log.levels.WARN)
  end)
end

local lldb_dap = first_existing({
  vim.fn.exepath("lldb-dap"),
  "/run/current-system/sw/bin/lldb-dap",
})

if lldb_dap then
  dap.adapters.lldb = {
    type = "executable",
    command = lldb_dap,
    name = "lldb",
  }

  dap.configurations.swift = {
    {
      name = "Swift: launch executable",
      type = "lldb",
      request = "launch",
      program = function()
        return prompt_program(vim.fn.getcwd() .. "/.build/debug/")
      end,
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      args = prompt_args,
    },
  }
end

-- JavaScript/TypeScript: vscode-js-debug из nixconf.
local js_debug = first_existing({
  vim.env.NVIM_JS_DEBUG,
  vim.fn.exepath("js-debug"),
  "/run/current-system/sw/bin/js-debug",
})

dap.adapters["pwa-node"] = {
  type = "server",
  host = "127.0.0.1",
  port = "${port}",
  executable = {
    command = js_debug or "js-debug",
    args = { "${port}" },
  },
}

local js_configs = {
  {
    type = "pwa-node",
    request = "launch",
    name = "Node: current file",
    program = "${file}",
    cwd = "${workspaceFolder}",
    runtimeExecutable = "node",
    console = "integratedTerminal",
    sourceMaps = true,
  },
  {
    type = "pwa-node",
    request = "launch",
    name = "TSX: current file",
    program = "${file}",
    cwd = "${workspaceFolder}",
    runtimeExecutable = "tsx",
    console = "integratedTerminal",
    sourceMaps = true,
  },
  {
    type = "pwa-node",
    request = "attach",
    name = "Node: attach 127.0.0.1:9229",
    address = "127.0.0.1",
    port = 9229,
    cwd = "${workspaceFolder}",
    sourceMaps = true,
  },
}

dap.configurations.javascript = js_configs
dap.configurations.javascriptreact = js_configs
dap.configurations.typescript = js_configs
dap.configurations.typescriptreact = js_configs

-- Lua: OSV debug server запускается в debuggee Neovim, DAP-клиент подключается к нему.
dap.adapters.nlua = function(callback, config)
  callback({
    type = "server",
    host = config.host or "127.0.0.1",
    port = config.port or 8086,
  })
end

dap.configurations.lua = {
  {
    type = "nlua",
    request = "attach",
    name = "Lua: attach to running Neovim",
    host = "127.0.0.1",
    port = 8086,
  },
}

-- UI открывается при старте дебага и закрывается после завершения сессии.
dap.listeners.after.event_initialized["dapui_config"] = function()
  dapui.open()
end

dap.listeners.before.event_terminated["dapui_config"] = function()
  dapui.close()
end

dap.listeners.before.event_exited["dapui_config"] = function()
  dapui.close()
end
