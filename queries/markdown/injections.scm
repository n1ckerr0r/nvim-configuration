; Disabled for Neovim 0.12.1 + current nvim-treesitter queries.
; Some Markdown injection captures can reach vim.treesitter.get_range() as
; non-TSNode values and crash the decoration provider.
