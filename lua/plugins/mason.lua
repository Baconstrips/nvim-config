-- Ensure Mason + Mason-LSP + our tools are installed
return {
  -- Core Mason
  {
    "williamboman/mason.nvim",
    build = ":MasonUpdate",
    opts = {
      ui = { border = "rounded" },
      ensure_installed = {
        -- formatters / CLIs we want Mason to manage
        "prettier",
      },
    },
  },

  -- LSP bridge for Mason
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      ensure_installed = {
        "html",
        "cssls",
        "jsonls",
        "emmet_language_server",
        "tailwindcss", -- remove if you don't use Tailwind
      },
      automatic_installation = true,
    },
  },
}
