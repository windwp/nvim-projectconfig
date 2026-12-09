---@class NvimProjectConfig.ProjectConfig
---@field config string|function
---@field path string

---@class NvimProjectConfig
local M = {}

---@class NvimProjectConfigOpts
---@field autocmd? boolean
---@field project_config? NvimProjectConfig.ProjectConfig[]
---@field project_dir? string
---@field silent? boolean
local config = {
  autocmd = true,
  project_config = {},
  project_dir = vim.fs.joinpath(vim.fn.stdpath("config"), "projects") .. "/",
  silent = true,
}

---@param opts? NvimProjectConfigOpts
function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
  if config.project_dir:sub(-1) ~= "/" then
    config.project_dir = config.project_dir .. "/"
  end
  if config.autocmd then
    vim.api.nvim_create_autocmd("DirChanged", {
      group = vim.api.nvim_create_augroup("NvimProjectConfig", { clear = true }),
      pattern = "*",
      callback = function()
        M.load_project_config()
      end,
    })
  end
  M.load_project_config()
end

---@param file_path string
local function execute(file_path)
  if not file_path then
    return false
  end

  file_path = vim.fn.expand(file_path)
  if vim.fn.filereadable(file_path) == 1 then
    if config.silent == false then
      vim.schedule(function()
        vim.notify("[project-config] - " .. vim.fn.fnamemodify(file_path, ":t:r"))
      end)
    end
    if file_path:match("%.vim$") or file_path:match("%.lua$") then
      vim.cmd.source({ args = { vim.fn.fnameescape(file_path) } })
      return true
    end
  end
  return false
end

---@return boolean success
local function load_from_directory()
  config.project_dir = vim.fn.expand(config.project_dir)
  if vim.fn.isdirectory(config.project_dir) == 0 then
    vim.fn.mkdir(config.project_dir, "p")
  end
  if execute(M.get_config_by_ext("lua")) then
    return true
  end
  if execute(M.get_config_by_ext("vim")) then
    return true
  end
  return false
end

---@return boolean success
local function load_from_config()
  local uv = vim.uv or vim.loop
  local cwd = uv.cwd() or vim.fn.getcwd()
  for _, item in pairs(config.project_config) do
    local match = cwd:match(item.path) --[[@as string|nil]]
    local cfg = item.config
    if cwd == item.path or (match and match:len() > 1) then
      if type(cfg) == "function" then
        item.config()
        return true
      end
      if type(cfg) == "string" then
        execute(cfg)
        return true
      end
    end
  end
  return false
end

---@param opts? NvimProjectConfigOpts
function M.load_project_config(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
  if not load_from_directory() then
    load_from_config()
  end
end

function M.edit_project_config()
  local conf = M.get_config_by_ext("vim")
  if vim.fn.filereadable(conf) == 1 then
    vim.cmd.edit({ args = { vim.fn.fnameescape(conf) } })
  elseif M.get_config_by_ext("lua") then
    vim.cmd.edit({ args = { vim.fn.fnameescape(M.get_config_by_ext("lua")) } })
  else
    vim.cmd.edit()
  end
end

---get any config file with extension
---@return string|nil config
function M.get_config_by_ext(ext)
  local uv = vim.uv or vim.loop
  local rootFolder = vim.fn.fnamemodify(uv.cwd(), ":p:h:t")
  return config.project_dir .. rootFolder .. "." .. ext
end

---@return table|nil data json setting
function M.load_json()
  local jsonfile = M.get_config_by_ext("json")
  if vim.fn.filereadable(jsonfile) == 1 then
    local f = assert(io.open(jsonfile, "r"))
    local data = f:read("*a")
    f:close()
    if data then
      local check, jdata = pcall((vim.json and vim.json.decode or vim.fn.json_decode), data)
      if check and jdata then
        return jdata
      end
    end
  end
end

---@param json_table table
function M.save_json(json_table)
  local jsonfile = M.get_config_by_ext("json")
  local fp = assert(io.open(jsonfile, "w"))
  fp:write((vim.json and vim.json.encode or vim.fn.json_encode)(json_table))
  fp:close()
end

return M
