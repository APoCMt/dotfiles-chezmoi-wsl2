return {
	"nvim-neo-tree/neo-tree.nvim",
	opts = {
		filesystem = {
			filtered_items = {
				visible = true, -- show filtered items alongside regular ones
				hide_dotfiles = false, -- don't hide dotfiles
				hide_gitignored = true,
			},
		},
	},
}
