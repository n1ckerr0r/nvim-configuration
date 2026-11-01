-- Делает gotmpl известным filetype для health-проверок и задаёт комментарии Go template.
vim.bo.commentstring = "{{/* %s */}}"

vim.b.undo_ftplugin = "setlocal commentstring<"
