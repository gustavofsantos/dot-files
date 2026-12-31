local wk = require("which-key")
wk.setup({})

wk.add({
  { "<leader>d", group = "Diff" },
  { "<leader>p", group = "Plugins" },
  { "<leader>r", group = "Review" },
})
