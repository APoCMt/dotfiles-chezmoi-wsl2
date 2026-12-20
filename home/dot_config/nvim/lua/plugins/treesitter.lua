-- Parsers on top of LazyVim's defaults (which already include JavaScript, TypeScript, TSX).
return {
  "nvim-treesitter/nvim-treesitter",
  opts = {
    ensure_installed = {
      "java", "css", "scss", "dockerfile", "sql", "groovy", "kotlin", "properties",
      "gitcommit", "git_rebase", "git_config", "gitignore",
    },
  },
}
