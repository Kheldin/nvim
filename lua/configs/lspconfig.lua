require("nvchad.configs.lspconfig").defaults()

local util = require "lspconfig.util"
local ok_schemastore, schemastore = pcall(require, "schemastore")

if ok_schemastore then
  vim.lsp.config("jsonls", {
    settings = {
      json = {
        schemas = schemastore.json.schemas(),
        validate = { enable = true },
      },
    },
  })

  vim.lsp.config("yamlls", {
    settings = {
      yaml = {
        schemaStore = {
          enable = false,
          url = "",
        },
        schemas = schemastore.yaml.schemas(),
      },
    },
  })
end

-- Find non-Deno JS/TS project root
local function find_ts_root(bufnr)
  local root_markers = { { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }, { ".git" } }
  local deno_root = vim.fs.root(bufnr, { "deno.json", "deno.jsonc" })
  local deno_lock_root = vim.fs.root(bufnr, { "deno.lock" })
  local project_root = vim.fs.root(bufnr, root_markers)
  if deno_lock_root and (not project_root or #deno_lock_root > #project_root) then
    return nil
  end
  if deno_root and (not project_root or #deno_root >= #project_root) then
    return nil
  end
  return project_root or vim.fn.getcwd()
end

-- Cache TypeScript 7+ binary lookup per project root
local ts7_cache = {}
local function find_ts7_bin(root)
  if ts7_cache[root] ~= nil then
    return ts7_cache[root] or nil
  end
  for _, bin in ipairs {
    vim.fs.joinpath(root, "node_modules/.bin/tsc"),
    vim.fs.joinpath(root, "node_modules/.bin/tsgo"),
    "tsc",
    "tsgo",
  } do
    if vim.fn.executable(bin) == 1 then
      local out = vim.system({ bin, "--version" }, { text = true }):wait()
      local ver = vim.version.parse(out.stdout or "")
      if out.code == 0 and ver and ver.major >= 7 then
        ts7_cache[root] = bin
        return bin
      end
    end
  end
  ts7_cache[root] = false
  return nil
end

-- Use native TypeScript 7 LSP when available, otherwise fall back to vtsls
vim.lsp.config("tsc", {
  cmd = function(dispatchers, config)
    local root = (config or {}).root_dir
    local cmd = (root and find_ts7_bin(root)) or "tsc"
    return vim.lsp.rpc.start({ cmd, "--lsp", "--stdio" }, dispatchers)
  end,
  root_dir = function(bufnr, on_dir)
    local root = find_ts_root(bufnr)
    if root and find_ts7_bin(root) then
      on_dir(root)
    end
  end,
})

vim.lsp.config("vtsls", {
  root_dir = function(bufnr, on_dir)
    local root = find_ts_root(bufnr)
    if root and not find_ts7_bin(root) then
      on_dir(root)
    end
  end,
})

-- Only attach oxlint when the project uses it AND the binary is executable
vim.lsp.config("oxlint", {
  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    local root_markers = util.insert_package_json(
      { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts" },
      { "oxlint", "vite%-plus" },
      fname
    )
    local found = vim.fs.find(root_markers, { path = fname, upward = true })[1]
    if not found then
      return
    end
    local root = vim.fs.dirname(found)
    local local_bin = vim.fs.joinpath(root, "node_modules/.bin/oxlint")
    if vim.fn.executable(local_bin) == 1 or vim.fn.executable("oxlint") == 1 then
      on_dir(root)
    end
  end,
})

-- Only attach tailwindcss in projects that actually use Tailwind
vim.lsp.config("tailwindcss", {
  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    local root_files = {
      "tailwind.config.js",
      "tailwind.config.cjs",
      "tailwind.config.mjs",
      "tailwind.config.ts",
      "postcss.config.js",
      "postcss.config.cjs",
      "postcss.config.mjs",
      "postcss.config.ts",
    }
    root_files = util.insert_package_json(root_files, "tailwindcss", fname)
    local found = vim.fs.find(root_files, { path = fname, upward = true })[1]
    if found then
      on_dir(vim.fs.dirname(found))
    end
  end,
})

-- Project-local LSPs (resolved automatically from node_modules/.bin)
vim.lsp.enable { "tsc", "oxlint" }

-- Global / Mason-managed LSPs (enabled only when installed to avoid startup warnings)
local optional_servers = {
  vtsls = "vtsls",
  html = "vscode-html-language-server",
  cssls = "vscode-css-language-server",
  tailwindcss = "tailwindcss-language-server",
  jsonls = "vscode-json-language-server",
  yamlls = "yaml-language-server",
  dockerls = "docker-langserver",
  docker_compose_language_service = "docker-compose-langserver",
  prismals = "prisma-language-server",
  clangd = "clangd",
}

for server, bin in pairs(optional_servers) do
  if vim.fn.executable(bin) == 1 then
    vim.lsp.enable(server)
  end
end

-- read :h vim.lsp.config for changing options of lsp servers
