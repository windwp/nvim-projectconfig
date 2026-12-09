if vim.g.nvim_projectconfig_loaded == 1 then
  return
end
vim.g.nvim_projectconfig_loaded = 1

vim.api.nvim_create_user_command("EditProjectConfig", function()
  require("nvim-projectconfig").edit_project_config()
end, {})
