-- Autocommands: code that runs automatically after Neovim events.
-- Keep event-based behavior here instead of hiding it inside plugin specs.

local autocmd = vim.api.nvim_create_autocmd

-- Quickfix buffers are temporary result lists, so hide them from normal buffer lists.
autocmd("FileType", {
  pattern = "qf",
  callback = function()
    vim.opt_local.buflisted = false
  end,
})

-- Reload NvChad theme-related modules when lua/custom/*.lua is saved.
-- This keeps theme/statusline changes visible without restarting Neovim.
autocmd("BufWritePost", {
  pattern = vim.tbl_map(function(path)
    return vim.fs.normalize(vim.uv.fs_realpath(path))
  end, vim.fn.glob(vim.fn.stdpath "config" .. "/lua/custom/**/*.lua", true, true, true)),
  group = vim.api.nvim_create_augroup("ReloadNvChad", {}),

  callback = function(opts)
    local fp = vim.fn.fnamemodify(vim.fs.normalize(vim.api.nvim_buf_get_name(opts.buf)), ":r")
    local app_name = vim.env.NVIM_APPNAME and vim.env.NVIM_APPNAME or "nvim"
    local module = string.gsub(fp, "^.*/" .. app_name .. "/lua/", ""):gsub("/", ".")

    require("plenary.reload").reload_module "base46"
    require("plenary.reload").reload_module(module)
    require("plenary.reload").reload_module "custom.chadrc"

    local config = require("core.utils").load_config()

    vim.g.nvchad_theme = config.ui.theme
    vim.g.transparency = config.ui.transparency

    -- Rebuild the statusline module for the selected theme.
    require("plenary.reload").reload_module("nvchad.statusline." .. config.ui.statusline.theme)
    vim.opt.statusline = "%!v:lua.require('nvchad.statusline." .. config.ui.statusline.theme .. "').run()"

    -- Rebuild the buffer line only when it is enabled.
    if config.ui.tabufline.enabled then
      require("plenary.reload").reload_module "nvchad.tabufline.modules"
      vim.opt.tabline = "%!v:lua.require('nvchad.tabufline.modules').run()"
    end

    require("base46").load_all_highlights()
    require("core.highlights").apply()
  end,
})

-- User FilePost is a custom event used by lazy-loaded plugins.
-- It fires once after the UI exists and a real file buffer is open.
vim.api.nvim_create_autocmd({ "UIEnter", "BufReadPost", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("NvFilePost", { clear = true }),
  callback = function(args)
    local file = vim.api.nvim_buf_get_name(args.buf)
    local buftype = vim.api.nvim_get_option_value("buftype", { buf = args.buf })

    if not vim.g.ui_entered and args.event == "UIEnter" then
      vim.g.ui_entered = true
    end

    if file ~= "" and buftype ~= "nofile" and vim.g.ui_entered then
      vim.api.nvim_exec_autocmds("User", { pattern = "FilePost", modeline = false })
      vim.api.nvim_del_augroup_by_name "NvFilePost"

      vim.schedule(function()
        vim.api.nvim_exec_autocmds("FileType", {})

        if vim.g.editorconfig then
          require("editorconfig").config(args.buf)
        end
      end, 0)
    end
  end,
})

-- If Neovim is opened on a directory, show that directory in nvim-tree.
autocmd("VimEnter", {
  callback = function(data)
    if vim.fn.isdirectory(data.file) == 1 then
      require("lazy").load({ plugins = { "nvim-tree.lua" } })
      require("nvim-tree.api").tree.open()
    end
  end,
})

-- Opens a non-text file in an external program and closes the temporary buffer.
local function open_in_external_viewer(args, kind)
  local file = vim.fn.fnamemodify(args.file, ":p")
  local opener = vim.fn.executable "xdg-open" == 1 and "xdg-open" or nil

  if not opener then
    vim.notify("Не найден xdg-open для открытия " .. kind, vim.log.levels.ERROR)
    return
  end

  local job = vim.fn.jobstart({ opener, file }, { detach = true })

  if job <= 0 then
    vim.notify("Не удалось открыть " .. kind .. ": " .. file, vim.log.levels.ERROR)
    return
  end

  vim.bo[args.buf].buflisted = false
  vim.schedule(function()
    if vim.api.nvim_buf_is_valid(args.buf) then
      vim.api.nvim_buf_delete(args.buf, { force = true })
    end
  end)
end

-- PNG and PDF files should open in the system viewer, not as binary text.
vim.api.nvim_create_autocmd("BufReadCmd", {
  pattern = { "*.png", "*.PNG", "*.pdf", "*.PDF" },
  callback = function(args)
    local extension = vim.fn.fnamemodify(args.file, ":e"):lower()
    local kind = extension == "pdf" and "PDF" or "PNG"
    open_in_external_viewer(args, kind)
  end,
})

