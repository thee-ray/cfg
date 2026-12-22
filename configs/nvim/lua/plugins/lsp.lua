return {
  {
    "williamboman/mason.nvim",
    opts = {},
  },
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      ensure_installed = { "lua_ls", "rust_analyzer" },
      -- Servers are enabled explicitly below.
      automatic_enable = false,
    },
  },
  {
    "neovim/nvim-lspconfig",
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })
      vim.lsp.config("lua_ls", {
        settings = {
          -- Lua is formatted by stylua (none-ls).
          Lua = { format = { enable = false } },
        },
      })
      vim.lsp.config("rust_analyzer", {
        settings = {
          ["rust-analyzer"] = {
            cargo = {
              allFeatures = true,
            },
            rustfmt = {
              -- Two-space indentation, overriding rustfmt's default of four.
              extraArgs = { "--config", "tab_spaces=2" },
            },
          },
        },
      })

      vim.lsp.enable({ "lua_ls", "rust_analyzer" })

      vim.keymap.set("n", "<leader>cf", vim.lsp.buf.format, { desc = "Format" })
      vim.keymap.set("n", "<leader>ch", vim.lsp.buf.hover, { desc = "Show hover information" })
      vim.keymap.set("n", "<leader>cn", vim.lsp.buf.rename, { desc = "Rename symbol" })
      vim.keymap.set("n", "<leader>cd", vim.lsp.buf.definition, { desc = "Go to definition" })
      vim.keymap.set("n", "<leader>cr", vim.lsp.buf.references, { desc = "Show references" })
      vim.keymap.set("n", "<leader>ci", vim.lsp.buf.implementation, { desc = "Go to implementations" })
      vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Show code actions" })
      vim.keymap.set("n", "<leader>ct", vim.lsp.buf.type_definition, { desc = "Show type definition" })
      vim.keymap.set("n", "<leader>ce", vim.diagnostic.open_float, { desc = "Show diagnostics" })
    end,
  },
}
