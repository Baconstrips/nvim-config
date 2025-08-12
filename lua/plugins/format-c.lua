-- Use clang-format for C/C headers
return {
  "stevearc/conform.nvim",
  opts = {
    formatters_by_ft = {
      c = { "clang_format" },
      -- optional: headers too
      cpp = { "clang_format" },
    },
  },
}
