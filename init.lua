vim.g.mapleader = " "
-- nvim 0.13 opens folders in its own bare listing; this leaves them to netrw.
vim.g.loaded_nvim_dir_plugin = true

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.wrap = false
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true
vim.opt.hlsearch = false
vim.opt.incsearch = true
vim.opt.termguicolors = true
vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.isfname:append("@-@")
vim.opt.updatetime = 50
vim.opt.colorcolumn = "80"
vim.opt.mouse = "a"
vim.opt.winborder = "rounded"
vim.opt.completeopt = "menuone,noinsert,popup"
vim.opt.autocomplete = true
vim.opt.complete = "o,."

if vim.fn.has("wsl") == 1 then
    local function powershell(script)
        return { "powershell.exe", "-NoLogo", "-NoProfile", "-Command", script }
    end
    local utf8 = "New-Object System.Text.UTF8Encoding $false"
    local copy = powershell(
        "[Console]::InputEncoding = " .. utf8 .. "; $text = [Console]::In.ReadToEnd(); "
        .. "if ($text) { Set-Clipboard $text }"
    )
    local paste = powershell(
        "[Console]::OutputEncoding = " .. utf8 .. "; $text = Get-Clipboard -Raw; "
        .. 'if ($text) { [Console]::Out.Write($text.Replace("`r", "")) }'
    )
    vim.g.clipboard = {
        name = "wsl",
        copy = { ["+"] = copy, ["*"] = copy },
        paste = { ["+"] = paste, ["*"] = paste },
        cache_enabled = 0,
    }
end
vim.opt.clipboard = "unnamedplus"

vim.pack.add({
    "https://github.com/nvim-lua/plenary.nvim",
    { src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },
    { src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
    "https://github.com/nvim-telescope/telescope.nvim",
    "https://github.com/tpope/vim-fugitive",
    "https://github.com/neovim/nvim-lspconfig",
}, { confirm = false })
vim.cmd.packadd("nvim.undotree")
vim.api.nvim_create_user_command("PackUpdate", function() vim.pack.update() end, {})

require("catppuccin").setup({ flavour = "mocha" })
vim.cmd.colorscheme("catppuccin")

require("harpoon"):setup()
require("lsp").setup()
require("format").setup()
require("autopair").setup()
require("keys").setup()

vim.api.nvim_create_autocmd("VimEnter", {
    nested = true,
    callback = function()
        local empty = vim.api.nvim_buf_get_name(0) == "" and vim.bo.buftype == ""
            and not vim.bo.modified and vim.fn.wordcount().bytes == 0
        if vim.fn.argc() == 0 and empty then
            vim.cmd.Explore()
        end
    end,
})
