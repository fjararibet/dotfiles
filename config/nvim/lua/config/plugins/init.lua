-- vim-sleuth and vim-python-pep8-indent initialize from their plugin scripts.
require('which-key').setup {}

require('render-markdown').setup {}
vim.keymap.set('n', '<leader>tm', '<cmd>RenderMarkdown toggle<CR>', { desc = '[T]oggle [M]arkdown rendering' })
