require "nvchad.options"

-- Fallback to system compilers if CC/CXX env vars point to a removed toolchain
if vim.env.CC and vim.fn.executable(vim.env.CC) == 0 then
  vim.env.CC = nil
end
if vim.env.CXX and vim.fn.executable(vim.env.CXX) == 0 then
  vim.env.CXX = nil
end

-- Recognize Docker Compose files so docker_compose_language_service attaches
vim.filetype.add {
  filename = {
    ["docker-compose.yml"] = "yaml.docker-compose",
    ["docker-compose.yaml"] = "yaml.docker-compose",
    ["compose.yml"] = "yaml.docker-compose",
    ["compose.yaml"] = "yaml.docker-compose",
  },
  pattern = {
    [".*/docker%-compose%.[^/]+%.ya?ml"] = "yaml.docker-compose",
    [".*/compose%.[^/]+%.ya?ml"] = "yaml.docker-compose",
  },
}

-- local o = vim.o
-- o.cursorlineopt ='both' -- to enable cursorline!
