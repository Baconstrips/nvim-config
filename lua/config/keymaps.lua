-- ========= Common helpers =========
-- Cross-version uv alias (Neovim 0.10+: vim.uv, older: vim.loop)
local uv = vim.uv or vim.loop

-- File exists (regular file)
local function file_exists(p)
  local st = uv.fs_stat(p)
  return st and st.type == "file"
end

-- Dir exists
local function dir_exists(p)
  local st = uv.fs_stat(p)
  return st and st.type == "directory"
end

-- ========= Image viewer mappings =========
-- Open selected/current image in imv (Wayland) or feh (fallback)
local function open_with_viewer(path)
  local viewer = (os.getenv("WAYLAND_DISPLAY") and "imv") or "feh"
  vim.fn.jobstart({ viewer, path }, { detach = true })
end

-- Helper: check if a path has a known image extension
local function is_image(p)
  local ext = p:lower():match("%.([a-z0-9]+)$")
  if not ext then
    return false
  end
  local ok = {
    png = true,
    jpg = true,
    jpeg = true,
    gif = true,
    webp = true,
    bmp = true,
    tif = true,
    tiff = true,
  }
  return ok[ext] or false
end

-- Helper: get visual selection text (single/multi-line)
local function get_visual_selection_text()
  local bufnr = 0
  local s = vim.fn.getpos("v")
  local e = vim.fn.getpos(".")
  local sr, sc = s[2], s[3]
  local er, ec = e[2], e[3]
  if sr > er or (sr == er and sc > ec) then
    sr, sc, er, ec = er, ec, sr, sc
  end
  local lines = vim.api.nvim_buf_get_text(bufnr, sr - 1, sc - 1, er - 1, ec, {})
  local text = table.concat(lines, "\n")
  text = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^[\"'](.*)[\"']$", "%1")
  text = text:gsub("^file://", "") -- handle file:// URIs
  return text
end

-- Normalize to absolute path
local function to_abs_path(p)
  if p == "" then
    return ""
  end
  if p:sub(1, 1) == "~" then
    p = vim.fn.expand(p)
  end
  if p:sub(1, 1) == "/" then
    return p
  else
    return vim.fn.fnamemodify(p, ":p")
  end
end

-- Figure out what file to open: works in neo-tree, oil.nvim, or normal buffers
local function get_target_path()
  -- 1) neo-tree highlighted node
  local ok_nt, manager = pcall(require, "neo-tree.sources.manager")
  if ok_nt then
    local state = manager.get_state("filesystem")
    -- Check that state, tree, and the get_node function all exist
    if state and state.tree and state.tree.get_node then
      local node = state.tree:get_node()
      if node and node.path and file_exists(node.path) then
        return node.path
      end
    end
  end

  -- 2) oil.nvim highlighted entry
  local ok_oil, oil = pcall(require, "oil")
  if ok_oil and oil.get_cursor_entry then
    local entry = oil.get_cursor_entry()
    if entry and entry.name then
      local p = (oil.get_current_dir() or "") .. entry.name
      if file_exists(p) then
        return p
      end
    end
  end

  -- 3) current buffer
  local buf = vim.fn.expand("%:p")
  if buf ~= "" and file_exists(buf) then
    return buf
  end

  -- 4) file under cursor
  local cfile = vim.fn.expand("<cfile>")
  if cfile ~= "" then
    local abs = vim.fn.fnamemodify(cfile, ":p")
    if file_exists(abs) then
      return abs
    end
  end

  return nil
end

-- Normal mode: open selected/current image
vim.keymap.set("n", "<leader>iv", function()
  local path = get_target_path()
  if not path then
    vim.notify("No readable file selected", vim.log.levels.WARN)
    return
  end
  if not is_image(path) then
    vim.notify("Not an image file: " .. path, vim.log.levels.WARN)
    return
  end
  open_with_viewer(path)
end, { desc = "Open image (imv/feh)" })

