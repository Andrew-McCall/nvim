local M = {}

local namespace = vim.api.nvim_create_namespace("help_popup")
local column_gap = 3
local max_columns = 3
local window
local current_page = 1

local function widest(lines)
    local width = 0
    for _, line in ipairs(lines) do
        width = math.max(width, vim.fn.strdisplaywidth(line))
    end
    return width
end

local function group_blocks()
    local keys = require("keys")
    local blocks = {}
    for _, source in ipairs({ keys.global, keys.lsp, keys.reference }) do
        for _, key in ipairs(source) do
            local group, lhs, desc = key[1], key[3], key[5]
            blocks[group] = blocks[group] or { group }
            if desc then
                table.insert(blocks[group], string.format("  %-11s %s", lhs, desc))
            end
        end
    end
    return blocks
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

local function page_bodies(available_width)
    local blocks = group_blocks()
    local bodies = {}
    for _, page in ipairs(require("keys").pages) do
        local page_blocks = {}
        for _, group in ipairs(page.groups) do
            table.insert(page_blocks, blocks[group])
        end
        local body
        for count = max_columns, 1, -1 do
            body = join_columns(split_into_columns(page_blocks, count))
            if widest(body) <= available_width then
                break
            end
        end
        table.insert(bodies, body)
    end
    return bodies
end

local function status_line()
    local lsp = require("lsp")
    local format = require("format")
    local line = "LSP " .. (lsp.enabled and "on" or "off") .. "   format on save " .. (format.enabled and "on" or "off")
    local missing = lsp.missing()
    if #missing > 0 then
        line = line .. "   missing: " .. table.concat(missing, ", ")
    end
    return line
end

local function render(buf, bodies, width, body_height)
    local pages = require("keys").pages
    local tabs = " "
    local current_start, current_end
    for index, page in ipairs(pages) do
        if index == current_page then
            current_start = #tabs
            current_end = #tabs + #page.name
        end
        tabs = tabs .. page.name .. "   "
    end
    local counter = current_page .. "/" .. #pages
    local header = tabs .. string.rep(" ", width - #tabs - #counter - 1) .. counter

    local lines = { header, "" }
    for row = 1, body_height do
        table.insert(lines, " " .. (bodies[current_page][row] or ""))
    end
    table.insert(lines, "")
    table.insert(lines, " " .. status_line())
    table.insert(lines, " h l j k: change page   1-" .. #pages .. ": jump   q or Ctrl-C: close")

    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false

    vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    vim.api.nvim_buf_set_extmark(buf, namespace, 0, 0, { end_col = #header, hl_group = "Comment" })
    vim.api.nvim_buf_set_extmark(buf, namespace, 0, current_start, { end_col = current_end, hl_group = "Title" })
    for row = #lines - 2, #lines - 1 do
        vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, { end_col = #lines[row + 1], hl_group = "Comment" })
    end
    return #lines
end

local function close()
    if window and vim.api.nvim_win_is_valid(window) then
        vim.api.nvim_win_close(window, true)
    end
    window = nil
end

function M.toggle()
    if window and vim.api.nvim_win_is_valid(window) then
        close()
        return
    end

    local bodies = page_bodies(vim.o.columns - 8)
    local width = 60
    local body_height = 0
    for _, body in ipairs(bodies) do
        width = math.max(width, widest(body) + 2)
        body_height = math.max(body_height, #body)
    end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    local height = math.min(render(buf, bodies, width, body_height), vim.o.lines - 3)

    window = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.max(0, math.floor((vim.o.lines - height - 3) / 2)),
        col = math.max(0, math.floor((vim.o.columns - width) / 2)),
        style = "minimal",
        border = "rounded",
        title = " help ",
        title_pos = "center",
    })

    local function show(page)
        current_page = (page - 1) % #bodies + 1
        render(buf, bodies, width, body_height)
    end
    local function map(lhs, action)
        vim.keymap.set("n", lhs, action, { buffer = buf, nowait = true })
    end

    for _, lhs in ipairs({ "l", "j", "<Tab>", "<Right>", "<Down>" }) do
        map(lhs, function() show(current_page + 1) end)
    end
    for _, lhs in ipairs({ "h", "k", "<S-Tab>", "<Left>", "<Up>" }) do
        map(lhs, function() show(current_page - 1) end)
    end
    for index = 1, #bodies do
        map(tostring(index), function() show(index) end)
    end
    for _, lhs in ipairs({ "q", "<C-c>", "<Esc>", "<leader>?" }) do
        map(lhs, close)
    end
end

return M
