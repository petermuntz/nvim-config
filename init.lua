vim.g.mapleader = " "

vim.opt.cursorline = true

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
vim.opt.rtp:prepend(lazypath)

vim.g.have_nerd_font = true

vim.opt.number = true
vim.opt.relativenumber = true
---
vim.opt.termguicolors = true
vim.opt.updatetime = 200
--vim.opt.signcolumn = "yes" -- annoying column


-- Tablines
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true


-- Foces Neovim to reset UI backgrounds to "NONE" every time the file is swapped
vim.api.nvim_create_autocmd("ColorScheme", {
    pattern = "*",
    callback = function()
        local hl_groups = { "Normal", "NormalNC", "SignColumn", "MsgArea", "EndOfBuffer" }
        for _, group in ipairs(hl_groups) do
            vim.api.nvim_set_hl(0, group, { bg = "none", ctermbg = "none" })
        end
    end,
})



-- Move to next/previous buffer
vim.keymap.set('n', '<S-l>', ':bnext<CR>', { desc = 'Next buffer' })
vim.keymap.set('n', '<S-h>', ':bprevious<CR>', { desc = 'Prev buffer' })


-- Maps <Leader>+x to delete the current buffer
vim.keymap.set('n', '<leader>x', ':bdelete<CR>', { silent = true })


--- Cuda
vim.filetype.add({
    extension = {
        cu = "cuda",
        cuh = "cuda",
        -- HDL: Neovim does not detect these by default
        sv = "systemverilog",
        svh = "systemverilog",
        svi = "systemverilog",
        svp = "systemverilog",
        vh = "verilog",
    },
})

-- tree-sitter-systemverilog is a Verilog superset, so one parser serves both.
vim.treesitter.language.register("systemverilog", { "systemverilog", "verilog" })




