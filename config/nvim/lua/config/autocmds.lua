vim.api.nvim_create_user_command("Q", function()
  vim.cmd("q")
end, { desc = "Quit" })

vim.api.nvim_create_user_command("Qall", function()
  vim.cmd("qall")
end, { desc = "Quit all" })

vim.api.nvim_create_user_command("QA", function()
  vim.cmd("qa")
end, { desc = "Quit all" })

vim.api.nvim_create_user_command("E", function()
  vim.cmd("e")
end, { desc = "Edit file" })

vim.api.nvim_create_user_command("X", function()
  vim.cmd("x")
end, { desc = "Write and close" })

vim.api.nvim_create_user_command("W", function()
  vim.cmd("w")
end, { desc = "Write file" })

vim.api.nvim_create_user_command("Wq", function()
  vim.cmd("wq")
end, { desc = "Write and quit" })

vim.api.nvim_create_user_command("WQ", function()
  vim.cmd("wq")
end, { desc = "Write and quit" })

vim.api.nvim_create_user_command("Wa", function()
  vim.cmd("wa")
end, { desc = "Write all" })

vim.api.nvim_create_user_command("WA", function()
  vim.cmd("wa")
end, { desc = "Write all" })


-- vim.cmd([[
--   autocmd TermOpen * setlocal nonumber norelativenumber
-- ]])

vim.cmd([[augroup highlight_yank
    autocmd!
    au TextYankPost * silent! lua vim.highlight.on_yank({higroup="IncSearch", timeout=500})
augroup END]])

vim.api.nvim_create_user_command(
  'YankPath',
  function(opts)
    local path = vim.fn.expand('%:.:p')
    if opts.range > 0 then
      path = path .. ':' .. opts.line1 .. ':' .. opts.line2
    end
    vim.fn.setreg('+', path)
    print('Path yanked: ' .. path)
  end,
  {
    desc = 'Yank the relative path of the current buffer (with line range in visual mode)',
    force = true,
    range = true,
  }
)

vim.api.nvim_create_autocmd('FileType', {
    pattern = { 'javascript', 'json', 'lua', 'clojure', 'kotlin', 'java', 'yaml' },
    callback = function()
      pcall(vim.treesitter.start)
      vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
      vim.wo.foldmethod = 'expr'
      vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end,
  })
