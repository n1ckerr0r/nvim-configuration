-- User commands available through :CommandName.

local new_cmd = vim.api.nvim_create_user_command

-- Keep NvChad's update command available while this config still uses NvChad UI.
new_cmd("NvChadUpdate", function()
  require "nvchad.updater"()
end, {})

