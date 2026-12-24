return {
	"olimorris/codecompanion.nvim",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-treesitter/nvim-treesitter",
	},
	opts = {
		strategies = {
			chat = { adapter = "qwen_local" },
			inline = { adapter = "qwen_local" },
			agent = { adapter = "qwen_local" },
		},
		adapters = {
			qwen_local = function()
				return require("codecompanion.adapters").extend("ollama", {
					name = "qwen_local",
					schema = {
						model = {
							default = "qwen3.5:9b-q4_K_M",
						},
					},
					env = {
						url = "http://127.0.0.1:11434",
					},
				})
			end,
		},
	},
	keys = {
		{ "<leader>aa", "<cmd>CodeCompanionActions<cr>", mode = { "n", "v" }, desc = "CodeCompanion Actions" },
		{ "<leader>ac", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v" }, desc = "Toggle AI Chat" },
		{ "ga", "<cmd>CodeCompanionChat Add<cr>", mode = "v", desc = "Add code to AI Chat" },
	},
}
