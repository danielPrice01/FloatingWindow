local M = {}

M._win = nil
M._buf = nil

local function is_valid_win(win)
  return win and vim.api.nvim_win_is_valid(win)
end

local function is_valid_buf(buf)
  return buf and vim.api.nvim_buf_is_valid(buf)
end

-- to change window settings edit here
local function compute_config()
  local native_cols = vim.o.columns
  local native_lines = vim.o.lines

  local width = math.floor(native_cols * 0.5) -- width should be 50% of screen
  local height = math.floor(native_lines * 0.8) -- height should be 80% of screen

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

local function apply_winhighlight(win)
  -- set the window style to be the same as normal config
  vim.api.nvim_set_option_value(
    "winhighlight",
    "NormalFloat:Normal,FloatBorder:Normal",
    { win = win }
  )
end

function M.close_win()
  if is_valid_win(M._win) then
    vim.api.nvim_win_close(M._win, true)
  end

  M._win = nil
end

local function buf_setup()
  if is_valid_buf(M._buf) then
    return M._buf
  end

  -- need to create buf
  local buf = vim.api.nvim_create_buf(false, true) -- unlisted, not scratch
  M._buf = buf

  vim.bo[buf].buftype = "nofile" -- not linked to any file on disk
  vim.bo[buf].bufhidden = "hide" -- buf not shown, but stays in memory
  vim.bo[buf].swapfile = false -- does not create an associated swapfile

  -- keymaps within window
  vim.keymap.set("n", "q", function() M.close_win() end, { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", function() M.close_win() end, { buffer = buf, silent = true })

  return buf
end


function M.recenter()
  if not is_valid_win(M._win) then
    return
  end
  vim.api.nvim_win_set_config(M._win, compute_config())
end

function M.create_window()
  if is_valid_win(M._win) then
    M.close_win()
    return
  end

  local buf =  buf_setup()
  local config = compute_config()

  -- creates window based on compute_config() specs
  local win = vim.api.nvim_open_win(buf, true, {
    relative = config.relative,
    row = config.row,
    col = config.col,
    width = config.width,
    height = config.height,
    border = "rounded",
    style = "minimal",
  })

  M._win = win
  apply_winhighlight(win)
end

-- open floating window
vim.api.nvim_create_user_command("FlWin", function()
  M.create_window()
end, {})

-- recenter on resize
vim.api.nvim_create_autocmd("VimResized", {
  callback = function()
    M.recenter()
  end,
})

-- apply winhighlight on colorscheme changes
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    if M._win and vim.api.nvim_win_is_valid(M._win) then
      apply_winhighlight(M._win)
    end
  end,
})

return M
