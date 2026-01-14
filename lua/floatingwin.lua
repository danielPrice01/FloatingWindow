local M = {}

-- internal state
M._win = nil
M._buf = nil
M._augroup = nil

local function is_valid_win(win)
  return win and vim.api.nvim_win_is_valid(win)
end

local function is_valid_buf(buf)
  return buf and vim.api.nvim_buf_is_valid(buf)
end

-- to change window settings edit here
local function compute_config(opts)
  local native_cols = vim.o.columns
  local native_lines = vim.o.lines

  local width = math.floor(native_cols * (opts.width_ratio or 0.5)) -- width should be 50% of screen
  local height = math.floor(native_lines * (opts.height_ratio or 0.8)) -- height should be 80% of screen

  -- center window on screen
  local row = math.floor((native_lines - height) / 2)
  local col = math.floor((native_cols - width) / 2)

  -- options for window
  return {
    relative = "editor",
    row = row,
    col = col,
    width = width,
    height = height,
  }
end

local function apply_winhighlight(win, opts)
  -- set the window style to be the same as normal config
  vim.api.nvim_set_option_value(
    "winhighlight",
    opts.winhighlight or "NormalFloat:Normal,FloatBorder:Normal",
    { win = win }
  )
end

function M.close_win()
  if is_valid_win(M._win) then
    vim.api.nvim_win_close(M._win, true)
  end

  M._win = nil
end

local function buf_setup(opts)
  if is_valid_buf(M._buf) then
    return M._buf
  end

  -- need to create buf
  local buf = vim.api.nvim_create_buf(false, true) -- unlisted, not scratch
  M._buf = buf

  vim.bo[buf].buftype = "nofile" -- not linked to any file on disk
  vim.bo[buf].bufhidden = opts.bufhidden or "hide" -- buf not shown, but stays in memory
  vim.bo[buf].swapfile = false -- does not create an associated swapfile

  -- keymaps within window
  vim.keymap.set("n", "q", function() M.close_win() end, { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", function() M.close_win() end, { buffer = buf, silent = true })

  return buf
end

function M.recenter(opts)
  if not is_valid_win(M._win) then
    return
  end
  vim.api.nvim_win_set_config(M._win, compute_config(opts))
  apply_winhighlight(M._win, opts)
end

function M.create_window(opts)
  opts = opts or {}

  if is_valid_win(M._win) then
    M.close_win()
    return
  end

  local buf = buf_setup(opts)
  local config = compute_config(opts)

  -- creates window based on compute_config() specs
  local win = vim.api.nvim_open_win(buf, true, {
    relative = config.relative,
    row = config.row,
    col = config.col,
    width = config.width,
    height = config.height,
    border = opts.border or "rounded",
    style = "minimal",
  })

  M._win = win
  apply_winhighlight(win, opts)
end

-- setup plugin (commands + autocmds live here, not at require-time)
function M.setup(opts)
  opts = opts or {}

  -- create augroup once (reload-safe)
  if M._augroup then
    pcall(vim.api.nvim_del_augroup_by_id, M._augroup)
  end
  M._augroup = vim.api.nvim_create_augroup("FloatingWin", { clear = true })

  -- open floating window
  pcall(vim.api.nvim_del_user_command, opts.command or "FlWin")
  vim.api.nvim_create_user_command(opts.command or "FlWin", function()
    M.create_window(opts)
  end, {})

  -- recenter on resize
  vim.api.nvim_create_autocmd("VimResized", {
    group = M._augroup,
    callback = function()
      M.recenter(opts)
    end,
  })

  -- apply winhighlight on colorscheme changes
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = M._augroup,
    callback = function()
      if M._win and vim.api.nvim_win_is_valid(M._win) then
        apply_winhighlight(M._win, opts)
      end
    end,
  })
end

return M
