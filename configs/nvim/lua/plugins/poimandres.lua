return {
  "olivercederborg/poimandres.nvim",
  -- Load the colorscheme first, before other plugins.
  lazy = false,
  priority = 1000,
  config = function()
    require("poimandres").setup({
      dim_nc_background = true,
      disable_background = true,
    })

    vim.cmd.colorscheme("poimandres")
  end,
}
