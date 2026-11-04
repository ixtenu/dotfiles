-- Neovim initialization (~/.config/nvim/init.lua)

local map = vim.keymap.set
local augroup = vim.api.nvim_create_augroup('init', {})
local function autocmd(event, pattern, callback)
  vim.api.nvim_create_autocmd(event, {
    group = augroup,
    pattern = pattern,
    callback = callback,
  })
end

vim.o.number = true
vim.o.wrap = false
vim.o.smartindent = true
vim.o.scrolloff = 8
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.showmatch = true
vim.o.matchtime = 2
vim.opt.wildignore:append({ '*.a', '*.o', '*.obj', '*.exe', '*.pdb', '*.ilk' })

-- live dangerously
vim.o.backup = false
vim.o.writebackup = false
vim.o.swapfile = false

-- two spaces after a sentence
vim.o.joinspaces = true
vim.opt.cpoptions:append('J')

-- text formatting
vim.opt.formatoptions:remove('t')
local prose = { 'asciidoc', 'doxygen', 'markdown', 'org', 'rst', 'text' }
autocmd('FileType', prose, function()
  vim.opt_local.formatoptions:append('tn')
end)
vim.o.textwidth = 80
autocmd('FileType', 'gitcommit', function()
  vim.bo.textwidth = 72
end)
map('n', 'Q', 'gqap')
map('i', '<A-q>', '<C-o>gqap')

-- save without leaving insert mode
map('i', '<C-s>', '<C-o>:w<CR>')

-- move between windows faster
map('', '<C-j>', '<C-w>j')
map('', '<C-k>', '<C-w>k')
map('', '<C-h>', '<C-w>h')
map('', '<C-l>', '<C-w>l')

-- mapping for what C-l (remapped above) does by default
map('n', '<Leader>/', ':nohl<CR>:mode<CR>')

-- quickfix list navigation
map('n', '<F3>', ':cp<CR>')
map('n', '<F4>', ':cn<CR>')

-- switch pwd to the directory of the open buffer
map('', '<Leader>cd', ':cd %:p:h<CR>:pwd<CR>')

-- make it easier to copy to/from clipboard
map('', '<Leader>y', '"+y')
map('', '<Leader>p', '"+p')
map('', '<Leader>Y', '"*y')
map('', '<Leader>P', '"*p')

-- disable the mouse by default (so that it can be used with the terminal
-- emulator) but make it easy to toggle
vim.o.mouse = ''
map('', '<Leader>m', function()
  if vim.o.mouse == '' then
    vim.o.mouse = 'a'
    print('Mouse support enabled')
  else
    vim.o.mouse = ''
    print('Mouse support disabled')
  end
end)

