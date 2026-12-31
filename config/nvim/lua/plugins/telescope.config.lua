local theme = 'ivy'

local telescope = require("telescope")
local actions = require('telescope.actions')

telescope.setup({
  defaults = {
    dynamic_preview_title = true,
    prompt_position = "top",
    prompt_prefix = " ",
    selection_caret = "→ ",
    sorting_strategy = "ascending",
    theme = theme,
    file_ignore_patterns = {
      "%.git/",
      ".git/",
      "node_modules/",
      -- "coverage/",
      "__pycache__/",
    },
    -- layout_strategy = "bottom_pane",
    layout_config = {
      --     vertical = { width = 0.25 },
      height = 0.4,
      prompt_position = "top",
    },
    borderchars = {
      prompt = { " ", " ", " ", " ", " ", " ", " ", " " },
      results = { " " },
      preview = { " " },
    },
    mappings = {
      i = {
        ["<esc>"] = actions.close,
      },
      n = {
        ["<esc>"] = actions.close,
      },
    }
  },
  pickers = {
    find_files = {
      theme = theme,
      previewer = false,
      hidden = true,
    },
    oldfiles = {
      previewer = false,
      hidden = true,
      theme = theme,
    },
    live_grep = {
      previewer = true,
      theme = theme,
    },
    grep_string = {
      previewer = true,
      theme = theme,
      prompt_title = false,
    },
    git_files = {
      previewer = true,
      theme = theme,
    },
    commands = {
      theme = theme,
    },
    current_buffer_fuzzy_find = {
      previewer = true,
      theme = theme,
    },
    lsp_references = {
      previewer = true,
      theme = theme,
    },
    lsp_document_symbols = {
      previewer = true,
      theme = theme,
    },
    lsp_dynamic_workspace_symbols = {
      previewer = true,
      theme = theme,
    },
    diagnostics = {
      previewer = true,
      theme = theme,
      disable_coordinates = true,
    },
    buffers = {
      previewer = true,
      theme = "dropdown",
      mappings = {
        i = {
          ["<c-d>"] = require("telescope.actions").delete_buffer,
        },
      },
    },
  },
  extensions = {
    fzf = {
      fuzzy = true,
      override_generic_sorter = true,
      override_file_sorter = true,
      case_mode = "smart_case",
    },
  },
})

vim.keymap.set("n", "<leader>o", "<cmd>Telescope find_files<CR>", { desc = "Find files" })
vim.keymap.set("n", "<leader>b", "<cmd>Telescope buffers<CR>", { desc = "Find buffer" })
vim.keymap.set("n", "<leader>e", "<cmd>Telescope oldfiles only_cwd=true<CR>", { desc = "Recent files" })
vim.keymap.set("n", "<leader>f", "<cmd>Telescope current_buffer_fuzzy_find<CR>", { desc = "Fuzzy find current buffer" })
vim.keymap.set("n", "<leader>l", "<cmd>Telescope live_grep<CR>", { desc = "Fuzzy find project" })
vim.keymap.set("n", "<leader>h", "<cmd>Telescope help_tags<CR>", { desc = "Help" })
vim.keymap.set("n", "<F3>", "<cmd>Telescope grep_string<cr>", { desc = "Find Word" })
vim.keymap.set("v", "<F3>", function()
  local selection = require("utils").get_current_visual_selection()
  vim.cmd("Telescope grep_string default_text=" .. selection)
end, { desc = "Find selection" })
