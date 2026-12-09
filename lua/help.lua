local M = {}

local column_gap = 3
local max_columns = 3
local window

local function status_lines()
    local lsp = require("lsp")
    local format = require("format")
    local lines = {
        "LSP " .. (lsp.enabled and "on" or "off") .. "    format on save " .. (format.enabled and "on" or "off"),
    }
    local missing = lsp.missing()
    if #missing > 0 then
        table.insert(lines, "missing: " .. table.concat(missing, ", ") .. "  (:LspInstall)")
    end
    table.insert(lines, "")
    return lines
end

local function group_blocks()
    local keys = require("keys")
    local blocks = {}
    local by_name = {}
    for _, list in ipairs({ keys.global, keys.lsp }) do
        for _, key in ipairs(list) do
            local group, lhs, desc = key[1], key[3], key[5]
            if not by_name[group] then
                by_name[group] = { group }
                table.insert(blocks, by_name[group])
            end
            if desc then
                table.insert(by_name[group], string.format("  %-11s %s", lhs, desc))
            end
        end
    end
    return blocks
end

local function widest(lines)
    local width = 0
    for _, line in ipairs(lines) do
        width = math.max(width, vim.fn.strdisplaywidth(line))
    end
    return width
end

local function split_into_columns(blocks, count)
    local total = 0
    for _, block in ipairs(blocks) do
        total = total + #block + 1
    end
    local target = total / count

    local columns = { {} }
    for _, block in ipairs(blocks) do
        local current = columns[#columns]
        if #columns < count and #current > 0 and #current + #block / 2 > target then
            current = {}
            table.insert(columns, current)
        end
        vim.list_extend(current, block)
        table.insert(current, "")
    end
    for _, column in ipairs(columns) do
        table.remove(column)
    end
    return columns
end

local function join_columns(columns)
    local height = 0
    for _, column in ipairs(columns) do
        height = math.max(height, #column)
    end

    local lines = {}
    for row = 1, height do
        lines[row] = ""
    end
    for index, column in ipairs(columns) do
        local width = widest(column)
        for row = 1, height do
            local cell = column[row] or ""
            if index < #columns then
                cell = cell .. string.rep(" ", width - vim.fn.strdisplaywidth(cell) + column_gap)
            end
            lines[row] = lines[row] .. cell
        end
    end
    return lines
end

function M.lines(available_width)
    local blocks = group_blocks()
    local body
    for count = max_columns, 1, -1 do
        body = join_columns(split_into_columns(blocks, count))
        if widest(body) <= available_width then
            break
        end
    end
    local lines = status_lines()
    vim.list_extend(lines, body)
    return lines
end

function M.toggle()
    if window and vim.api.nvim_win_is_valid(window) then
        vim.api.nvim_win_close(window, true)
        window = nil
        return
    end

    local lines = M.lines(vim.o.columns - 6)
    for index, line in ipairs(lines) do
        lines[index] = " " .. line .. " "
    end
    local width = math.min(widest(lines), vim.o.columns - 4)
    local height = math.min(#lines, vim.o.lines - 3)

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"

    window = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.max(0, math.floor((vim.o.lines - height - 3) / 2)),
        col = math.floor((vim.o.columns - width) / 2),
        style = "minimal",
        border = "rounded",
        title = " keys ",
        title_pos = "center",
    })

    for _, lhs in ipairs({ "q", "<Esc>", "<leader>?" }) do
        vim.keymap.set("n", lhs, M.toggle, { buffer = buf, nowait = true })
    end
end

return M
