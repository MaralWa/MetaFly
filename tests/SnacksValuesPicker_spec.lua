vim.opt.runtimepath:prepend(vim.fn.getcwd())
local data_path = vim.fn.stdpath("data")
vim.opt.runtimepath:append(data_path .. "/lazy/sqlite.lua")

local Database = require("MetaFly.model.database")
local Config = require("MetaFly.config")
local SnacksValuesPicker = require("MetaFly.picker.SnacksValuesPicker")

describe("MetaFly.picker.SnacksValuesPicker", function()
	local originalSnacks
	local originalNotify
	local options
	local notifications
	local buffer

	before_each(function()
		originalSnacks = Snacks
		originalNotify = vim.notify
		options = nil
		notifications = {}
		Snacks = { picker = {
			pick = function(opts)
				options = opts
			end,
		} }
		vim.notify = function(message, level)
			table.insert(notifications, { message, level })
		end
		buffer = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_set_current_buf(buffer)
		vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { "before AFTER" })
		vim.api.nvim_win_set_cursor(0, { 1, 7 })
	end)

	after_each(function()
		Snacks = originalSnacks
		vim.notify = originalNotify
		if vim.api.nvim_buf_is_valid(buffer) then
			vim.api.nvim_buf_delete(buffer, { force = true })
		end
	end)

	local function picker(selected)
		return {
			closed = false,
			selected = function()
				return selected
			end,
			close = function(self)
				self.closed = true
			end,
		}
	end

	local testConfig = {
		database = "tests/TestData/MetaFly/metadata.db",
		views = "tests/TestData/MetaFly/Views/",
		logger = {
			level = "debug",
			logFile = "tests/TestData/MetaFly/logs/metafly.log",
		},
		noteBoxes = {
			{
				name = "TestData",
				path = "tests/TestData",
				maxdepth = 3,
				ignored = { "MetaFly", "ignored", "Views" },
			},
		},
	}

	local config = Config:getInstance()
	config:setOptions(testConfig)
	local logger = config:getLogger()
	local db = require("MetaFly.model.database"):getInstance()
	logger.info("MetaFly Database initialized at: " .. db:getUri())

	it("opens without a file preview", function()
		SnacksValuesPicker.open({ "apple", "pear" })
		assert.are.equal("none", options.preview)
		assert.are.same({ "preview" }, options.layout.hidden)
	end)

	it("uses an optional title or falls back to Values", function()
		SnacksValuesPicker.open({ "apple" }, "Select fruit")
		assert.are.equal("Select fruit", options.title)
		SnacksValuesPicker.open({ "apple" })
		assert.are.equal("Values", options.title)
		SnacksValuesPicker.open({ "apple" }, "")
		assert.are.equal("Values", options.title)
	end)

	it("uses the YAML view description as the picker title", function()
		local ViewFactory = require("MetaFly.view.ViewFactory")
		local database = require("MetaFly.model.database")
		local PickerController = require("MetaFly.controller.PickerController")
		local resolveFileName = ViewFactory.resolveFileName
		local getInstance = database.getInstance
		local query, sqlMode
		ViewFactory.resolveFileName = function()
			return vim.fn.getcwd() .. "/tests/TestData/Views/ValuesPicker.yaml"
		end
		database.getInstance = function()
			return {
				executeQuery = function(_, statement, mode)
					query, sqlMode = statement, mode
					return { { value = "apple" }, { value = "pear" } }
				end,
			}
		end

		local ok, err = pcall(PickerController.showValuesPicker, "ValuesPicker")
		ViewFactory.resolveFileName = resolveFileName
		database.getInstance = getInstance
		assert.is_true(ok, tostring(err))
		assert.are.equal("SELECT Note.title AS value FROM Note", query)
		assert.is_nil(sqlMode)
		assert.are.equal("Select note titles", options.title)
		assert.are.equal("apple", options.items[1].text)
		assert.are.equal("pear", options.items[2].text)
	end)

	it("inserts the current value at the original cursor when nothing is marked", function()
		SnacksValuesPicker.open({ "apple", "pear" })
		local instance = picker({})
		options.confirm(instance, options.items[2])

		assert.is_true(instance.closed)
		assert.are.same({ "before pearAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("inserts marked values in selection order separated by commas", function()
		SnacksValuesPicker.open({ "apple", "pear", "plum" })
		local instance = picker({ options.items[3], options.items[1] })
		options.confirm(instance, options.items[2])

		assert.are.same({ "before plum, appleAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("inserts marked values as Markdown items, preserving surrounding text", function()
		SnacksValuesPicker.open({ "äpfel", "pear" })
		local instance = picker({ options.items[1], options.items[2] })
		options.actions.insert_markdown(instance, nil)

		assert.are.same({ "before - äpfel", "- pearAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("inserts marked values as an escaped JSON array in selection order", function()
		local values = { 'a"b', "c\\d", "\t", "äpfel", "" }
		SnacksValuesPicker.open(values)
		local instance =
			picker({ options.items[3], options.items[1], options.items[2], options.items[4], options.items[5] })
		options.actions.insert_json(instance, nil)

		local line = vim.api.nvim_buf_get_lines(buffer, 0, -1, false)[1]
		assert.is_true(instance.closed)
		assert.are.equal('before [ "\\t", "a\\"b", "c\\\\d", "äpfel", "" ]AFTER', line)
		assert.are.same({ "\t", 'a"b', "c\\d", "äpfel", "" }, vim.json.decode(line:sub(8, -6)))
	end)

	it("inserts marked values as numbered items in selection order", function()
		SnacksValuesPicker.open({ "apple", "pear", "plum" })
		local instance = picker({ options.items[3], options.items[1] })
		options.actions.insert_numbered(instance, options.items[2])

		assert.is_true(instance.closed)
		assert.are.same({ "before 1. plum", "2. appleAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("uses the current value for each new format when nothing is marked", function()
		SnacksValuesPicker.open({ "apple" })
		options.actions.insert_json(picker({}), options.items[1])
		assert.are.same({ 'before [ "apple" ]AFTER' }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))

		vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { "before AFTER" })
		vim.api.nvim_win_set_cursor(0, { 1, 7 })
		SnacksValuesPicker.open({ "apple" })
		options.actions.insert_numbered(picker({}), options.items[1])
		assert.are.same({ "before 1. appleAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("provides format shortcuts in both picker windows", function()
		SnacksValuesPicker.open({ "apple" })
		for _, win in ipairs({ "input", "list" }) do
			assert.are.equal("insert_markdown", options.win[win].keys["<c-x>"][1])
			assert.are.equal("insert_json", options.win[win].keys["<c-j>"][1])
			assert.are.equal("insert_numbered", options.win[win].keys["<c-n>"][1])
			assert.are.same(win == "input" and { "n", "i" } or "n", options.win[win].keys["<c-j>"].mode)
			assert.are.same(win == "input" and { "n", "i" } or "n", options.win[win].keys["<c-n>"].mode)
		end
	end)

	it("shows a keyboard legend and provides help in both picker windows", function()
		SnacksValuesPicker.open({ "apple" })
		assert.are.equal(
			" F1: Help | Tab/S-Tab: Select | Enter: Commas | Ctrl-J: JSON | Ctrl-X: Bullets | Ctrl-N: Numbered",
			options.win.list.wo.winbar
		)
		assert.are.equal("toggle_help_input", options.win.input.keys["<F1>"][1])
		assert.are.same({ "n", "i" }, options.win.input.keys["<F1>"].mode)
		assert.are.equal("toggle_help_list", options.win.list.keys["<F1>"][1])
		assert.are.equal("n", options.win.list.keys["<F1>"].mode)
		for _, win in ipairs({ "input", "list" }) do
			assert.are.equal("confirm", options.win[win].keys["<CR>"][1])
			assert.are.equal("Insert comma-separated values", options.win[win].keys["<CR>"].desc)
		end
	end)

	it("does not insert or close for new formats without a selection", function()
		SnacksValuesPicker.open({ "apple" })
		for _, action in ipairs({ "insert_json", "insert_numbered" }) do
			local instance = picker({})
			options.actions[action](instance, nil)
			assert.is_false(instance.closed)
		end
		assert.are.equal(vim.log.levels.WARN, notifications[1][2])
		assert.are.equal(vim.log.levels.WARN, notifications[2][2])
		assert.are.same({ "before AFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("keeps duplicate values independently selectable", function()
		SnacksValuesPicker.open({ "same", "same" })
		assert.are_not.equal(options.items[1]._select_key, options.items[2]._select_key)
		local instance = picker({ options.items[1], options.items[2] })
		options.confirm(instance, nil)
		assert.are.same({ "before same, sameAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("inserts into the original buffer even if another buffer becomes current", function()
		SnacksValuesPicker.open({ "apple" })
		local other = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_set_current_buf(other)
		options.confirm(picker({}), options.items[1])
		assert.are.same({ "before appleAFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
		vim.api.nvim_buf_delete(other, { force = true })
	end)

	it("does not close or insert when no item is selected", function()
		SnacksValuesPicker.open({ "apple" })
		local instance = picker({})
		options.confirm(instance, nil)
		assert.is_false(instance.closed)
		assert.are.equal(vim.log.levels.WARN, notifications[1][2])
		assert.are.same({ "before AFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)

	it("reports invalid and empty input without opening the picker", function()
		SnacksValuesPicker.open({ "valid", "two\nlines" })
		assert.is_nil(options)
		assert.are.equal(vim.log.levels.ERROR, notifications[1][2])
		SnacksValuesPicker.open({})
		assert.is_nil(options)
		assert.are.equal(vim.log.levels.WARN, notifications[2][2])
	end)

	it("reports insertion errors for a nonmodifiable buffer", function()
		SnacksValuesPicker.open({ "apple" })
		vim.bo[buffer].modifiable = false
		options.confirm(picker({}), options.items[1])
		assert.are.equal(vim.log.levels.ERROR, notifications[1][2])
		assert.are.same({ "before AFTER" }, vim.api.nvim_buf_get_lines(buffer, 0, -1, false))
	end)
end)