-- Visual mode: open visually selected path (works in any buffer)
vim.keymap.set("v", "<leader>iv", function()
  local sel = get_visual_selection_text()
  local path = to_abs_path(sel)
  if path == "" or not file_exists(path) then
    vim.notify("Selection is not a readable file path", vim.log.levels.WARN)
    return
  end
  if not is_image(path) then
    vim.notify("Not an image file: " .. path, vim.log.levels.WARN)
    return
  end
  open_with_viewer(path)
end, { desc = "Open VISUAL selection as image (imv/feh)" })

-- ========= Make: build & run =========
-- Build & run in a terminal split (reuses an existing split if present)
vim.keymap.set("n", "<leader>mr", function()
  vim.cmd("wa") -- save all
  -- Try to reuse an existing terminal split running "make run"
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" and vim.api.nvim_buf_get_name(buf):match("make run") then
      vim.api.nvim_set_current_win(win)
      vim.fn.chansend(vim.bo[buf].channel, "\003") -- Ctrl-C to stop previous run
      vim.fn.chansend(vim.bo[buf].channel, "make run\n")
      vim.cmd("startinsert")
      return
    end
  end
  -- Otherwise create a new one
  vim.cmd("botright 12split | term make run")
  vim.cmd("startinsert")
end, { desc = "Make: build & run (terminal)" })

-- ========= Smart cd mappings =========
-- Smart cd: file dir -> neo-tree/oil selection -> project root
vim.keymap.set("n", "<leader>cd", function()
  local util = require("lspconfig.util")

  -- The core logic to change the directory
  local function perform_cd(dir, message)
    if dir and dir_exists(dir) then
      vim.cmd("cd " .. vim.fn.fnameescape(dir))
      vim.notify(message .. vim.fn.getcwd())
      -- Force Neo-tree to refresh by closing and reopening it
      local neo_tree_open = false
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" then
          neo_tree_open = true
          break
        end
      end
      if neo_tree_open then
        vim.cmd("Neotree close")
        vim.cmd("Neotree")
      end
      return true
    end
    return false
  end

  -- 1) neo-tree highlighted node (treat node.path as a dir if possible)
  local ok_nt, manager = pcall(require, "neo-tree.sources.manager")
  if ok_nt then
    local state = manager.get_state("filesystem")
    if state and state.tree and state.tree.get_node then
      local node = state.tree:get_node()
      local dir = node.path
      if perform_cd(dir, "cd (neo-tree) → ") then
        return
      end
    end
  end

  -- 2) oil highlighted entry
  local ok_oil, oil = pcall(require, "oil")
  if ok_oil and oil.get_current_dir then
    local dir = oil.get_current_dir()
    if perform_cd(dir, "cd (oil) → ") then
      return
    end
  end

  -- 3) current file's directory
  local filedir = vim.fn.expand("%:p:h")
  if perform_cd(filedir, "cd → ") then
    return
  end

  -- 4) project root (git / compile_commands / Makefile)
  local root = util.root_pattern(".git", "compile_commands.json", "compile_flags.txt", "Makefile")(vim.fn.expand("%:p"))
    or util.root_pattern(".git", "compile_commands.json", "compile_flags.txt", "Makefile")(vim.fn.getcwd())
  if perform_cd(root, "cd (project root) → ") then
    return
  end

  vim.notify("Could not determine a directory to cd into.", vim.log.levels.WARN)
end, { desc = "cd smart (file/neo-tree/oil/root)" })

-- Optional: direct cd to project root
vim.keymap.set("n", "<leader>cR", function()
  local util = require("lspconfig.util")
  local root = util.root_pattern(".git", "compile_commands.json", "compile_flags.txt", "Makefile")(vim.fn.expand("%:p"))
    or util.root_pattern(".git", "compile_commands.json", "compile_flags.txt", "Makefile")(vim.fn.getcwd())
  if root and dir_exists(root) then
    vim.cmd("cd " .. vim.fn.fnameescape(root))
    vim.notify("cd (root) → " .. vim.fn.getcwd())
  else
    vim.notify("No project root found.", vim.log.levels.WARN)
  end
end, { desc = "cd to project root" })
