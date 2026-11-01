-- Optional machine-local startup file.
-- Create lua/custom/init.lua for experiments that should not live in core config.

local custom_init_path = vim.api.nvim_get_runtime_file("lua/custom/init.lua", false)[1]

if custom_init_path then
  dofile(custom_init_path)
end

