local M = {}

local function bufname(bufnr)
  return vim.api.nvim_buf_get_name(bufnr or 0)
end

local function start_dir(bufnr)
  local name = bufname(bufnr)

  if name ~= "" then
    return vim.fs.dirname(name)
  end

  return vim.uv.cwd()
end

local function root(bufnr, markers)
  return vim.fs.root(start_dir(bufnr), markers) or start_dir(bufnr) or vim.uv.cwd()
end

local function exists(path)
  return path and vim.uv.fs_stat(path) ~= nil
end

local function has(root_dir, name)
  return exists(vim.fs.joinpath(root_dir, name))
end

local function q(value)
  return vim.fn.shellescape(value)
end

local function run(command, cwd)
  require("nvterm.terminal").send("cd " .. q(cwd) .. " && " .. command, "horizontal")
end

local function current_file()
  return bufname(0)
end

local function format()
  vim.lsp.buf.format({ async = true, timeout_ms = 5000 })
end

local function command(bufnr, name, fn, desc)
  vim.api.nvim_buf_create_user_command(bufnr, name, fn, { desc = desc, force = true })
end

local function map(bufnr, lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
end

local function binary_name()
  return vim.fn.fnamemodify(current_file(), ":t:r")
end

local function project_build_command(root_dir)
  if has(root_dir, "CMakeLists.txt") then
    return "cmake -S . -B build && cmake --build build"
  end

  if has(root_dir, "Makefile") or has(root_dir, "makefile") then
    return "make"
  end

  return nil
end

local function project_test_command(root_dir)
  if has(root_dir, "CMakeLists.txt") then
    return "ctest --test-dir build --output-on-failure"
  end

  if has(root_dir, "Makefile") or has(root_dir, "makefile") then
    return "make test"
  end

  return nil
end

local function setup_c_family(bufnr, opts)
  local markers = { "compile_commands.json", "compile_flags.txt", "CMakeLists.txt", "Makefile", ".git" }
  local lang_root = root(bufnr, markers)

  local function compile_current()
    local out = vim.fs.joinpath(start_dir(bufnr), "build", binary_name())
    local compiler = opts.compiler
    local std = opts.std and (" " .. opts.std) or ""
    run("mkdir -p build && " .. compiler .. std .. " -g -O0 -Wall -Wextra " .. q(current_file()) .. " -o " .. q(out), start_dir(bufnr))
  end

  local function build()
    local cmd = project_build_command(lang_root)

    if cmd then
      run(cmd, lang_root)
    else
      compile_current()
    end
  end

  local function run_current()
    local cmd = project_build_command(lang_root)

    if cmd then
      local program = vim.fn.input(opts.name .. " executable: ", vim.fs.joinpath(lang_root, "build") .. "/", "file")
      if program ~= "" then
        run(q(program), lang_root)
      end
      return
    end

    local out = vim.fs.joinpath(start_dir(bufnr), "build", binary_name())
    local compiler = opts.compiler
    local std = opts.std and (" " .. opts.std) or ""
    run("mkdir -p build && " .. compiler .. std .. " -g -O0 -Wall -Wextra " .. q(current_file()) .. " -o " .. q(out) .. " && " .. q(out), start_dir(bufnr))
  end

  local function test()
    local cmd = project_test_command(lang_root)

    if cmd then
      run(cmd, lang_root)
    else
      vim.notify(opts.name .. ": test command is available for CMake or Make projects", vim.log.levels.INFO)
    end
  end

  local function lint()
    run("cppcheck --enable=warning,style,performance,portability --inline-suppr " .. q(current_file()), lang_root)
  end

  command(bufnr, opts.prefix .. "Build", build, opts.name .. ": build")
  command(bufnr, opts.prefix .. "Run", run_current, opts.name .. ": run")
  command(bufnr, opts.prefix .. "Test", test, opts.name .. ": test")
  command(bufnr, opts.prefix .. "Lint", lint, opts.name .. ": lint")
  command(bufnr, opts.prefix .. "Format", format, opts.name .. ": format")

  map(bufnr, opts.leader .. "b", build, opts.name .. " build")
  map(bufnr, opts.leader .. "r", run_current, opts.name .. " run")
  map(bufnr, opts.leader .. "t", test, opts.name .. " test")
  map(bufnr, opts.leader .. "l", lint, opts.name .. " lint")
  map(bufnr, opts.leader .. "f", format, opts.name .. " format")
end

function M.setup_python(bufnr)
  bufnr = bufnr or 0
  local py_root = root(bufnr, { "pyproject.toml", "setup.py", "requirements.txt", "tox.ini", ".git" })

  local function build()
    if has(py_root, "pyproject.toml") then
      run("python -m build", py_root)
    else
      run("python -m compileall .", py_root)
    end
  end

  command(bufnr, "PythonBuild", build, "Python: build package or byte-compile")
  command(bufnr, "PythonRun", function()
    run("python " .. q(current_file()), py_root)
  end, "Python: run current file")
  command(bufnr, "PythonTest", function()
    run("pytest", py_root)
  end, "Python: pytest")
  command(bufnr, "PythonLint", function()
    run("ruff check .", py_root)
  end, "Python: ruff")
  command(bufnr, "PythonTypecheck", function()
    run("mypy .", py_root)
  end, "Python: mypy")
  command(bufnr, "PythonFormat", format, "Python: format")

  map(bufnr, "<leader>pyb", build, "Python build")
  map(bufnr, "<leader>pyr", function()
    run("python " .. q(current_file()), py_root)
  end, "Python run")
  map(bufnr, "<leader>pyt", function()
    run("pytest", py_root)
  end, "Python test")
  map(bufnr, "<leader>pyl", function()
    run("ruff check .", py_root)
  end, "Python lint")
  map(bufnr, "<leader>pyc", function()
    run("mypy .", py_root)
  end, "Python typecheck")
  map(bufnr, "<leader>pyf", format, "Python format")
end

function M.setup_plantuml(bufnr)
  bufnr = bufnr or 0

  vim.bo[bufnr].commentstring = "' %s"
  vim.b[bufnr].undo_ftplugin = "setlocal commentstring<"

  command(bufnr, "PlantumlPreview", function()
    vim.cmd "PlantumlOpen"
  end, "PlantUML: open browser preview")
  command(bufnr, "PlantumlPreviewStart", function()
    vim.cmd "PlantumlStart"
  end, "PlantUML: start preview server")
  command(bufnr, "PlantumlPreviewStop", function()
    vim.cmd "PlantumlStop"
  end, "PlantUML: stop preview server")

  map(bufnr, "<leader>puo", function()
    vim.cmd "PlantumlOpen"
  end, "PlantUML open preview")
  map(bufnr, "<leader>pus", function()
    vim.cmd "PlantumlStart"
  end, "PlantUML start preview")
  map(bufnr, "<leader>pux", function()
    vim.cmd "PlantumlStop"
  end, "PlantUML stop preview")
end

function M.setup_c(bufnr)
  setup_c_family(bufnr or 0, {
    name = "C",
    prefix = "C",
    leader = "<leader>c",
    compiler = "cc",
  })
end

function M.setup_cpp(bufnr)
  setup_c_family(bufnr or 0, {
    name = "C++",
    prefix = "Cpp",
    leader = "<leader>cp",
    compiler = "c++",
    std = "-std=c++20",
  })
end

function M.setup_java(bufnr)
  bufnr = bufnr or 0
  local java_root = root(bufnr, {
    "mvnw",
    "gradlew",
    "pom.xml",
    "build.gradle",
    "build.gradle.kts",
    "settings.gradle",
    "settings.gradle.kts",
    ".git",
  })

  local function java_cmd(kind)
    if has(java_root, "gradlew") then
      return "./gradlew " .. kind.gradle
    end

    if has(java_root, "build.gradle") or has(java_root, "build.gradle.kts") then
      return "gradle " .. kind.gradle
    end

    if has(java_root, "mvnw") then
      return "./mvnw " .. kind.maven
    end

    if has(java_root, "pom.xml") then
      return "mvn " .. kind.maven
    end

    return kind.single
  end

  command(bufnr, "JavaBuild", function()
    run(java_cmd({ gradle = "build", maven = "package", single = "javac " .. q(current_file()) }), java_root)
  end, "Java: build")
  command(bufnr, "JavaRun", function()
    run("java " .. q(current_file()), java_root)
  end, "Java: run current source file")
  command(bufnr, "JavaTest", function()
    run(java_cmd({ gradle = "test", maven = "test", single = "java " .. q(current_file()) }), java_root)
  end, "Java: test")
  command(bufnr, "JavaLint", function()
    run(java_cmd({ gradle = "check", maven = "verify", single = "javac -Xlint:all " .. q(current_file()) }), java_root)
  end, "Java: lint/check")
  command(bufnr, "JavaFormat", format, "Java: format")
  command(bufnr, "JavaDebugTest", function()
    local ok, jdtls = pcall(require, "jdtls")
    if ok then
      jdtls.test_nearest_method()
    end
  end, "Java: debug nearest test")

  map(bufnr, "<leader>jb", function()
    run(java_cmd({ gradle = "build", maven = "package", single = "javac " .. q(current_file()) }), java_root)
  end, "Java build")
  map(bufnr, "<leader>jr", function()
    run("java " .. q(current_file()), java_root)
  end, "Java run")
  map(bufnr, "<leader>jt", function()
    run(java_cmd({ gradle = "test", maven = "test", single = "java " .. q(current_file()) }), java_root)
  end, "Java test")
  map(bufnr, "<leader>jl", function()
    run(java_cmd({ gradle = "check", maven = "verify", single = "javac -Xlint:all " .. q(current_file()) }), java_root)
  end, "Java lint")
  map(bufnr, "<leader>jf", format, "Java format")
  map(bufnr, "<leader>jd", function()
    vim.cmd "JavaDebugTest"
  end, "Java debug test")
end

function M.setup_kotlin(bufnr)
  bufnr = bufnr or 0
  local kotlin_root = root(bufnr, {
    "gradlew",
    "settings.gradle",
    "settings.gradle.kts",
    "build.gradle",
    "build.gradle.kts",
    "mvnw",
    "pom.xml",
    ".git",
  })

  local function kotlin_cmd(kind)
    if has(kotlin_root, "gradlew") then
      return "./gradlew " .. kind.gradle
    end

    if has(kotlin_root, "build.gradle") or has(kotlin_root, "build.gradle.kts") then
      return "gradle " .. kind.gradle
    end

    if has(kotlin_root, "mvnw") then
      return "./mvnw " .. kind.maven
    end

    if has(kotlin_root, "pom.xml") then
      return "mvn " .. kind.maven
    end

    return kind.single
  end

  local function has_gradle_project()
    return has(kotlin_root, "gradlew") or has(kotlin_root, "build.gradle") or has(kotlin_root, "build.gradle.kts")
  end

  local function has_maven_project()
    return has(kotlin_root, "mvnw") or has(kotlin_root, "pom.xml")
  end

  local function run_current()
    if vim.endswith(current_file(), ".kts") then
      run("kotlinc -script " .. q(current_file()), kotlin_root)
      return
    end

    if has_gradle_project() then
      run(kotlin_cmd({ gradle = "run", maven = "exec:java", single = "" }), kotlin_root)
      return
    end

    local out = vim.fs.joinpath(start_dir(bufnr), "build", binary_name() .. ".jar")
    run("mkdir -p build && kotlinc " .. q(current_file()) .. " -include-runtime -d " .. q(out) .. " && java -jar " .. q(out), start_dir(bufnr))
  end

  command(bufnr, "KotlinBuild", function()
    run(kotlin_cmd({ gradle = "build", maven = "package", single = "kotlinc " .. q(current_file()) }), kotlin_root)
  end, "Kotlin: build")
  command(bufnr, "KotlinRun", run_current, "Kotlin: run")
  command(bufnr, "KotlinTest", function()
    run(kotlin_cmd({ gradle = "test", maven = "test", single = "kotlinc " .. q(current_file()) }), kotlin_root)
  end, "Kotlin: test")
  command(bufnr, "KotlinLint", function()
    if has_gradle_project() then
      run(kotlin_cmd({ gradle = "ktlintCheck detekt", maven = "verify", single = "" }), kotlin_root)
      return
    end

    if has_maven_project() then
      run(kotlin_cmd({ gradle = "", maven = "verify", single = "" }), kotlin_root)
      return
    end

    run("ktlint " .. q(current_file()), kotlin_root)
  end, "Kotlin: detekt + ktlint")
  command(bufnr, "KotlinFormat", format, "Kotlin: format")

  map(bufnr, "<leader>kob", function()
    vim.cmd "KotlinBuild"
  end, "Kotlin build")
  map(bufnr, "<leader>kor", function()
    vim.cmd "KotlinRun"
  end, "Kotlin run")
  map(bufnr, "<leader>kot", function()
    vim.cmd "KotlinTest"
  end, "Kotlin test")
  map(bufnr, "<leader>kol", function()
    vim.cmd "KotlinLint"
  end, "Kotlin lint")
  map(bufnr, "<leader>kof", format, "Kotlin format")
end

function M.setup_lua(bufnr)
  bufnr = bufnr or 0
  local lua_root = root(bufnr, { ".luarc.json", ".stylua.toml", "lua", ".git" })

  command(bufnr, "LuaRun", function()
    run("lua " .. q(current_file()), lua_root)
  end, "Lua: run current file")
  command(bufnr, "LuaTest", function()
    run("busted", lua_root)
  end, "Lua: busted")
  command(bufnr, "LuaLint", function()
    run("luacheck .", lua_root)
  end, "Lua: luacheck")
  command(bufnr, "LuaFormat", format, "Lua: format")
  command(bufnr, "LuaDebugServer", function()
    local ok, osv = pcall(require, "osv")
    if not ok then
      vim.notify("one-small-step-for-vimkind is not available; rebuild nixconf and restart Neovim", vim.log.levels.WARN)
      return
    end
    osv.launch({ port = 8086 })
  end, "Lua: start OSV debug server")

  map(bufnr, "<leader>lur", function()
    run("lua " .. q(current_file()), lua_root)
  end, "Lua run")
  map(bufnr, "<leader>lut", function()
    run("busted", lua_root)
  end, "Lua test")
  map(bufnr, "<leader>lul", function()
    run("luacheck .", lua_root)
  end, "Lua lint")
  map(bufnr, "<leader>luf", format, "Lua format")
  map(bufnr, "<leader>lud", function()
    vim.cmd "LuaDebugServer"
  end, "Lua debug server")
end

function M.setup_nix(bufnr)
  bufnr = bufnr or 0
  local nix_root = root(bufnr, { "flake.nix", "default.nix", ".git" })

  command(bufnr, "NixBuild", function()
    run(has(nix_root, "flake.nix") and "nix build" or "nix-build", nix_root)
  end, "Nix: build")
  command(bufnr, "NixCheck", function()
    run(has(nix_root, "flake.nix") and "nix flake check" or "nix-instantiate --parse " .. q(current_file()), nix_root)
  end, "Nix: check")
  command(bufnr, "NixLint", function()
    run("statix check . && deadnix .", nix_root)
  end, "Nix: lint")
  command(bufnr, "NixFormat", format, "Nix: format")
  command(bufnr, "NixRepl", function()
    run("nix repl", nix_root)
  end, "Nix: repl")

  map(bufnr, "<leader>nxb", function()
    vim.cmd "NixBuild"
  end, "Nix build")
  map(bufnr, "<leader>nxc", function()
    vim.cmd "NixCheck"
  end, "Nix check")
  map(bufnr, "<leader>nxl", function()
    vim.cmd "NixLint"
  end, "Nix lint")
  map(bufnr, "<leader>nxf", format, "Nix format")
  map(bufnr, "<leader>nxr", function()
    vim.cmd "NixRepl"
  end, "Nix repl")
end

local function package_manager(root_dir)
  if has(root_dir, "pnpm-lock.yaml") then
    return "pnpm"
  end

  if has(root_dir, "yarn.lock") then
    return "yarn"
  end

  return "npm"
end

local function package_script(root_dir, script)
  local pm = package_manager(root_dir)

  if pm == "yarn" then
    return "yarn " .. script
  end

  if script == "test" then
    return pm .. " test"
  end

  return pm .. " run " .. script
end

function M.setup_node(bufnr)
  bufnr = bufnr or 0
  local node_root = root(bufnr, { "package.json", "tsconfig.json", "jsconfig.json", ".git" })
  local filetype = vim.bo[bufnr].filetype
  local runner = (filetype == "typescript" or filetype == "typescriptreact") and "tsx" or "node"

  command(bufnr, "JsRun", function()
    run(runner .. " " .. q(current_file()), node_root)
  end, "JS/TS: run current file")
  command(bufnr, "JsBuild", function()
    run(has(node_root, "package.json") and package_script(node_root, "build") or "tsc --noEmit", node_root)
  end, "JS/TS: build")
  command(bufnr, "JsTest", function()
    run(package_script(node_root, "test"), node_root)
  end, "JS/TS: test")
  command(bufnr, "JsLint", function()
    run(has(node_root, "package.json") and package_script(node_root, "lint") or "eslint .", node_root)
  end, "JS/TS: lint")
  command(bufnr, "JsTypecheck", function()
    run("tsc --noEmit", node_root)
  end, "JS/TS: typecheck")
  command(bufnr, "JsFormat", format, "JS/TS: format")

  map(bufnr, "<leader>jsr", function()
    run(runner .. " " .. q(current_file()), node_root)
  end, "JS/TS run")
  map(bufnr, "<leader>jsb", function()
    vim.cmd "JsBuild"
  end, "JS/TS build")
  map(bufnr, "<leader>jst", function()
    vim.cmd "JsTest"
  end, "JS/TS test")
  map(bufnr, "<leader>jsl", function()
    vim.cmd "JsLint"
  end, "JS/TS lint")
  map(bufnr, "<leader>jsc", function()
    vim.cmd "JsTypecheck"
  end, "JS/TS typecheck")
  map(bufnr, "<leader>jsf", format, "JS/TS format")
end

function M.setup_swift(bufnr)
  bufnr = bufnr or 0
  local swift_root = root(bufnr, { "Package.swift", "buildServer.json", ".git" })

  command(bufnr, "SwiftBuild", function()
    run("swift build", swift_root)
  end, "Swift: build")
  command(bufnr, "SwiftRun", function()
    run("swift run", swift_root)
  end, "Swift: run")
  command(bufnr, "SwiftTest", function()
    run("swift test", swift_root)
  end, "Swift: test")
  command(bufnr, "SwiftLint", function()
    run("swiftlint", swift_root)
  end, "Swift: lint")
  command(bufnr, "SwiftFormat", format, "Swift: format")

  map(bufnr, "<leader>swb", function()
    vim.cmd "SwiftBuild"
  end, "Swift build")
  map(bufnr, "<leader>swr", function()
    vim.cmd "SwiftRun"
  end, "Swift run")
  map(bufnr, "<leader>swt", function()
    vim.cmd "SwiftTest"
  end, "Swift test")
  map(bufnr, "<leader>swl", function()
    vim.cmd "SwiftLint"
  end, "Swift lint")
  map(bufnr, "<leader>swf", format, "Swift format")
end

function M.setup_web(bufnr)
  bufnr = bufnr or 0

  command(bufnr, "WebFormat", format, "Web: format")
  command(bufnr, "WebDiagnostics", function()
    vim.diagnostic.setloclist()
    vim.cmd "lopen"
  end, "Web: open diagnostics")

  map(bufnr, "<leader>wf", format, "Web format")
  map(bufnr, "<leader>wq", function()
    vim.diagnostic.setloclist()
    vim.cmd "lopen"
  end, "Web diagnostics")
end

return M
