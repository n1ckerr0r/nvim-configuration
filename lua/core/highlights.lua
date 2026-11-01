local M = {}

local highlights = {
  ["@boolean"] = { fg = "#79c0ff" },
  ["@constant"] = { fg = "#79c0ff" },
  ["@constructor"] = { fg = "#d2a8ff" },
  ["@function"] = { fg = "#d2a8ff" },
  ["@function.builtin"] = { fg = "#ffa657" },
  ["@function.call"] = { fg = "#d2a8ff" },
  ["@keyword"] = { fg = "#ff7b72", bold = true },
  ["@keyword.conditional"] = { fg = "#ff7b72", bold = true },
  ["@keyword.function"] = { fg = "#ff7b72", bold = true },
  ["@keyword.operator"] = { fg = "#ff7b72" },
  ["@keyword.repeat"] = { fg = "#ff7b72", bold = true },
  ["@number"] = { fg = "#79c0ff" },
  ["@operator"] = { fg = "#ff7b72" },
  ["@property"] = { fg = "#79c0ff" },
  ["@punctuation.bracket"] = { fg = "#c9d1d9" },
  ["@punctuation.delimiter"] = { fg = "#c9d1d9" },
  ["@string"] = { fg = "#a5d6ff" },
  ["@type"] = { fg = "#ffa657" },
  ["@variable"] = { fg = "#ffa657" },
  ["@variable.builtin"] = { fg = "#ffa657", italic = true },

  ["@label.markdown"] = { fg = "#ffa657", bold = true },
  ["@markup.heading.markdown"] = { fg = "#79c0ff", bold = true },
  ["@markup.raw.block.markdown"] = { fg = "#8b949e" },
}

function M.apply()
  for group, opts in pairs(highlights) do
    vim.api.nvim_set_hl(0, group, opts)
  end
end

return M
