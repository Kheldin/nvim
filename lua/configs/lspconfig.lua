require("nvchad.configs.lspconfig").defaults()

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

-- Project-local LSPs (resolved automatically from node_modules/.bin)
vim.lsp.enable { "tsc", "oxlint" }

-- Global / Mason-managed LSPs (enabled only when installed to avoid startup warnings)
local optional_servers = {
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
