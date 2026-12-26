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

local function project_dir()
    local browsed = vim.b.netrw_curdir
    if browsed then
        return vim.fs.root(browsed, ".git") or browsed
    end

    local worktree = vim.fn.FugitiveWorkTree()
    if worktree ~= "" then
        return worktree
    end

    local name = vim.api.nvim_buf_get_name(0)
    local dir = vim.fs.dirname(name)
    if name == "" or vim.fn.isdirectory(dir) == 0 then
        return vim.fn.getcwd()
    end
    return dir
end

local function telescope_in_project(picker, title)
    return function()
        local dir = project_dir()
        require("telescope.builtin")[picker]({
            cwd = dir,
            prompt_title = title .. " in " .. vim.fn.fnamemodify(dir, ":~"),
        })
    end
end

local function menu_item_selected()
    return vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1
end

local function menu_or_snippet(menu_key, direction, plain_key)
    return function()
        if not menu_item_selected() and vim.snippet.active({ direction = direction }) then
            return "<Cmd>lua vim.snippet.jump(" .. direction .. ")<CR>"
        end
        return vim.fn.pumvisible() == 1 and menu_key or plain_key
    end
end

local function accept_or_newline()
    if menu_item_selected() then
        return "<C-y>"
    end
    local newline = require("autopair").newline()
    return vim.fn.pumvisible() == 1 and "<C-e>" .. newline or newline
end

local function close_menu_or_leave_insert()
    return vim.fn.pumvisible() == 1 and "<C-e>" or "<Esc>"
end

