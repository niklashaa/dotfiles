return {
  'nvim-telescope/telescope.nvim',
  event = 'VimEnter',
  version = '*',
  dependencies = {
    'nvim-lua/plenary.nvim',
    {
      'nvim-telescope/telescope-fzf-native.nvim',
      build = 'make',
    },
    'nvim-telescope/telescope-live-grep-args.nvim',
    { 'nvim-telescope/telescope-ui-select.nvim' },

    -- Useful for getting pretty icons, but requires a Nerd Font.
    { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
  },
  config = function()
    -- Open a window that shows you all of the keymaps for the current Telescope picker
    --  - Insert mode: <c-/>
    --  - Normal mode: ?

    -- See `:help telescope` and `:help telescope.setup()`
    require('telescope').setup {
      defaults = {
        layout_config = { width = 0.9, height = 0.9 },
      },
      -- File column: 50 wide, middle dirs to one letter (app/S/O/P/SignedContractPdfBuilder.php)
      pickers = {
        lsp_incoming_calls = { fname_width = 50, path_display = { shorten = { len = 1, exclude = { 1, -1 } } } },
        lsp_references = { fname_width = 50, path_display = { shorten = { len = 1, exclude = { 1, -1 } } } },
      },
      extensions = {
        ['ui-select'] = {
          require('telescope.themes').get_dropdown(),
        },
        live_grep_args = {
          auto_quoting = false,
        },
      },
    }

    require('telescope').load_extension 'fzf'
    require('telescope').load_extension 'ui-select'
    require('telescope').load_extension 'live_grep_args'

    -- See `:help telescope.builtin`
    local builtin = require 'telescope.builtin'
    local extensions = require('telescope').extensions
    local live_grep_args_shortcuts = require 'telescope-live-grep-args.shortcuts'
    vim.keymap.set('n', '<c-p>', builtin.find_files, { desc = '[S]earch [F]iles' })
    vim.keymap.set('n', '<c-g>', builtin.git_files, { desc = '[S]earch [F]iles' })
    vim.keymap.set('n', '<leader>sg', extensions.live_grep_args.live_grep_args, { desc = '[S]earch by [G]rep' })
    vim.keymap.set('v', '<leader>sg', live_grep_args_shortcuts.grep_visual_selection, { desc = '[S]earch by [G]rep' })
    vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
    vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
    vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
    -- vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
    vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
    vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
    vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
    vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })

    -- Slightly advanced example of overriding default behavior and theme
    vim.keymap.set('n', '<leader>/', function()
      -- You can pass additional configuration to Telescope to change the theme, layout, etc.
      builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
        winblend = 10,
        previewer = false,
      })
    end, { desc = '[/] Fuzzily search in current buffer' })

    -- It's also possible to pass additional configuration options.
    -- See `:help telescope.builtin.live_grep()` for information about particular keys
    vim.keymap.set('n', '<leader>s/', function()
      builtin.live_grep {
        grep_open_files = true,
        prompt_title = 'Live Grep in Open Files',
      }
    end, { desc = '[S]earch [/] in Open Files' })

    -- Shortcut for searching your Neovim configuration files
    vim.keymap.set('n', '<leader>sn', function()
      builtin.find_files { cwd = vim.fn.stdpath 'config' }
    end, { desc = '[S]earch [N]eovim files' })
  end,
}
