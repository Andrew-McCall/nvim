local M = { enabled = true }

local eslint_filetypes = {
    javascript = true,
    javascriptreact = true,
    typescript = true,
    typescriptreact = true,
}

local function eslint_fix(buf)
    local client = vim.lsp.get_clients({ bufnr = buf, name = "eslint" })[1]
    if not client then
        return
    end
    client:request_sync("workspace/executeCommand", {
        command = "eslint.applyAllFixes",
        arguments = { { uri = vim.uri_from_bufnr(buf), version = vim.lsp.util.buf_versions[buf] } },
    }, 3000, buf)
end

local function prettier(buf)
    local file = vim.api.nvim_buf_get_name(buf)
    local bin = vim.fs.find("node_modules/.bin/prettier", { path = vim.fs.dirname(file), upward = true })[1]
    if not bin then
        return
    end
    local before = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local result = vim.system({ bin, "--stdin-filepath", file }, {
        stdin = table.concat(before, "\n") .. "\n",
        text = true,
        cwd = vim.fs.dirname(file),
    }):wait(5000)
    if result.code ~= 0 then
        vim.notify("prettier: " .. result.stderr, vim.log.levels.WARN)
        return
    end
    local after = vim.split(result.stdout, "\n")
    if after[#after] == "" then
        table.remove(after)
    end
    if not vim.deep_equal(before, after) then
        local view = vim.fn.winsaveview()
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, after)
        vim.fn.winrestview(view)
    end
end

local function on_save(event)
    if not M.enabled then
        return
    end
    local filetype = vim.bo[event.buf].filetype
    if filetype == "rust" then
        if #vim.lsp.get_clients({ bufnr = event.buf, name = "rust_analyzer" }) > 0 then
            vim.lsp.buf.format({ bufnr = event.buf, name = "rust_analyzer", timeout_ms = 3000 })
        end
    elseif eslint_filetypes[filetype] then
        eslint_fix(event.buf)
        prettier(event.buf)
    end
end

function M.toggle()
    M.enabled = not M.enabled
    vim.notify("Format on save " .. (M.enabled and "on" or "off"))
end

function M.setup()
    vim.api.nvim_create_autocmd("BufWritePre", { callback = on_save })
    vim.api.nvim_create_user_command("FormatToggle", M.toggle, {})
end

return M