M.global = {
    { "Help", "n", "<leader>?", function() require("help").toggle() end, "this page" },
    { "Help", "n", "<leader>tl", function() require("lsp").toggle() end, "toggle LSP" },
    { "Help", "n", "<leader>tf", function() require("format").toggle() end, "toggle format on save" },
    { "Help", "n", "<leader>th", function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end, "toggle inline type hints" },
    { "Help", "n", ":LspInstall", false, "install servers" },
    { "Help", "n", ":PackUpdate", false, "update plugins" },

    { "Find", "n", "<leader>ff", telescope_in_project("find_files", "Files"), "files in this project" },
    { "Find", "n", "<leader>fg", telescope_in_project("live_grep", "Grep"), "grep this project" },
    { "Find", "n", "<leader>fw", telescope_in_project("grep_string", "Word"), "grep word under cursor" },
    { "Find", "n", "<leader>fb", telescope("buffers"), "open buffers" },
    { "Find", "n", "<leader>fd", telescope("diagnostics"), "diagnostics" },
    { "Find", "n", "<leader>fh", telescope("help_tags"), "nvim help" },
    { "Find", "n", "<leader>fr", telescope("resume"), "reopen last search" },
    { "Find", "n", "<leader>e", vim.cmd.Ex, "file explorer" },
    { "Find", "n", "<leader>u", vim.cmd.Undotree, "undo tree" },

    { "Harpoon", "n", "<leader>a", function() require("harpoon"):list():add() end, "add file" },
    { "Harpoon", "n", "<leader>h", harpoon_menu, "list" },
    { "Harpoon", "n", "dd", false, "in the list: remove file" },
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
    { "Windows", "t", "<C-h>", "<C-\\><C-n><C-w>h", false },
    { "Windows", "t", "<C-j>", "<C-\\><C-n><C-w>j", false },
    { "Windows", "t", "<C-k>", "<C-\\><C-n><C-w>k", false },
    { "Windows", "t", "<C-l>", "<C-\\><C-n><C-w>l", false },
    { "Windows", "n", "<leader>tt", "<cmd>botright split | terminal<CR>i", "terminal in a split below" },
    { "Windows", "t", "<Esc>", "<C-\\><C-n>", "in a terminal: back to normal mode" },

    { "Git", "n", "<leader>gs", "<cmd>Git<CR>", "status" },
    { "Git", "n", "<leader>gd", "<cmd>Gdiffsplit<CR>", "diff this file" },
    { "Git", "n", "<leader>gb", "<cmd>Git blame<CR>", "blame" },
    { "Git", "n", "<leader>gl", "<cmd>Git log --oneline -50<CR>", "log" },
    { "Git", "n", "<leader>ga", "<cmd>Gwrite<CR>", "stage this file" },
    { "Git", "n", "<leader>gA", "<cmd>Git add --all<CR>", "stage everything" },
    { "Git", "n", "<leader>gc", "<cmd>Git commit<CR>", "commit" },
    { "Git", "n", "<leader>gp", "<cmd>Git push<CR>", "push" },
    { "Git", "n", "<leader>gP", "<cmd>Git pull --rebase<CR>", "pull" },

    { "Shortcuts", "v", "J", ":m '>+1<CR>gv=gv", "move selection down" },
    { "Shortcuts", "v", "K", ":m '<-2<CR>gv=gv", "move selection up" },
    { "Shortcuts", { "n", "v" }, "<leader>y", '"+y', "yank to clipboard" },
    { "Shortcuts", "n", "<leader>Y", '"+Y', "yank line to clipboard" },
    { "Shortcuts", { "n", "v" }, "<leader>d", '"_d', "delete, keep register" },
    { "Shortcuts", "x", "<leader>p", '"_dP', "paste, keep register" },
    { "Shortcuts", "n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], "replace word" },
    { "Shortcuts", "n", "gcc", false, "comment line" },
    { "Shortcuts", "n", "gc", false, "comment motion" },

    { "Completion", "i", "<Tab>", menu_or_snippet("<C-n>", 1, "<Tab>"), "next item, snippet stop", { expr = true } },
    { "Completion", "i", "<S-Tab>", menu_or_snippet("<C-p>", -1, "<S-Tab>"), "previous item, stop", { expr = true } },
    { "Completion", "i", "<CR>", accept_or_newline, "accept the selected item", { expr = true } },
    { "Completion", "i", "<Esc>", close_menu_or_leave_insert, "close menu, stay in insert", { expr = true } },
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

M.reference = {
    { "Moving", "n", "h j k l", false, "left, down, up, right" },
    { "Moving", "n", "w b e", false, "next word, back a word, word end" },
    { "Moving", "n", "0 ^ $", false, "line start, first text, line end" },
    { "Moving", "n", "gg G", false, "top, bottom of file" },
    { "Moving", "n", "12G", false, "go to line 12" },
    { "Moving", "n", "f( t(", false, "jump onto, or just before, next (" },
    { "Moving", "n", "; ,", false, "repeat that jump, or reverse it" },
    { "Moving", "n", "%", false, "matching bracket" },
    { "Moving", "n", "{ }", false, "previous, next blank line" },
    { "Moving", "n", "<C-d> <C-u>", false, "half a page down, up" },
    { "Moving", "n", "<C-o> <C-i>", false, "back, forward through jumps" },
    { "Moving", "n", "/text", false, "search, then n and N" },
    { "Moving", "n", "*", false, "search the word under the cursor" },

    { "Changing", "n", "i a", false, "insert before, after the cursor" },
    { "Changing", "n", "I A", false, "insert at line start, line end" },
    { "Changing", "n", "o O", false, "new line below, above" },
    { "Changing", "n", "d c y", false, "delete, change, yank + a motion" },
    { "Changing", "n", "dd cc yy", false, "the same, on the whole line" },
    { "Changing", "n", "D C", false, "delete, change to line end" },
    { "Changing", "n", "p P", false, "paste after, before" },
    { "Changing", "n", "x r", false, "delete, replace one character" },
    { "Changing", "n", "u <C-r>", false, "undo, redo" },
    { "Changing", "n", ".", false, "repeat the last change" },
    { "Changing", "n", ">> <<", false, "indent, unindent" },
    { "Changing", "n", "v V <C-v>", false, "select text, lines, a block" },

    { "Text objects", "n", "iw aw", false, "word, word with its space" },
    { "Text objects", "n", 'i" a"', false, "inside quotes, with the quotes" },
    { "Text objects", "n", "i( a(", false, "inside brackets, with them" },
    { "Text objects", "n", "i{ a{", false, "inside braces, with them" },
    { "Text objects", "n", "it at", false, "inside an HTML tag, with it" },
    { "Text objects", "n", "ip ap", false, "paragraph" },
    { "Text objects", "n", "e.g.", false, 'ciw  di"  ya(  vip' },

    { "File browser", "n", "<leader>e", false, "open it on this file's folder" },
    { "File browser", "n", "<CR>", false, "open the file or folder" },
    { "File browser", "n", "-", false, "up one folder" },
    { "File browser", "n", "%", false, "new file" },
    { "File browser", "n", "d", false, "new folder" },
    { "File browser", "n", "R", false, "rename" },
    { "File browser", "n", "D", false, "delete" },
    { "File browser", "n", "v o", false, "open in a side, lower split" },
    { "File browser", "n", "gh", false, "show or hide dotfiles" },

    { "Files and splits", "n", ":w :q", false, "save, close" },
    { "Files and splits", "n", ":e path", false, "open a file" },
    { "Files and splits", "n", "<C-^>", false, "back to the previous file" },
    { "Files and splits", "n", ":vs :sp", false, "split side by side, stacked" },
    { "Files and splits", "n", "<C-w>q", false, "close this split" },
    { "Files and splits", "n", "<C-w>o", false, "close every other split" },
    { "Files and splits", "n", "<C-w>=", false, "make splits equal" },
}

M.pages = {
    { name = "Keys", groups = { "Help", "Find", "Harpoon", "Windows", "Shortcuts" } },
    { name = "Code", groups = { "LSP", "Completion", "Git" } },
    { name = "Moving", groups = { "Moving", "Text objects", "File browser" } },
    { name = "Editing", groups = { "Changing", "Files and splits" } },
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
