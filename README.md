# mark_ring.nvim

A Neovim plugin that implements the Emacs mark ring, letting you jump back to
previous locations of the special mark.

The special mark defaults to "m". Whenever you set the special mark ("mm"), it
sets, but also pushes the last value onto the mark stack. Both pop_mark and
swap_point_and_mark will jump you back to the mark location, with "pop" popping
a location from the mark stack into m, and "swap" placing the mark where you
previously were.

## Installation

### Using vim.pack (Neovim's built-in package manager)

```lua
vim.pack.add({ src = "https://github.com/stuglaser/mark_ring.nvim" })
require("mark_ring").setup({
  mark_letter = 'm',
  max_stack_size = 50,
  notify = true
})
```

### Using lazy.nvim

```lua
{
  "stuglaser/mark_ring.nvim",
  config = function()
    require("mark_ring").setup({
      mark_letter = 'm',
      max_stack_size = 50,
      notify = true
    })
  end
}
```

## Configuration

Setup the plugin with your preferred options:

```lua
require('mark_ring').setup({
  mark_letter = 'm',      -- Which mark letter to use (default: 'm')
  max_stack_size = 50,    -- Maximum number of positions to store (default: 50)
  notify = true           -- Show notifications for operations (default: true)
})
```

### Default Configuration

```lua
{
  mark_letter = 'm',
  max_stack_size = 50,
  notify = true
}
```

## Usage

### Basic Workflow

1. **Set a mark** at your current position with `mm`
2. **Navigate** elsewhere in your buffer
3. **Swap** between current position and mark with `<leader>'`
4. **Pop** through your mark history with `<leader>m<Space>`

### Recommended Keybindings

```lua
local mark_ring = require('mark_ring')

vim.keymap.set('n', 'mm', mark_ring.set_mark_with_push, { desc = "Set mark m (with stack push)" })
vim.keymap.set('n', "<leader>'", mark_ring.swap_point_and_mark, { desc = "Swap point and mark" })
vim.keymap.set('n', '<leader>m<Space>', mark_ring.pop_mark, { desc = "Pop mark" })
vim.keymap.set('n', '<leader>mp', mark_ring.pop_penultimate_mark, { desc = "Pop penultimate mark" })
```

