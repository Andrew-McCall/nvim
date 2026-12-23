local M = {}

local closers = { ["("] = ")", ["["] = "]", ["{"] = "}", ["<"] = ">", ['"'] = '"', ["'"] = "'", ["`"] = "`" }
local closes_before = " \t;:.,=}])>"
local left = "<C-g>U<Left>"
local right = "<C-g>U<Right>"
local word_class = 2
local markup = { html = true, xml = true }

local function around_cursor()
    local line = vim.api.nvim_get_current_line()
    local column = vim.api.nvim_win_get_cursor(0)[2]
    return line:sub(column, column), line:sub(column + 1, column + 1)
end

local function off()
    return vim.bo.buftype == "prompt"
end

local function room_to_close(next)
    return next == "" or closes_before:find(next, 1, true) ~= nil
end

local function inside_empty_pair()
    local previous, next = around_cursor()
    return previous ~= "" and closers[previous] == next
end

-- "<" is also less-than, so it only pairs where a generic can start: Vec<, ::<.
local function opens_pair(char, previous)
    if char ~= "<" or markup[vim.bo.filetype] then
        return true
    end
    return previous == ":" or vim.fn.charclass(previous) == word_class
end

local function open(char)
    return function()
        local previous, next = around_cursor()
        if off() or not room_to_close(next) or not opens_pair(char, previous) then
            return char
        end
        return char .. closers[char] .. left
    end
end

local function close(char)
    return function()
        local _, next = around_cursor()
        if not off() and next == char then
            return right
        end
        return char
    end
end

local function quote(char)
    return function()
        local previous, next = around_cursor()
        if off() then
            return char
        end
        if next == char then
            return right
        end
        -- A Rust lifetime ('a) has no closing quote.
        local lifetime = char == "'" and vim.bo.filetype == "rust"
        local joins_text = previous == char or previous == "\\" or vim.fn.charclass(previous) == word_class
        if lifetime or joins_text or not room_to_close(next) then
            return char
        end
        return char .. char .. left
    end
end

local function backspace()
    if not off() and inside_empty_pair() then
        return "<BS><Del>"
    end
    return "<BS>"
end

function M.newline()
    local previous, next = around_cursor()
    if not off() and previous ~= next and inside_empty_pair() then
        return "<CR><C-o>O"
    end
    return "<CR>"
end

function M.setup()
    for opener, closer in pairs(closers) do
        if opener == closer then
            vim.keymap.set("i", opener, quote(opener), { expr = true })
        else
            vim.keymap.set("i", opener, open(opener), { expr = true })
            vim.keymap.set("i", closer, close(closer), { expr = true })
        end
    end
    vim.keymap.set("i", "<BS>", backspace, { expr = true })
end

return M
