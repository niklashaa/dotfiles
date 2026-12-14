return {
  'stevearc/conform.nvim',
  opts = {
    notify_on_error = false,
    format_on_save = {
      format_after_save = true,
      timeout_ms = 3000,
      lsp_fallback = true,
    },

    formatters_by_ft = {
      lua = { 'stylua' },
      json = { 'fixjson' },
      julia = { 'julials' },
      -- sql = { 'sqlfmt', 'sql-formatter' },
      -- sql = { 'pg_format' },
      -- yaml = { 'prettierd' },
      -- markdown = { 'prettierd' },
      -- html = { 'htmlbeautifier' },
      -- Sub-list to tell conform to run *until* a formatter is found.
      javascript = { 'eslint_d' },
      typescript = { 'eslint_d' },
      vue = { 'eslint_d' },
      php = { 'pint_compose' },
    },

    formatters = {
      -- No PHP on the host: run the project's Pint inside the compose `php` service, which
      -- mounts the project root, so the root-relative path is valid in the container too.
      -- Container down = silent no-op (notify_on_error = false).
      pint_compose = {
        command = 'docker',
        args = function(_, ctx)
          local root = vim.fs.root(ctx.dirname, 'docker-compose.yml')
          return { 'compose', 'exec', '-T', 'php', 'vendor/bin/pint', '--quiet', vim.fs.relpath(root, ctx.filename) }
        end,
        stdin = false,
        cwd = function(_, ctx)
          return vim.fs.root(ctx.dirname, 'docker-compose.yml')
        end,
        require_cwd = true,
        condition = function(_, ctx)
          return vim.fs.root(ctx.dirname, { 'vendor/bin/pint' }) ~= nil
        end,
      },
    },
  },
}
