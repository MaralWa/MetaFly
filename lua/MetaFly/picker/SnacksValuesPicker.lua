local SnacksValuesPicker = {}

---@param values string[]
---@param title? string
SnacksValuesPicker.open = function(values, title)
	if type(values) ~= "table" then
		vim.notify("Values must be a list of strings", vim.log.levels.ERROR)
		return
	end

	local items = {}
	for index, value in ipairs(values) do
		if type(value) ~= "string" or value:find("[\r\n]") then
			vim.notify("Values must be single-line strings", vim.log.levels.ERROR)
			return
		end
		table.insert(items, { text = value, _select_key = tostring(index) })
	end
	if #items == 0 then
		vim.notify("No values available for picker", vim.log.levels.WARN)
		return
	end

	local buffer = vim.api.nvim_get_current_buf()
	local cursor = vim.api.nvim_win_get_cursor(0)

	local function insert(picker, item, format)
		local selected = picker:selected()
		if #selected == 0 and item then
			selected = { item }
		end
		if #selected == 0 then
			vim.notify("No value selected", vim.log.levels.WARN)
			return
		end

		local lines = {}
		for index, selectedItem in ipairs(selected) do
			local value = selectedItem.text
			if format == "json" then
				value = vim.json.encode(value)
			elseif format == "markdown" then
				value = "- " .. value
			elseif format == "numbered" then
				value = index .. ". " .. value
			end
			table.insert(lines, value)
		end
		if format == "json" then
			lines = { "[ " .. table.concat(lines, ", ") .. " ]" }
		elseif format == "comma" then
			lines = { table.concat(lines, ", ") }
		end

		picker:close()
		if not vim.api.nvim_buf_is_valid(buffer) or not vim.api.nvim_buf_is_loaded(buffer) then
			vim.notify("The original buffer is no longer available", vim.log.levels.ERROR)
			return
		end
		local ok, err =
			pcall(vim.api.nvim_buf_set_text, buffer, cursor[1] - 1, cursor[2], cursor[1] - 1, cursor[2], lines)
		if not ok then
			vim.notify("Failed to insert selected values: " .. tostring(err), vim.log.levels.ERROR)
		end
	end

	Snacks.picker.pick({
		title = type(title) == "string" and title ~= "" and title or "Values",
		items = items,
		format = "text",
		preview = "none",
		layout = { hidden = { "preview" } },
		confirm = function(picker, item)
			insert(picker, item, "comma")
		end,
		actions = {
			insert_markdown = function(picker, item)
				insert(picker, item, "markdown")
			end,
			insert_json = function(picker, item)
				insert(picker, item, "json")
			end,
			insert_numbered = function(picker, item)
				insert(picker, item, "numbered")
			end,
		},
		win = {
			input = {
				keys = {
					["<F1>"] = { "toggle_help_input", mode = { "n", "i" }, desc = "Show keyboard help" },
					["<CR>"] = { "confirm", mode = { "n", "i" }, desc = "Insert comma-separated values" },
					["<c-x>"] = { "insert_markdown", mode = { "n", "i" }, desc = "Insert Markdown list" },
					["<c-j>"] = { "insert_json", mode = { "n", "i" }, desc = "Insert JSON array" },
					["<c-n>"] = { "insert_numbered", mode = { "n", "i" }, desc = "Insert numbered list" },
				},
			},
			list = {
				wo = {
					winbar = " F1: Help | Tab/S-Tab: Select | Enter: Commas | Ctrl-J: JSON | Ctrl-X: Bullets | Ctrl-N: Numbered",
				},
				keys = {
					["<F1>"] = { "toggle_help_list", mode = "n", desc = "Show keyboard help" },
					["<CR>"] = { "confirm", mode = "n", desc = "Insert comma-separated values" },
					["<c-x>"] = { "insert_markdown", mode = "n", desc = "Insert Markdown list" },
					["<c-j>"] = { "insert_json", mode = "n", desc = "Insert JSON array" },
					["<c-n>"] = { "insert_numbered", mode = "n", desc = "Insert numbered list" },
				},
			},
		},
	})
end

return SnacksValuesPicker
