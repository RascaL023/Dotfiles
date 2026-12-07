local M = {}

local function project_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)

  return vim.fs.root(name, { ".git", "pom.xml", "build.gradle", "mvnw", "gradlew" })
    or vim.fs.dirname(name)
end

local function workspace_dir(root)
  local project = vim.fn.fnamemodify(root, ":t")
  local hash = vim.fn.sha256(root):sub(1, 8)

  return vim.fn.stdpath("data") .. "/jdtls-workspace/" .. project .. "-" .. hash
end

local function lombok_agent()
  local jar = vim.fn.stdpath("data") .. "/mason/packages/jdtls/lombok.jar"

  if vim.fn.filereadable(jar) == 0 then
    return nil
  end

  return "--jvm-arg=-javaagent:" .. jar
end

function M.start()
  if require("lsp.toggle").is_filetype_disabled("java") then
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local root = project_root(bufnr)
  local cmd = { "jdtls", "-data", workspace_dir(root) }
  local agent = lombok_agent()

  if agent then
    cmd[#cmd + 1] = agent
  end

  require("jdtls").start_or_attach({
    cmd = cmd,
    root_dir = root,
    capabilities = require("lsp.capabilities").make_client_capabilities(),
    settings = {
      java = {
        contentProvider = { preferred = "fernflower" },
        completion = {
          favoriteStaticMembers = {
            "org.springframework.*",
            "org.springframework.boot.*",
          },
        },
        sources = {
          organizeImports = {
            starThreshold = 9999,
            staticStarThreshold = 9999,
          },
        },
        configuration = {
          runtimes = {},
        },
        eclipse = {
          downloadSources = true,
        },
        maven = {
          downloadSources = true,
        },
      },
    },
    init_options = {
      bundles = {},
      extendedClientCapabilities = {
        classFileContentsSupport = true,
      },
    },
  })
end

return M
