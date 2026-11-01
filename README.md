# Neovim Config Layout

This config is split by purpose. Start with `init.lua`, then follow the modules in `lua/config/init.lua`.

## Where To Change Things

- `lua/config/` — core Neovim startup: options, filetypes, diagnostics, autocommands, commands and plugin manager loading.
- `lua/config/constants.lua` — hardcoded global values such as `<leader>`, diagnostic style, provider list and PlantUML extensions.
- `lua/config/default_config.lua` — NvChad-compatible defaults: theme, statusline, tabline, dashboard, lazy.nvim options and mappings.
- `lua/plugins/` — plugin specs grouped by purpose: `ui.lua`, `editor.lua`, `lang.lua`, `database.lua`, `core.lua`.
- `lua/plugins/configs/` — detailed setup for larger plugins, for example LSP, completion, Treesitter, DAP and Telescope.
- `lua/lang/` — place future per-language modules here when language setup grows too large for plugin configs or `ftplugin/`.
- `lua/ui/` — place future visual modules here when replacing more NvChad UI pieces.
- `lua/utils/` — place new reusable helper functions here; old NvChad-compatible helpers remain in `lua/core/utils.lua`.
- `ftplugin/` — filetype-specific Neovim settings loaded automatically by Neovim.
- `queries/` — local Treesitter query overrides.

## Compatibility Notes

- `lua/core/*` still exists so old `require("core...")` paths do not break.
- New startup code should go into `lua/config/*`, not `lua/core/*`.
- New plugin specs should go into the grouped files in `lua/plugins/`.