require("lazy").setup({

    -- =========================
    -- MASON (LSP/tool installer)
    -- =========================
    {
        "williamboman/mason.nvim",
        config = function() require("mason").setup() end,
    },
    {
        "williamboman/mason-lspconfig.nvim",
        dependencies = { "mason.nvim", "neovim/nvim-lspconfig" },
        config = function()
            require("mason-lspconfig").setup({
                automatic_enable = false,
                ensure_installed = {
                    "pyright", "ruff", "ts_ls", "lua_ls", "jsonls", "yamlls", "terraformls", "clangd", "sqlls", "zls",
                    "gopls", "jdtls", "kotlin_language_server", "omnisharp", "bashls", "html", "cssls", "dockerls",
                    "marksman", "intelephense",
                    -- HDL: SystemVerilog language server + Verible formatter/linter
                    "slang-server", "verible",
                    -- NOTE: rust_analyzer is intentionally NOT auto-configured here;
                    -- rustaceanvim below owns it.
                },
            })
        end,
    },


    -- =========================
    -- LSP + CMP core
    -- =========================
    {
        "hrsh7th/nvim-cmp",
        dependencies = {
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",
            "hrsh7th/cmp-cmdline",
            "L3MON4D3/LuaSnip",
            "saadparwaiz1/cmp_luasnip",
            "rafamadriz/friendly-snippets", -- actual snippet content for LuaSnip
            "onsails/lspkind.nvim",         -- icons in completion menu
        },
        config = function()
            local cmp = require("cmp")
            local luasnip = require("luasnip")
            local lspkind = require("lspkind")

            require("luasnip.loaders.from_vscode").lazy_load()
            -- Local HDL snippets live in ~/.config/nvim/snippets (own manifest).
            require("luasnip.loaders.from_vscode").lazy_load({
                paths = { vim.fn.stdpath("config") .. "/snippets" },
            })
            luasnip.filetype_extend("cuda", { "cpp" }) -- CUDA gets C++ snippets too
            luasnip.filetype_extend("systemverilog", { "verilog" }) -- SV inherits Verilog snippets

            cmp.setup({
                snippet = {
                    expand = function(args)
                        luasnip.lsp_expand(args.body)
                    end,
                },
                mapping = cmp.mapping.preset.insert({
                    ["<CR>"] = cmp.mapping.confirm({ select = true }),
                    ["<Tab>"] = cmp.mapping.select_next_item(),
                    ["<S-Tab>"] = cmp.mapping.select_prev_item(),
                    ["<C-f>"] = cmp.mapping.scroll_docs(4),
                    ["<C-b>"] = cmp.mapping.scroll_docs(-4),
                    ["<C-e>"] = cmp.mapping.abort(),
                    ["<C-Space>"] = cmp.mapping.complete(),
                }),
                sources = cmp.config.sources({
                    { name = "nvim_lsp" },
                    { name = "luasnip" },
                }, {
                    { name = "buffer" },
                    { name = "path" },
                }),
                formatting = {
                    format = lspkind.cmp_format({ mode = "symbol_text", maxwidth = 50 }),
                },
            })

            -- Completion in command-line mode
            cmp.setup.cmdline(":", {
                mapping = cmp.mapping.preset.cmdline(),
                sources = cmp.config.sources({ { name = "path" } }, { { name = "cmdline" } }),
            })
            cmp.setup.cmdline({ "/", "?" }, {
                mapping = cmp.mapping.preset.cmdline(),
                sources = { { name = "buffer" } },
            })
        end,
    },


    -- =========================
    -- LSP signature help while typing args
    -- =========================
    {
        "ray-x/lsp_signature.nvim",
        event = "LspAttach",
        config = function()
            require("lsp_signature").setup({
                bind = true,
                floating_window = true,
                hint_enable = true,
            })
        end,
    },


    -- =========================
    -- LSP progress spinner
    -- =========================
    {
        "j-hui/fidget.nvim",
        event = "LspAttach",
        config = function() require("fidget").setup({}) end,
    },


    -- =========================
    -- Diagnostics list
    -- =========================
    {
        "folke/trouble.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        cmd = "Trouble",
        --[[ keys = {
            { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>",              desc = "Diagnostics (Trouble)" },
            { "<leader>xw", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer diagnostics" },
            { "<leader>xq", "<cmd>Trouble qflist toggle<cr>",                   desc = "Quickfix (Trouble)" },
        }, --]]
        config = function() require("trouble").setup({}) end,
    },


    -- =========================
    -- JSON/YAML schema validation
    -- =========================
    { "b0o/schemastore.nvim" },


    -- =========================
    -- Formatting on save
    -- =========================
    {
        "stevearc/conform.nvim",
        event = { "BufWritePre" },
        cmd = { "ConformInfo" },
        keys = {
            {
                "<leader>cf",
                function() require("conform").format({ async = true, lsp_fallback = true }) end,
                desc = "Format buffer",
            },
        },
        config = function()
            require("conform").setup({
                formatters_by_ft = {
                    python = { "ruff_format" },
                    rust = { "rustfmt" },
                    go = { "goimports", "gofmt" },
                    gomod = { "goimports", "gofmt" },
                    c = { "clang-format" },
                    cpp = { "clang-format" },
                    cuda = { "clang-format" },
                    lua = { "stylua" },
                    json = { "jq" },
                    -- HDL: Verible formatter (installed via Mason)
                    verilog = { "verible" },
                    systemverilog = { "verible" },
                },
                format_on_save = { timeout_ms = 500, lsp_fallback = true },
            })
        end,
    },


    -- =========================
    -- SYSTEMVERILOG / HDL
    -- =========================
    -- Design view + waveform integration for slang-server.
    -- No default keymaps: everything is driven by :SlangServer commands.
    --   :SlangServer hierarchy | searchHierarchy | selectActive
    --   :SlangServer setBuildFile build/compile.f | setTopLevel
    --   :SlangServer openWaveform build/top.fst | addToWaves
    {
        "hudson-trading/slang-server.nvim",
        lazy = false,
        dependencies = { "MunifTanjim/nui.nvim" },
        opts = {
            keymaps = { enable_defaults = false },
            search = { picker = "fzf-lua" },
        },
    },


    -- =========================
    -- LSP (native Neovim 0.11 API)
    -- =========================
    {
        "neovim/nvim-lspconfig",
        config = function()
            local capabilities = require("cmp_nvim_lsp").default_capabilities()

            -- Modified helper to accept an optional table of custom configurations
            local function setup(server, custom_config)
                local base_config = { capabilities = capabilities }

                -- Merge any specific server arguments passed into custom_config
                if custom_config then
                    base_config = vim.tbl_deep_extend("force", base_config, custom_config)
                end

                vim.lsp.config(server, base_config)
                vim.lsp.enable(server)
            end

            -- Standard Server Setups
            setup("pyright")
            setup("ruff") -- fast linting/import sorting; complements pyright's type checking
            setup("ts_ls")
            setup("lua_ls", {
                settings = {
                    Lua = {
                        diagnostics = { globals = { "vim" } },
                        workspace = {
                            checkThirdParty = false,
                        },
                    },
                },
            })
            setup("jsonls", {
                settings = {
                    json = {
                        schemas = require("schemastore").json.schemas(),
                        validate = { enable = true },
                    },
                },
            })
            setup("yamlls", {
                settings = {
                    yaml = { schemaStore = { enable = false, url = "" } },
                },
            })
            setup("terraformls")
            setup("sqlls")
            setup("zls")
            setup("gopls", {
                filetypes = { "go", "gomod", "gowork", "gotmpl" },
                settings = {
                    gopls = {
                        usePlaceholders = true,
                        staticcheck = true,
                        env = { GOTOOLCHAIN = "auto" },
                    },
                },
            })

            -- ==========================================
            --    RUST: handled entirely by rustaceanvim below.
            --    Do NOT call setup("rust_analyzer") here -- it will
            --    fight with rustaceanvim over the same LSP client.
            -- ==========================================

            -- ==========================================
            -- 1. CUDA / C++ SETUP
            -- ==========================================
            setup("clangd", {
                cmd = {
                    "clangd",
                    "--background-index",
                    "--clang-tidy",
                    "--header-insertion=iwyu",

                    -- Target the Turing architecture matching Colab's T4 GPU
                    -- "--cuda-gpu-arch=sm_75",
                    -- Force clangd to treat files explicitly as CUDA C++
                    -- "-x", "cuda",
                },
                -- Ensure clangd starts up when opening .cu or .cuh files
                filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
                capabilities = vim.tbl_deep_extend("force", capabilities, {
                    offsetEncoding = { "utf-16" },
                }),
            })

            -- ==========================================
            -- 2. SYSTEMVERILOG / VERILOG SETUP
            -- ==========================================
            -- slang-server gives full elaboration (parameters, widths, hierarchy).
            -- Verible is installed via Mason for formatting/linting only; do NOT
            -- also enable verible-verilog-ls or svls (duplicate diagnostics).
            setup("slang_server")
        end,
    },


    -- =========================
    -- RUST (rustaceanvim owns rust_analyzer)
    -- =========================
    {
        "mrcjkb/rustaceanvim",
        version = "^5",
        lazy = false,
        ft = { "rust" },
        config = function()
            vim.g.rustaceanvim = {
                server = {
                    default_settings = {
                        ["rust-analyzer"] = {
                            check = { command = "clippy" },
                            cargo = { features = "all" },
                            inlayHints = { lifetimeElisionHints = { enable = "always" } },
                        },
                    },
                    on_attach = function(_, bufnr)
                        local opts = { buffer = bufnr }
                        vim.keymap.set("n", "<leader>ca", function()
                            vim.cmd.RustLsp("codeAction")
                        end, opts)
                        vim.keymap.set("n", "K", function()
                            vim.cmd.RustLsp({ "hover", "actions" })
                        end, opts)
                        vim.keymap.set("n", "<leader>rr", function()
                            vim.cmd.RustLsp("runnables")
                        end, opts)
                        vim.keymap.set("n", "<leader>rd", function()
                            vim.cmd.RustLsp("debuggables")
                        end, opts)
                    end,
                },
            }
        end,
    },


    -- =========================
    -- Extra clangd tooling (inline type hints, symbol info)
    -- =========================
    {
        "p00f/clangd_extensions.nvim",
        ft = { "c", "cpp", "cuda" },
        config = function()
            require("clangd_extensions").setup({
                inlay_hints = { inline = true },
            })
        end,
    },


    -- =========================
    -- PYTHON VENV SELECTOR
    -- =========================
    {
        "linux-cultist/venv-selector.nvim",

        dependencies = {
            "neovim/nvim-lspconfig",
            "ibhagwan/fzf-lua",
        },

        ft = "python",

        opts = {
            options = {
                picker = "fzf-lua",
                search_timeout = 600,
            },

            search = {
                my_venvs = {
                    command =
                    "fdfind --hidden --no-ignore -t x '^python$' /home/peter --exclude .git --exclude node_modules --exclude target --exclude .cache --exclude site-packages 2>/dev/null",
                },
            },
        },

        keys = {
            { "<leader>vs", "<cmd>VenvSelect<cr>", desc = "Select venv" },
        },
    },



    -- =========================
    -- TREESITTER
    -- =========================

    {
        "nvim-treesitter/nvim-treesitter",
        build = ":TSUpdate",
        event = "VeryLazy",

        config = function()
            -- Part2 API: highlighting is native in Neovim 0.11+ (vim.treesitter.start());
            -- the plugin now only manages parser installation.
            require("nvim-treesitter").setup({})
            -- Language registration happens at the top of this file (before lazy).
        end,
    },


    -- =========================
    -- FUZZYFINDER
    -- =========================

    {
        "ibhagwan/fzf-lua",
        dependencies = { "nvim-tree/nvim-web-devicons" },

        config = function()
            local fzf = require("fzf-lua")

            vim.keymap.set("n", "<leader>ff", fzf.files)
            vim.keymap.set("n", "<leader>fg", fzf.live_grep)
            vim.keymap.set("n", "<leader>fr", fzf.oldfiles)
            vim.keymap.set("n", "<leader>f/", fzf.blines)
            vim.keymap.set("n", "<leader>fb", fzf.buffers)
            vim.keymap.set("n", "<leader>fd", fzf.diagnostics_document)
            vim.keymap.set("n", "<leader>fs", fzf.lsp_document_symbols)
            vim.keymap.set("n", "<leader>fw", fzf.lsp_workspace_symbols)

            -- [] Add git commits/branch finder ? //Would allow to switch quickly between diff version
            -- [] Add fzf with .db selector, and make lazysql open that selected db automatically

            fzf.setup({
                files = {
                    hidden = true,
                },
            })
        end,
    },


    -- =========================
    -- OIL
    -- =========================

    {
        "stevearc/oil.nvim",
        config = function()
            require("oil").setup({

                -- Keep the buffer hidden instead of wiping it
                buf_options = {
                    buflisted = false,
                    bufhidden = "hide",
                },

                view_options = {
                    -- Show files and directories that start with "."
                    show_hidden = true,
                },
            })
            vim.keymap.set("n", "-", "<CMD>Oil<CR>")
        end,
    },


    -- =========================
    -- LAZYGIT
    -- =========================

    {
        "kdheepak/lazygit.nvim",
        cmd = {
            "LazyGit",
            "LazyGitConfig",
            "LazyGitCurrentFile",
            "LazyGitFilter",
            "LazyGitFilterCurrentFile",
        },
        dependencies = {
            "nvim-lua/plenary.nvim",
        },
        keys = {
            {
                "<leader>lg",
                function()
                    local bufname = vim.api.nvim_buf_get_name(0)

                    if vim.startswith(bufname, "oil://") then
                        local path = bufname:gsub("^oil://", "")

                        local git_root = vim.fn.systemlist(
                            "git -C " .. vim.fn.shellescape(path) .. " rev-parse --show-toplevel"
                        )[1]

                        if git_root and git_root ~= "" then
                            vim.cmd("lcd " .. vim.fn.fnameescape(git_root))
                        end

                        vim.cmd("LazyGit")
                    else
                        vim.cmd("LazyGitCurrentFile")
                    end
                end,
                desc = "LazyGit",
            },
        },
    },


    -- =========================
    -- TOGGLETERM (lazydocker / lazysql / k9s)
    -- =========================

    {
        "akinsho/toggleterm.nvim",
        keys = {
            {
                "<leader>ld",
                function()
                    require("toggleterm.terminal").Terminal:new({
                        cmd = "lazydocker",
                        direction = "float",
                        close_on_exit = true,
                    }):toggle()
                end,
                desc = "Lazydocker",
            },
            {
                "<leader>ls",
                function()
                    require("toggleterm.terminal").Terminal:new({
                        cmd = "lazysql",
                        direction = "float",
                        close_on_exit = true,
                    }):toggle()
                end,
                desc = "Lazysql",
            },
            {
                "<leader>k9",
                function()
                    require("toggleterm.terminal").Terminal:new({
                        cmd = "k9s",
                        direction = "float",
                        close_on_exit = true,
                    }):toggle()
                end,
                desc = "K9s",
            },
        },
    },


    -- =========================
    -- LUALINE
    -- =========================

    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        config = function()
            require("lualine").setup({
                options = {
                    theme = "auto",
                    globalstatus = true,

                    -- Solid triangular arrows
                    section_separators = { left = '', right = '' },
                    -- Thin/open triangular arrows
                    component_separators = { left = '', right = '' },
                },
                sections = {
                    lualine_a = { "mode" },
                    lualine_b = { "branch", "diff" },
                    lualine_c = {
                        {
                            "buffers",
                            show_filename_only = true,
                            show_modified_status = true,
                            mode = 0,
                            padding = { left = 1, right = 1 },

                            separator = { left = "", right = "" },


                        },
                    },
                    lualine_x = { "diagnostics", "filetype" },
                    lualine_y = { "progress" },
                    lualine_z = { "location" },
                },
            })
        end,
    },


    -- =========================
    -- THEMERY
    -- =========================


    {
        "folke/tokyonight.nvim",
        lazy = false,
        priority = 1000,
    },
    {
        "catppuccin/nvim",
        name = "catppuccin",
        lazy = false,
    },
    {
        "rebelot/kanagawa.nvim",
        lazy = false,
    },
    {
        "ellisonleao/gruvbox.nvim",
        lazy = false,
    },
    {
        "rose-pine/neovim",
        name = "rose-pine",
        lazy = false,
    },
    {
        "sainnhe/everforest",
        lazy = false,
    },
    {
        "navarasu/onedark.nvim",
        lazy = false,
    },
    {
        "EdenEast/nightfox.nvim",
        lazy = false,
    },
    -- {
    --     "nyoom-engineering/oxocarbon.nvim",
    --     lazy = false,
    -- },
    {
        "Mofiqul/vscode.nvim",
        lazy = false,
    },
    {
        "Mofiqul/dracula.nvim",
        lazy = false,
    },
    {
        "sainnhe/gruvbox-material",
        lazy = false,
    },
    {
        "sainnhe/sonokai",
        lazy = false,
    },
    {
        "Everblush/nvim",
        name = "everblush",
        lazy = false,
    },
    {
        "shaunsingh/nord.nvim",
        lazy = false,
    },

    {
        "zaldih/themery.nvim",
        lazy = false,
        config = function()
            require("themery").setup({
                themes = {
                    "tokyonight",
                    "catppuccin",
                    "kanagawa",
                    "gruvbox",
                    "rose-pine",
                    "everforest",
                    "onedark",
                    "nightfox",
                    --                    "oxocarbon",
                    "vscode",
                    "dracula",
                    "gruvbox-material",
                    "sonokai",
                    "everblush",
                    "nord",
                },
                livePreview = true,
            })
        end,
    },

    {
        "sphamba/smear-cursor.nvim",
        opts = {},
    },

    --[[
    {
        "gen740/SmoothCursor.nvim",
        config = function()
            require("smoothcursor").setup()
        end,
    },
--]]
    --[[
    -- =========================
    -- DASHBOARD (snacks.nvim + animated globe)
    -- =========================

    {
        "folke/snacks.nvim",
        priority = 1000,
        lazy = false,
        ---@type snacks.Config
        opts = {
            terminal = {},
            dashboard = {
                preset = {
                    keys = {
                        { key = "f", desc = "Find file",    action = function() require("fzf-lua").files() end },
                        { key = "g", desc = "Find text",    action = function() require("fzf-lua").live_grep() end },
                        { key = "r", desc = "Recent files", action = function() require("fzf-lua").oldfiles() end },
                        { key = "n", desc = "New file",     action = ":ene | startinsert" },
                        {
                            key = "c",
                            desc = "Config",
                            action = function()
                                require("fzf-lua").files({
                                    cwd = vim.fn
                                        .stdpath("config")
                                })
                            end
                        },
                        { key = "q", desc = "Quit", action = ":qa" },
                    },
                },
                sections = {
                    { section = "terminal", gap = 1, padding = 1, width = 100, indent = -16, height = 26, cmd = "globe -snc3 -g20 -r30" },
                    { section = "keys",     gap = 1, padding = 1 },
                    { section = "startup" },
                },
            },
        },
    },
--]]
})


--[[

-- Disable mouse wheel scrolling only while the dashboard is showing
-- (protects the glorified globe pty + dashboard from accidental scroll)
do
    local grp = vim.api.nvim_create_augroup("dash_mouse", { clear = true })

    local function off()
        if vim.bo.filetype == "snacks_dashboard" then
            vim.opt.mouse = ""
        end
    end
    local function on()
        if vim.opt.mouse:get() == "" and vim.bo.filetype ~= "snacks_dashboard" then
            vim.opt.mouse = "a"
        end
    end

    vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "FileType" }, {
        group = grp,
        pattern = "*",
        callback = off,
    })
    vim.api.nvim_create_autocmd({ "BufLeave", "BufHidden", "BufUnload" }, {
        group = grp,
        pattern = "*",
        callback = on,
    })
end

--]]
--
-- Enable persistent undo
if vim.fn.has('persistent_undo') == 1 then
    -- Define the directory to store undo files
    local target_path = vim.fn.expand('~/.local/state/nvim/undo')

    -- Create the directory if it doesn't exist
    if vim.fn.isdirectory(target_path) == 0 then
        vim.fn.mkdir(target_path, 'p', 0700)
    end

    vim.opt.undodir = target_path
    vim.opt.undofile = true
