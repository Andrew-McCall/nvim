return {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,  -- Ensure it loads before other UI plugins
    config = function()
        require("catppuccin").setup({
            flavour = "macchiato",  -- Change to "latte", "frappe", "macchiato", or "mocha"
            integrations = {
                treesitter = true,
                lsp_saga = true,
                cmp = true,
                gitsigns = true,
                telescope = true,
                nvimtree = true,
                which_key = true,
            }
        })
        vim.cmd.colorscheme("catppuccin-mocha")  -- Set the colorscheme
    end
}
