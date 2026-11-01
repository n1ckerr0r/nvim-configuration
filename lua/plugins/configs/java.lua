local M = {}

-- Маркеры, по которым jdtls находит корень Java-проекта.
local root_markers = {
  ".git",
  "mvnw",
  "gradlew",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
}

local function sanitize_project_name(path)
  -- Имя проекта используется в пути рабочей области, поэтому убираем опасные символы.
  local name = vim.fs.basename(path)
  return (name:gsub("[^%w%-_]", "_"))
end

local function add_all(target, paths)
  for _, path in ipairs(paths or {}) do
    if path and path ~= "" then
      table.insert(target, path)
    end
  end
end

local function java_bundles()
  local bundles = {}

  add_all(bundles, {
    vim.env.NVIM_JAVA_DEBUG_BUNDLE,
  })

  add_all(
    bundles,
    vim.fn.glob(
      "/run/current-system/sw/share/vscode/extensions/vscjava.vscode-java-debug/server/com.microsoft.java.debug.plugin-*.jar",
      false,
      true
    )
  )

  add_all(
    bundles,
    vim.fn.glob("/run/current-system/sw/share/vscode/extensions/vscjava.vscode-java-test/server/*.jar", false, true)
  )

  add_all(
    bundles,
    vim.fn.glob(
      "/nix/store/*vscode-extension-vscjava-vscode-java-debug*/share/vscode/extensions/vscjava.vscode-java-debug/server/com.microsoft.java.debug.plugin-*.jar",
      false,
      true
    )
  )

  add_all(
    bundles,
    vim.fn.glob(
      "/nix/store/*vscode-extension-vscjava-vscode-java-test*/share/vscode/extensions/vscjava.vscode-java-test/server/*.jar",
      false,
      true
    )
  )

  return bundles
end

function M.root_dir(bufnr)
  -- Возвращает корень проекта для текущего Java-буфера.
  return vim.fs.root(bufnr or 0, root_markers)
end

function M.start_or_attach()
  -- Запускает jdtls или подключается к уже запущенному серверу для этого проекта.
  local lspconfig = require("plugins.configs.lspconfig")
  local jdtls = require "jdtls"
  local bufnr = vim.api.nvim_get_current_buf()
  local file_name = vim.api.nvim_buf_get_name(bufnr)
  local root_dir = M.root_dir(bufnr)

  if not root_dir then
    root_dir = vim.fs.dirname(file_name)
  end

  if not root_dir or root_dir == "" then
    return
  end

  local project_name = sanitize_project_name(root_dir)
  local workspace_dir = vim.fs.joinpath(vim.fn.stdpath "cache", "jdtls-workspace", project_name)
  local on_init = function(client, initialize_result)
    if lspconfig.on_init then
      lspconfig.on_init(client, initialize_result)
    end

    -- Для Java оставляем семантическую подсветку, чтобы jdtls различал классы, поля и методы.
    client.server_capabilities.semanticTokensProvider =
      initialize_result and initialize_result.capabilities and initialize_result.capabilities.semanticTokensProvider
      or client.server_capabilities.semanticTokensProvider
  end

  local on_attach = function(client, attach_bufnr)
    lspconfig.on_attach(client, attach_bufnr)

    pcall(jdtls.setup_dap, { hotcodereplace = "auto" })
    pcall(require("jdtls.dap").setup_dap_main_class_configs)
  end

  jdtls.start_or_attach({
    cmd = { "jdtls", "-data", workspace_dir },
    root_dir = root_dir,
    capabilities = lspconfig.capabilities,
    on_attach = on_attach,
    on_init = on_init,
    settings = {
      java = {
        eclipse = {
          downloadSources = true,
        },
        configuration = {
          updateBuildConfiguration = "interactive",
        },
        maven = {
          downloadSources = true,
        },
        implementationsCodeLens = {
          enabled = true,
        },
        referencesCodeLens = {
          enabled = true,
        },
        format = {
          enabled = true,
        },
        signatureHelp = {
          enabled = true,
        },
        contentProvider = {
          preferred = "fernflower",
        },
        sources = {
          organizeImports = {
            starThreshold = 9999,
            staticStarThreshold = 9999,
          },
        },
        completion = {
          favoriteStaticMembers = {
            "org.hamcrest.MatcherAssert.assertThat",
            "org.hamcrest.Matchers.*",
            "org.junit.jupiter.api.Assertions.*",
            "java.util.Objects.requireNonNull",
            "java.util.Objects.requireNonNullElse",
            "org.mockito.Mockito.*",
          },
        },
      },
    },
    init_options = {
      extendedClientCapabilities = jdtls.extendedClientCapabilities,
      bundles = java_bundles(),
    },
  })
end

return M
