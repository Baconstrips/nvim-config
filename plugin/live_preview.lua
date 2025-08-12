-- Live Server launcher for Neovim
-- :LivePreview      -> start server & open current HTML (or index.html)
-- :LivePreviewStop  -> stop server

local M = { job = nil, port = 5500, root = nil }

local function notify(msg, level)
  vim.notify("[LivePreview] " .. msg, level or vim.log.levels.INFO)
end

local function open_browser(url)
  local ok_open = pcall(function()
    return vim.ui.open
  end)
  if ok_open and vim.ui.open then
    pcall(vim.ui.open, url)
  else
    local opener = vim.fn.has("mac") == 1 and "open" or "xdg-open"
    vim.fn.jobstart({ opener, url }, { detach = true })
  end
end

local function find_root()
  -- Prefer nearest dir containing index.html; else use cwd
  local cwd = vim.fn.getcwd()
  local bufdir = vim.fn.expand("%:p:h")
  if bufdir ~= "" and vim.loop.fs_stat(bufdir .. "/index.html") then
    return bufdir
  end
  if vim.loop.fs_stat(cwd .. "/index.html") then
    return cwd
  end
  return cwd
end

-- Auto-detect live-server binary (PATH or npm global bin)
local function find_live_server_bin()
  if vim.fn.executable("live-server") == 1 then
    return "live-server"
  end
  local ok, out = pcall(vim.fn.systemlist, { "npm", "prefix", "-g" })
  if ok and out and #out > 0 then
    local prefix = out[1]
    local candidate = prefix .. "/bin/live-server"
    if vim.loop.fs_stat(candidate) then
      return candidate
    end
  end
  return nil
end

local function is_html_file(path)
  return path and path:match("%.html?$") ~= nil
end

local function to_web_path(root, file)
  -- Return URL path of `file` relative to `root`, or "index.html" fallback
  if not file or file == "" then
    return "index.html"
  end
  root = vim.fn.fnamemodify(root, ":p")
  file = vim.fn.fnamemodify(file, ":p")
  if file:sub(1, #root) == root then
    local rel = file:sub(#root + 1)
    if rel:sub(1, 1) == "/" then
      rel = rel:sub(2)
    end
    return rel ~= "" and rel or "index.html"
  end
  return "index.html"
end

function M.start()
  -- If already running, just open current file (or index)
  if M.job and vim.fn.jobwait({ M.job }, 0)[1] == -1 then
    local current = vim.fn.expand("%:p")
    local url_path = is_html_file(current) and to_web_path(M.root or vim.fn.getcwd(), current) or "index.html"
    open_browser(("http://127.0.0.1:%d/%s"):format(M.port, url_path))
    notify("Already running → opening " .. url_path)
    return
  end

  local live = find_live_server_bin()
  if not live then
    notify("`live-server` not found. Run: npm install -g live-server", vim.log.levels.ERROR)
    return
  end

  M.root = find_root()
  local cmd = { live, "--quiet", "--no-browser", "--port=" .. M.port, "." }

  M.job = vim.fn.jobstart(cmd, {
    cwd = M.root,
    detach = true,
    on_stderr = function(_, data, _)
      if data and #data > 0 then
        notify(table.concat(data, "\n"), vim.log.levels.WARN)
      end
    end,
  })

  if type(M.job) ~= "number" or M.job <= 0 then
    notify("Failed to start live-server", vim.log.levels.ERROR)
    M.job, M.root = nil, nil
    return
  end

  local current = vim.fn.expand("%:p")
  local url_path = is_html_file(current) and to_web_path(M.root, current) or "index.html"

  notify(("Started at http://127.0.0.1:%d (root: %s) → %s"):format(M.port, M.root, url_path))
  vim.defer_fn(function()
    open_browser(("http://127.0.0.1:%d/%s"):format(M.port, url_path))
  end, 300)
end

function M.stop()
  if M.job and vim.fn.jobstop(M.job) == 1 then
    notify("Stopped live-server on port " .. M.port)
  else
    notify("No live-server running", vim.log.levels.WARN)
  end
  M.job, M.root = nil, nil
end

vim.api.nvim_create_user_command("LivePreview", function()
  M.start()
end, {})
vim.api.nvim_create_user_command("LivePreviewStop", function()
  M.stop()
end, {})

-- Optional keymaps
vim.keymap.set("n", "<leader>lp", M.start, { desc = "Live Preview (start/open)" })
vim.keymap.set("n", "<leader>lP", M.stop, { desc = "Live Preview (stop)" })
