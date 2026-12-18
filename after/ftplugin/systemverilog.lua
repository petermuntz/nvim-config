-- HDL house style: 2-space indent (global default is 4).
-- Loaded after Neovim's built-in ftplugin/systemverilog.vim.
local opts = {
    tabstop = 2,
    shiftwidth = 2,
    softtabstop = 2,
    expandtab = true,
    commentstring = "// %s",
}
for name, value in pairs(opts) do
    vim.opt_local[name] = value
end

local undo = "setlocal tabstop< shiftwidth< softtabstop< expandtab< commentstring<"
if vim.b.undo_ftplugin then
    vim.b.undo_ftplugin = vim.b.undo_ftplugin .. " | " .. undo
else
    vim.b.undo_ftplugin = undo
end
