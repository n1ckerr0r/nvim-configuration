local M = {}

local function start_dir(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr or 0)

  if name ~= "" then
    return vim.fs.dirname(name)
  end

  return vim.uv.cwd()
end

local function find_root(bufnr, markers)
  local root = vim.fs.root(start_dir(bufnr), markers)
  return root or start_dir(bufnr) or vim.uv.cwd()
end

local function workspace_root(bufnr)
  return find_root(bufnr, { "go.work", "go.mod", ".git" })
end

local function module_root(bufnr)
  return find_root(bufnr, { "go.mod", ".git" })
end

local function run(command, cwd)
  require("nvterm.terminal").send("cd " .. vim.fn.shellescape(cwd) .. " && " .. command, "horizontal")
end

function M.build()
  run("go build ./...", workspace_root(0))
end

function M.test()
  run("go test ./...", workspace_root(0))
end

function M.test_package()
  run("go test .", start_dir(0))
end

function M.run()
  run("go run .", start_dir(0))
end

function M.lint()
  if vim.fn.executable("golangci-lint") == 0 then
    vim.notify("golangci-lint не найден в PATH", vim.log.levels.WARN)
    return
  end

  run("golangci-lint run", workspace_root(0))
end

function M.mod_tidy()
  run("go mod tidy", module_root(0))
end

function M.setup_buffer(bufnr)
  bufnr = bufnr or 0

  pcall(vim.cmd, "compiler go")
  vim.bo[bufnr].makeprg = "go build ./..."

  local commands = {
    GoBuild = { M.build, "Go: build all packages" },
    GoTest = { M.test, "Go: test all packages" },
    GoTestPackage = { M.test_package, "Go: test current package" },
    GoRun = { M.run, "Go: run current package" },
    GoLint = { M.lint, "Go: run golangci-lint" },
    GoModTidy = { M.mod_tidy, "Go: tidy current module" },
  }

  for name, command in pairs(commands) do
    vim.api.nvim_buf_create_user_command(bufnr, name, command[1], { desc = command[2] })
  end

  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
  end

  map("<leader>gob", M.build, "Go build")
  map("<leader>got", M.test, "Go test")
  map("<leader>gop", M.test_package, "Go test package")
  map("<leader>gor", M.run, "Go run")
  map("<leader>gol", M.lint, "Go lint")
  map("<leader>gom", M.mod_tidy, "Go mod tidy")
end

return M
