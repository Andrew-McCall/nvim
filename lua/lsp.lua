local M = { enabled = true }

local npm_install = { "npm", "install", "--global", "--prefix", vim.fn.expand("~/.local") }

local function npm(...)
    return vim.list_extend(vim.list_slice(npm_install), { ... })
end

M.servers = {
    rust_analyzer = {
        bin = "rust-analyzer",
        install = {
            "sh", "-c",
            'rustup component add rust-analyzer && mkdir -p ~/.local/bin && ln -sf "$(command -v rustup)" ~/.local/bin/rust-analyzer',
        },
    },
    ts_ls = {
        bin = "typescript-language-server",
        install = npm("typescript@6", "typescript-language-server"),
    },
    eslint = {
        bin = "vscode-eslint-language-server",
        install = npm("vscode-langservers-extracted"),
    },
    typos_lsp = {
        bin = "typos-lsp",
        install = { "cargo", "install", "--locked", "--root", vim.fn.expand("~/.local"), "typos-lsp" },
    },
}

local function names(want_installed)
    local found = {}
    for name, server in pairs(M.servers) do
        local installed = vim.fn.executable(server.bin) == 1
        if installed == want_installed then
            table.insert(found, name)
        end
    end
    table.sort(found)
    return found
end

function M.installed()
    return names(true)
end

function M.missing()
    return names(false)
end

function M.toggle()
    M.enabled = not M.enabled
    vim.lsp.enable(M.installed(), M.enabled)
    vim.notify("LSP " .. (M.enabled and "on" or "off"))
end

local function install_next(queue)
    local name = table.remove(queue, 1)
    if not name then
        return
    end
    local command = M.servers[name].install
    if vim.fn.executable(command[1]) == 0 then
        vim.notify("LSP: cannot install " .. name .. ": " .. command[1] .. " not found", vim.log.levels.ERROR)
        install_next(queue)
        return
    end
    vim.notify("LSP: installing " .. name)
    vim.system(command, { text = true }, vim.schedule_wrap(function(result)
        if result.code ~= 0 then
            vim.notify("LSP: installing " .. name .. " failed\n" .. result.stderr, vim.log.levels.ERROR)
        else
            vim.notify("LSP: installed " .. name)
            if M.enabled then
                vim.lsp.enable(name)
            end
        end
        install_next(queue)
    end))
end

function M.install()
    local missing = M.missing()
    if #missing == 0 then
        vim.notify("LSP: nothing to install")
        return
    end
    install_next(missing)
end

-- rust-analyzer answers "content modified" while it is still indexing and nvim
-- never asks again, so a freshly opened file showed no hints until it was edited.
local function retry_inlay_hints()
    local handle = vim.lsp.handlers["textDocument/inlayHint"]
    vim.lsp.handlers["textDocument/inlayHint"] = function(err, result, ctx, ...)
        handle(err, result, ctx, ...)
        if err and err.code == vim.lsp.protocol.ErrorCodes.ContentModified then
            vim.defer_fn(function()
                vim.lsp.handlers["workspace/inlayHint/refresh"](nil, nil, { client_id = ctx.client_id })
            end, 500)
        end
    end
end

function M.setup()
    vim.lsp.enable(M.installed())
    retry_inlay_hints()

    vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(event)
            local client = vim.lsp.get_client_by_id(event.data.client_id)
            if client:supports_method("textDocument/completion") then
                vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
            end
            if client:supports_method("textDocument/inlayHint") then
                vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
            end
            require("keys").attach_lsp(event.buf)
        end,
    })

    vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
            local missing = M.missing()
            if #missing > 0 then
                vim.notify("LSP missing: " .. table.concat(missing, ", ") .. " (run :LspInstall)", vim.log.levels.WARN)
            end
        end,
    })

    vim.api.nvim_create_user_command("LspToggle", M.toggle, {})
    vim.api.nvim_create_user_command("LspInstall", M.install, {})
end

return M