-- delete trailing white space on save, unless b:notrimwhite is set
autocmd('BufWritePre', '*', function()
  if vim.b.notrimwhite == nil then
    local view = vim.fn.winsaveview()
    vim.cmd([[keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
  end
end)
-- enabled for everything but patch files
autocmd('FileType', 'diff', function()
  vim.b.notrimwhite = true
end)

-- change tab settings quickly: a negative width means soft tabs
local function tab(width, global)
  local opt = global and vim.o or vim.bo
  opt.expandtab = width < 0
  width = math.abs(width)
  opt.shiftwidth = width
  opt.softtabstop = width
  opt.tabstop = width
end
local function tab_command(global)
  return function(args)
    local width = tonumber(args.args)
    if not width or width == 0 or width % 1 ~= 0 then
      vim.notify('Tab width must be a nonzero integer', vim.log.levels.ERROR)
      return
    end
    tab(width, global)
  end
end
-- update local tab settings, e.g. `:Tab 4` or `:Tab -2`
vim.api.nvim_create_user_command('Tab', tab_command(false), { nargs = 1 })
-- update global tab settings
vim.api.nvim_create_user_command('TAB', tab_command(true), { nargs = 1 })
-- defaults
tab(8, true)
autocmd('FileType', 'make', function()
  tab(8)
end)
autocmd('FileType', { 'lisp', 'scheme' }, function()
  tab(-2)
end)
autocmd('FileType', 'html', function()
  vim.bo.indentexpr = ''
end)

-- interactive select buffer
map('n', '<Leader>ls', ':ls<CR>:b<Space>')

-- interactive delete buffer
-- based on https://vi.stackexchange.com/a/14831
local function interactive_buf_delete()
  local prompt = 'Specify buffers to delete: '
  -- results are shown as part of the next input() prompt, because echoing
  -- them from Lua would cause a hit-enter prompt
  local results = ''
  while true do
    local buffers = vim.api.nvim_exec2('ls', { output = true }).output
    -- pcall: <C-c> raises "Keyboard interrupt"
    local ok, bufnums =
      pcall(vim.fn.input, results .. buffers .. '\n' .. prompt)
    if not ok or bufnums == '' then
      return
    end
    results = prompt .. bufnums .. '\n'
    for _, item in ipairs(vim.split(bufnums, '%s+', { trimempty = true })) do
      local cmd
      if item:match('^%d+,%d+$') then
        cmd = item .. 'bdelete'
      elseif item:match('^%d+$') then
        cmd = 'bdelete ' .. item
      end
      local msg
      if cmd then
        local success, res = pcall(vim.api.nvim_exec2, cmd, { output = true })
        msg = success and res.output or res:match('E%d+:.*') or res
      else
        msg = 'Not a number or range: ' .. item
      end
      if msg ~= '' then
        results = results .. msg .. '\n'
      end
    end
  end
end
map('n', '<Leader>bd', interactive_buf_delete)

-- plugins, managed by vim.pack: missing ones are installed at startup (after
-- confirmation); `:lua vim.pack.update()` updates them. vim.pack needs git, so
-- go without plugins if it isn't available.
if vim.fn.executable('git') == 1 then
  local plugins = {}
  local function plug(repo)
    table.insert(plugins, 'https://github.com/' .. repo)
  end

  -- general
  plug('tpope/vim-commentary')
  plug('editorconfig/editorconfig-vim')

  -- project navigation
  plug('ctrlpvim/ctrlp.vim')
  map('n', '<C-p>', ':CtrlP<CR>')
  vim.g.ctrlp_user_command =
    { '.git', 'cd %s && git ls-files -co --exclude-standard' }

  plug('preservim/nerdtree')
  map('n', '<F7>', ':NERDTreeToggle<CR>')
  vim.g.NERDTreeNodeDelimiter = '\u{00a0}' -- non-breaking space
  vim.g.NERDTreeHijackNetrw = 0 -- keep netrw for directory buffers

  plug('mhinz/vim-grepper')
  map('n', '<Leader>g', ':Grepper<CR>')
  map('n', '<Leader>G', ':Grepper -cword -noprompt<CR>')
  vim.api.nvim_create_user_command('Todo',
    [[Grepper -noprompt -query '\(TODO\|ToDo\|FIXME\|FixMe\)']], {})
  vim.g.grepper = {
    dir = 'repo,file',
    tools = { 'git', 'rg', 'grep', 'findstr' },
  }

  -- new/extended commands
  plug('moll/vim-bbye')
  map('n', '<Leader>q', ':Bdelete<CR>')

  plug('justinmk/vim-sneak')
  map('', '<Leader>s', '<Plug>Sneak_s', { remap = true })
  map('', '<Leader>S', '<Plug>Sneak_S', { remap = true })
  map('', 'f', '<Plug>Sneak_f', { remap = true })
  map('', 'F', '<Plug>Sneak_F', { remap = true })
  map('', 't', '<Plug>Sneak_t', { remap = true })
  map('', 'T', '<Plug>Sneak_T', { remap = true })

  plug('tpope/vim-speeddating')

  -- language support
  plug('jceb/vim-orgmode')
  -- default path for Emacs is /usr/bin/emacs
  if vim.fn.filereadable('/usr/local/bin/emacs') == 1 then
    -- FreeBSD path for Emacs
    vim.g.org_export_emacs = '/usr/local/bin/emacs'
  elseif vim.fn.filereadable('/run/current-system/sw/bin/emacs') == 1 then
    -- NixOS path for Emacs
    vim.g.org_export_emacs = '/run/current-system/sw/bin/emacs'
  end
  if vim.fn.executable('nix') == 1 then
    plug('LnL7/vim-nix')
  end
  if vim.fn.executable('go') == 1 then
    plug('fatih/vim-go')
  end

  -- revision control
  plug('rhysd/git-messenger.vim')
  vim.g.git_messenger_no_default_mappings = true
  vim.g.git_messenger_always_into_popup = true
  map('n', '<F8>', ':GitMessenger<CR>')

  plug('tpope/vim-fugitive')

  -- utility integration
  if vim.fn.has('unix') == 1 then
    plug('tpope/vim-eunuch')
  end
  if vim.fn.executable('gpg') == 1 then
    plug('jamessan/vim-gnupg')
  end

  -- tags
  plug('ludovicchabant/vim-gutentags')
  plug('preservim/tagbar')
  vim.g.tagbar_sort = 0
  map('n', '<F6>', ':TagbarToggle<CR>')

  vim.pack.add(plugins)
end
