-- Делает gowork известным filetype для health-проверок и задаёт комментарии как в Go.
vim.bo.commentstring = "// %s"

vim.b.undo_ftplugin = "setlocal commentstring<"
