local M = {}

local function harpoon_select(index)
    return function()
        require("harpoon"):list():select(index)
    end
end

local function harpoon_menu()
    local harpoon = require("harpoon")
    harpoon.ui:toggle_quick_menu(harpoon:list())
end

local function telescope(picker)
    return function()
        require("telescope.builtin")[picker]()
    end
end

local function pum(key_when_open, key_when_closed)
    return function()
        return vim.fn.pumvisible() == 1 and key_when_open or key_when_closed
    end
end

M.global = {
    { "Help", "n", "<leader>?", function() require("help").toggle() end, "this page" },
    { "Help", "n", "<leader>tl", function() require("lsp").toggle() end, "toggle LSP" },
    { "Help", "n", "<leader>tf", function() require("format").toggle() end, "toggle format on save" },
    { "Help", "n", ":LspInstall", false, "install servers" },
    { "Help", "n", ":PackUpdate", false, "update plugins" },

    { "Find", "n", "<leader>ff", telescope("find_files"), "files" },
    { "Find", "n", "<leader>fg", telescope("live_grep"), "grep" },
    { "Find", "n", "<leader>fw", telescope("grep_string"), "word under cursor" },
    { "Find", "n", "<leader>fb", telescope("buffers"), "open buffers" },
    { "Find", "n", "<leader>fd", telescope("diagnostics"), "diagnostics" },
    { "Find", "n", "<leader>fh", telescope("help_tags"), "nvim help" },
    { "Find", "n", "<leader>fr", telescope("resume"), "reopen last search" },
    { "Find", "n", "<leader>e", vim.cmd.Ex, "file explorer" },
    { "Find", "n", "<leader>u", vim.cmd.Undotree, "undo tree" },

    { "Harpoon", "n", "<leader>a", function() require("harpoon"):list():add() end, "add file" },
    { "Harpoon", "n", "<leader>h", harpoon_menu, "list" },
    { "Harpoon", "n", "<leader>1-4", false, "jump to file" },
    { "Harpoon", "n", "<leader>1", harpoon_select(1), false },
    { "Harpoon", "n", "<leader>2", harpoon_select(2), false },
    { "Harpoon", "n", "<leader>3", harpoon_select(3), false },
    { "Harpoon", "n", "<leader>4", harpoon_select(4), false },

    { "Windows", "n", "<C-h/j/k/l>", false, "move between splits" },
    { "Windows", "n", "<C-h>", "<C-w>h", false },
    { "Windows", "n", "<C-j>", "<C-w>j", false },
    { "Windows", "n", "<C-k>", "<C-w>k", false },
    { "Windows", "n", "<C-l>", "<C-w>l", false },

    { "Git", "n", "<leader>gs", "<cmd>Git<CR>", "status" },
    { "Git", "n", "<leader>gd", "<cmd>Gdiffsplit<CR>", "diff this file" },
    { "Git", "n", "<leader>gb", "<cmd>Git blame<CR>", "blame" },
    { "Git", "n", "<leader>gl", "<cmd>Git log --oneline -50<CR>", "log" },
    { "Git", "n", "<leader>ga", "<cmd>Gwrite<CR>", "stage this file" },
    { "Git", "n", "<leader>gA", "<cmd>Git add --all<CR>", "stage everything" },
    { "Git", "n", "<leader>gc", "<cmd>Git commit<CR>", "commit" },
    { "Git", "n", "<leader>gp", "<cmd>Git push<CR>", "push" },
    { "Git", "n", "<leader>gP", "<cmd>Git pull --rebase<CR>", "pull" },

    { "Editing", "v", "J", ":m '>+1<CR>gv=gv", "move selection down" },
    { "Editing", "v", "K", ":m '<-2<CR>gv=gv", "move selection up" },
    { "Editing", { "n", "v" }, "<leader>y", '"+y', "yank to clipboard" },
    { "Editing", "n", "<leader>Y", '"+Y', "yank line to clipboard" },
    { "Editing", { "n", "v" }, "<leader>d", '"_d', "delete, keep register" },
    { "Editing", "x", "<leader>p", '"_dP', "paste, keep register" },
    { "Editing", "n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], "replace word" },
    { "Editing", "n", "gcc", false, "comment line" },
    { "Editing", "n", "gc", false, "comment motion" },

    { "Completion", "i", "<Tab>", pum("<C-n>", "<Tab>"), "next item", { expr = true } },
    { "Completion", "i", "<S-Tab>", pum("<C-p>", "<S-Tab>"), "previous item", { expr = true } },
    { "Completion", "i", "<CR>", pum("<C-y>", "<CR>"), "accept", { expr = true } },
    { "Completion", "i", "<C-Space>", function() vim.lsp.completion.get() end, "open menu" },
}

M.lsp = {
    { "LSP", "n", "K", vim.lsp.buf.hover, "hover" },
    { "LSP", "n", "gd", vim.lsp.buf.definition, "definition" },
    { "LSP", "n", "gD", vim.lsp.buf.declaration, "declaration" },
    { "LSP", "n", "gi", vim.lsp.buf.implementation, "implementation" },
    { "LSP", "n", "gy", vim.lsp.buf.type_definition, "type definition" },
    { "LSP", "n", "gr", vim.lsp.buf.references, "references" },
    { "LSP", "n", "<leader>lr", vim.lsp.buf.rename, "rename" },
    { "LSP", { "n", "x" }, "<leader>la", vim.lsp.buf.code_action, "code action" },
    { "LSP", { "n", "x" }, "<leader>lf", function() vim.lsp.buf.format({ async = true }) end, "format" },
    { "LSP", "n", "<leader>ld", vim.diagnostic.open_float, "explain error" },
    { "LSP", "n", "]d", false, "next error" },
    { "LSP", "n", "[d", false, "previous error" },
    { "LSP", "i", "<C-s>", false, "signature help" },
}

local function apply(list, buf)
    for _, key in ipairs(list) do
        local mode, lhs, rhs, desc, opts = key[2], key[3], key[4], key[5], key[6]
        if rhs then
            opts = vim.tbl_extend("force", { desc = desc or nil, buffer = buf }, opts or {})
            vim.keymap.set(mode, lhs, rhs, opts)
        end
    end
end

function M.attach_lsp(buf)
    apply(M.lsp, buf)
end

function M.setup()
    for _, lhs in ipairs({ "gra", "gri", "grn", "grr", "grt", "grx" }) do
        pcall(vim.keymap.del, "n", lhs)
    end
    pcall(vim.keymap.del, "x", "gra")

    vim.keymap.set("n", "J", "mzJ`z")
    vim.keymap.set("n", "<C-d>", "<C-d>zz")
    vim.keymap.set("n", "<C-u>", "<C-u>zz")
    vim.keymap.set("n", "n", "nzzzv")
    vim.keymap.set("n", "N", "Nzzzv")

    apply(M.global)
end

return M
