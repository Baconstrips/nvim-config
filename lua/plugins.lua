return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    opts = {
      filesystem = {
        -- This setting is crucial for the behavior you want
        bind_to_cwd = true,
      },
    },
    -- This is an example of a correctly formatted keys table.
    -- It defines a keymap *within* the plugin's configuration.
    keys = {
      -- This example keymap remaps 'T' to close and reopen neo-tree,
      -- forcing a refresh based on the current CWD.
      -- The original issue was caused by a syntax error in this section.
      { "T", "<cmd>Neotree close<cr><cmd>Neotree<cr>", mode = "n", desc = "Refresh Neo-tree with CWD" },
    },
  },
  -- New plugin configuration for yazi.nvim
  {
    "mikavilpas/yazi.nvim",
    event = "VeryLazy",
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
    keys = {
      { "<leader>fy", "<cmd>Yazi<cr>", desc = "Open Yazi" },
    },
  },
}
