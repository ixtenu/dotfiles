-- GUI initialization (sourced by ginit.vim)

-- enable mouse
vim.o.mouse = 'a'

-- enable system clipboard integration
vim.opt.clipboard:prepend({ 'unnamed', 'unnamedplus' })

-- enable a GUI scrollbar
if vim.fn.exists(':GuiScrollBar') ~= 0 then
  vim.cmd('GuiScrollBar 1')
end

-- customize the GUI font
if vim.fn.exists(':GuiFont') ~= 0 then
  -- default font
  local fontname = 'Cascadia Code'
  local fontsize = 12
  local function set_font()
    vim.cmd(('GuiFont! %s:h%d'):format(fontname, fontsize))
  end
  set_font()

  -- resize font with ctrl-scrollwheel
  local function adjust_font_size(amount)
    fontsize = fontsize + amount
    set_font()
  end
  vim.keymap.set({ '', 'i' }, '<C-ScrollWheelUp>', function()
    adjust_font_size(1)
  end)
  vim.keymap.set({ '', 'i' }, '<C-ScrollWheelDown>', function()
    adjust_font_size(-1)
  end)
end
