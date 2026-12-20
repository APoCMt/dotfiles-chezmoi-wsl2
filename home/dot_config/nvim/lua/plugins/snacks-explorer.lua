return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = {
          hidden = true, -- show dotfiles
          ignored = true, -- show .gitignore'd paths, dimmed
          exclude = { ".git" }, -- but never .git
        },
      },
    },
  },
}
