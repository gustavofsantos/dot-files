-- Native insert completion: the menu opens as you type, fed by the language server
-- ("o", the omnifunc) and then by open buffers. Keys are Neovim's own: <C-n>/<C-p>
-- move, <C-y> accepts, <C-e> closes, <Tab> jumps between snippet fields.
vim.o.autocomplete = true
vim.o.complete = "o,.,w,b"
vim.o.completeopt = "menuone,noselect,fuzzy,popup"

local group = vim.api.nvim_create_augroup("completion", { clear = true })

-- Accepting an LSP item then also applies its snippet and auto-import.
vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf)
    end
  end,
})

-- Pickers filter as you type; a completion menu would only cover them.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "TelescopePrompt",
  callback = function()
    vim.bo.autocomplete = false
  end,
})

-- Nothing is preselected, so <C-y> takes the first item.
vim.keymap.set("i", "<C-y>", function()
  if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected == -1 then
    return "<C-n><C-y>"
  end
  return "<C-y>"
end, { expr = true, desc = "Accept completion" })

vim.keymap.set("i", "<C-Space>", function()
  vim.lsp.completion.get()
end, { desc = "Complete from the language server" })
