if vim.g.loaded_maiv then
  return
end
vim.g.loaded_maiv = true

vim.api.nvim_create_user_command("MaivChat", function()
  require("maiv.chat").toggle()
end, { desc = "Toggle maiv AI chat" })

vim.api.nvim_create_user_command("MaivToggle", function()
  require("maiv.chat").toggle()
end, { desc = "Toggle maiv AI chat" })

vim.api.nvim_create_user_command("MaivNavJump", function()
  require("maiv.nav").jump()
end, { desc = "Jump to symbol via picker" })
