local M = {}

function M.get_current_visual_selection()
  local selected_text = ""
  local temp_reg = "z"
  local old_reg_content = vim.fn.getreg(temp_reg)
  local old_reg_type = vim.fn.getregtype(temp_reg)

  vim.cmd('normal! "' .. temp_reg .. 'y')

  selected_text = vim.fn.getreg(temp_reg, true)

  vim.fn.setreg(temp_reg, old_reg_content, old_reg_type)

  return selected_text
end

return M
