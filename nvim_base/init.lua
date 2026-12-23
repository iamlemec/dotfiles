-- Initialize lazy.vim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
vim.opt.rtp:prepend(lazypath)

-- This is also a good place to setup other settings (vim.opt)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- optionts
vim.opt.relativenumber = true
vim.opt.mousemodel = "extend"

-- use system clipboard
vim.opt.clipboard = "unnamedplus"

-- keybindings
vim.keymap.set("n", "<leader>c", "gcc", { remap = true })

-- set use system clipboard
vim.opt.clipboard = "unnamedplus"

-- set terminal title
vim.opt.title = true
vim.opt.titlestring = "%{fnamemodify(getcwd(), ':t')} — %t"

-- clear search
vim.keymap.set('n', '<Esc>', '<cmd>noh<CR>', { desc = 'Clear search highlight' })

-- type warnings
vim.diagnostic.config({
  virtual_text = false,
  virtual_lines = { current_line = true },
})

-- Setup lazy.nvim
require("lazy").setup({
  spec = {
    {
      "nyoom-engineering/oxocarbon.nvim",
      lazy = false, -- make sure we load this during startup if it is your main colorscheme
      priority = 1000, -- make sure to load this before all the other start plugins
      config = function()
        -- load the colorscheme here
        vim.cmd([[colorscheme oxocarbon]])
      end,
    },
    {
      "nvim-telescope/telescope.nvim",
      version = "*",
      dependencies = {
        "nvim-lua/plenary.nvim",
        {
          "nvim-telescope/telescope-fzf-native.nvim",
          build = "make",
        },
      },
      keys = {
        {
          "<leader>ff",
          function() require("telescope.builtin").find_files() end,
          desc = "Telescope find files",
        },
        {
          "<leader>fb",
          function() require("telescope.builtin").buffers() end,
          desc = "Telescope buffers",
        },
        {
          "<leader>fg",
          function() require("telescope.builtin").live_grep() end,
          desc = "Telescope live grep",
        },
      },
    },
    {
      "tpope/vim-sleuth"
    },
    {
      "folke/flash.nvim",
      keys = {
        {
          "s",
          mode = { "n", "x", "o" },
          function() require("flash").jump() end,
          desc = "Flash"
        },
      },
    },
    {
      "lewis6991/gitsigns.nvim",
      event = { "BufReadPre", "BufNewFile" },
      opts = {
        current_line_blame = true,
      },
    },
    {
      "neovim/nvim-lspconfig",
      event = { "BufReadPre", "BufNewFile" },
      dependencies = {
        { "mason-org/mason.nvim", opts = {} },
        { "mason-org/mason-lspconfig.nvim", opts = { ensure_installed = { "ts_ls" } } },
      },
      config = function()
        local hints = {
          includeInlayParameterNameHints = "all",
          includeInlayParameterNameHintsWhenArgumentMatchesName = false,
          includeInlayFunctionParameterTypeHints = true,
          includeInlayVariableTypeHints = true,
          includeInlayVariableTypeHintsWhenTypeMatchesName = false,
          includeInlayPropertyDeclarationTypeHints = true,
          includeInlayFunctionLikeReturnTypeHints = true,
          includeInlayEnumMemberValueHints = true,
        }

        vim.lsp.config("ts_ls", {
          settings = {
            typescript = { inlayHints = hints },
            javascript = { inlayHints = hints },
          },
        })

        vim.lsp.enable("ts_ls")

        vim.lsp.config("lua_ls", {
          settings = {
            Lua = {
              diagnostics = {
                globals = { "vim", "hl" },
              },
            },
          },
        })
      end,
      keys = {
        {
          "<leader>th",
          function()
            vim.lsp.inlay_hint.enable(
              not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }),
              { bufnr = 0 }
            )
          end,
          desc = "Toggle inlay hints",
        },
      },
    },
    {
      "nvim-lualine/lualine.nvim",
      dependencies = {
        "nvim-tree/nvim-web-devicons",
      },
      event = "VeryLazy",
      config = function(_, opts) require("lualine").setup(opts) end,
    },
    {
      "airblade/vim-gitgutter",
    },
  },
  -- automatically check for plugin updates
  checker = { enabled = true },
})

