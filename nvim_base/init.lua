-- Initialize lazy.vim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
vim.opt.rtp:prepend(lazypath)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- optionts
vim.opt.relativenumber = true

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
    -- the colorscheme should be available when starting Neovim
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
      "nvim-telescope/telescope.nvim", version = "*",
      dependencies = {
        "nvim-lua/plenary.nvim",
        -- optional but recommended
        { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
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
    { "tpope/vim-sleuth" },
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
  },
  -- Configure any other settings here. See the documentation for more details.
  -- colorscheme that will be used when installing plugins.
  install = { colorscheme = { "habamax" } },
  -- automatically check for plugin updates
  checker = { enabled = true },
})

