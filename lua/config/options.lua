-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.relativenumber = true

-- Enable format-on-save globally (LazyVim manages when to call Conform)
vim.g.autoformat = true

-- Always use GNU make
vim.opt.makeprg = "make"
