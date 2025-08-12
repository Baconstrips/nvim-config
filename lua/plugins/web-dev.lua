-- Web dev essentials for HTML/CSS in LazyVim
return {
  -- Add language servers
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.servers = vim.tbl_deep_extend("force", opts.servers or {}, {
        html = {},
        cssls = {},
        jsonls = {},
        emmet_language_server = {
          filetypes = {
            "html",
            "css",
            "scss",
            "sass",
            "less",
            "javascript",
            "javascriptreact",
            "typescriptreact",
            "vue",
            "svelte",
            "astro",
            "php",
            "blade",
          },
        },
        tailwindcss = {
          filetypes = {
            "html",
            "css",
            "javascriptreact",
            "typescriptreact",
            "vue",
            "svelte",
            "astro",
          },
        },
      })
    end,
  },

  -- Make sure Mason installs the tools
  {
    "williamboman/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = vim.tbl_extend("force", opts.ensure_installed or {}, {
        "html-lsp",
        "css-lsp",
        "json-lsp",
        "emmet-language-server",
        "tailwindcss-language-server",
        "prettier",
      })
    end,
  },

  -- Prettier formatting via conform.nvim
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      format_on_save = function(bufnr)
        local ft = vim.bo[bufnr].filetype
        return vim.tbl_contains({
          "html",
          "css",
          "scss",
          "less",
          "json",
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
          "vue",
          "svelte",
          "astro",
          "markdown",
        }, ft) and { lsp_fallback = true, timeout_ms = 2000 } or nil
      end,
      formatters_by_ft = {
        html = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        less = { "prettier" },
        json = { "prettier" },
        javascript = { "prettier" },
        typescript = { "prettier" },
        javascriptreact = { "prettier" },
        typescriptreact = { "prettier" },
        vue = { "prettier" },
        svelte = { "prettier" },
        astro = { "prettier" },
        markdown = { "prettier" },
      },
    },
  },

  -- Treesitter for better highlighting
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = vim.tbl_extend("force", opts.ensure_installed or {}, {
        "html",
        "css",
        "scss",
        "json",
        "javascript",
        "typescript",
        "tsx",
        "vue",
        "svelte",
        "astro",
      })
    end,
  },
}