end


-- =========================
-- TRANSPARENCY
-- =========================

local function set_transparency()
    local groups = {
        "Normal",
        "NormalNC",
        "NormalFloat",

        -- Line numbers
        "LineNr",
        "CursorLineNr",

        -- Sign/fold columns
        "SignColumn",
        "FoldColumn",

        -- Diagnostics
        "DiagnosticSignError",
        "DiagnosticSignWarn",
        "DiagnosticSignInfo",
        "DiagnosticSignHint",

        -- End of buffer / floating UI
        "EndOfBuffer",
        "FloatBorder",
    }

    for _, group in ipairs(groups) do
        vim.cmd("highlight " .. group .. " guibg=none")
    end
end

set_transparency()

vim.api.nvim_create_autocmd("ColorScheme", {
    callback = set_transparency,
})


-- =========================
-- Diagnostics UI
-- =========================

vim.diagnostic.config({
    virtual_text = {
        spacing = 2,
        prefix = "●",
    },

    signs = true,
    underline = true,
    update_in_insert = false,

    float = {
        border = "rounded",
        source = "always",
    },
})


-- =========================
-- LSP keymaps (global)
-- =========================

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local opts = { buffer = args.buf }
        local client = vim.lsp.get_client_by_id(args.data.client_id)

        -- Navigation
        vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
        vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
        vim.keymap.set("n", "gI", vim.lsp.buf.implementation, opts)
        vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
        vim.keymap.set("n", "<leader>D", vim.lsp.buf.type_definition, opts)

        -- Info
        vim.keymap.set("n", "K", vim.lsp.buf.hover, opts) -- overridden per-buffer for Rust by rustaceanvim
        vim.keymap.set("i", "<C-k>", vim.lsp.buf.signature_help, opts)

        -- Refactor / actions
        vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
        vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts)

        -- Diagnostics
        vim.keymap.set("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, opts)
        vim.keymap.set("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, opts)
        vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, opts)
        vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, opts)

        -- Inlay hints toggle (only if server supports it)
        if client and client:supports_method("textDocument/inlayHint") then
            -- off by default
            -- vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })

            vim.keymap.set("n", "<leader>ih", function()
                vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf }),
                    { bufnr = args.buf })
            end, opts)
        end

        -- Workspace
        vim.keymap.set("n", "<leader>wa", vim.lsp.buf.add_workspace_folder, opts)
        vim.keymap.set("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, opts)
    end,
})

-- autoread
vim.o.autoread = true

vim.api.nvim_create_autocmd({ "FocusGained", "TermLeave", "BufEnter", "CursorHold" }, {
    pattern = "*",
    command = "checktime",
})




--- All of this is Fixing LSP coloring
local function strip_bg(groups)
    for _, name in ipairs(groups) do
        local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
        if ok and next(hl) ~= nil then
            hl.bg = nil
            vim.api.nvim_set_hl(0, name, hl)
        end
    end
end

local function fix_virtual_text_bg()
    strip_bg({
        "LspInlayHint",
        "DiagnosticVirtualTextError",
        "DiagnosticVirtualTextWarn",
        "DiagnosticVirtualTextInfo",
        "DiagnosticVirtualTextHint",
        "DiagnosticVirtualTextOk",
    })
end

vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
        vim.schedule(fix_virtual_text_bg)
    end,
})

-- Catch the theme Themery already applied during lazy.setup()
vim.schedule(fix_virtual_text_bg)


--- Fixing Inline Hints jumping while typing
vim.api.nvim_create_autocmd("InsertEnter", {
    callback = function(args)
        vim.lsp.inlay_hint.enable(false, { bufnr = args.buf })
    end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
    callback = function(args)
        vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
    end,
})
