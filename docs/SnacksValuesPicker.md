# Snacks values picker

`SnacksValuesPicker` opens a searchable list of strings and inserts one or more
values into the buffer and cursor position that were current when it opened.
It requires [snacks.nvim](https://github.com/folke/snacks.nvim) and does not
require a MetaFly database.

```lua
require("MetaFly.picker.SnacksValuesPicker").open({ "apple", "pear", "plum" })
```

For a YAML-defined values picker, the view's `description` is used as the
title. Direct callers can pass an optional title as the second argument; when
the title is missing or empty, it defaults to `Values`.

Use the normal Snacks picker controls to filter the list. Press `Tab` or
`Shift-Tab` to mark values. Marked values are inserted in selection order;
if none are marked, the highlighted value is used. Identical values can be
marked independently. Escape cancels without changing the buffer.
The list window shows a shortcut legend; press `F1` in the input or list window
to open the full keyboard help, including when the window is too narrow to show
the whole legend.

- `Enter` inserts values separated by `, `, for example `apple, pear`.
- `Ctrl-J` inserts a JSON array, for example `[ "apple", "pear" ]`.
- `Ctrl-X` inserts Markdown list items, one per line, for example:

  ```markdown
  - apple
  - pear
  ```

- `Ctrl-N` inserts numbered list items, one per line, for example:

  ```markdown
  1. apple
  2. pear
  ```

Insertion is characterwise at the saved cursor position: text before the cursor
stays before the first value, and text after it stays after the last value. Start
at the beginning of an empty line if the Markdown items should occupy complete
lines. The saved position is a byte offset; it is not tracked if the original
buffer is edited while the picker is open. If the original buffer is unavailable
or cannot be changed, an error is reported instead.

Values must be single-line strings. An empty list or a confirmation without an
item produces a warning; invalid values produce an error.
