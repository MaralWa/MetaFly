local config = require("MetaFly.config"):getInstance()
local ViewFactory = require("MetaFly.view.ViewFactory")
local MetaFlyView = require("MetaFly.model.MetaFlyView")
local pickerView = require("MetaFly.model.PickerView")
local picker = require("MetaFly.picker.SnacksNotePicker")
local valuePicker = require("MetaFly.picker.SnacksValuesPicker")

local logger = config:getLogger().child("controller").child("PickerController")

local PickerController = {}

function PickerController.showBufferPicker()
	local view = require("MetaFly.model.BufferPickerView").new({})
	local options = {}
	picker.notes(view, options)
end

function PickerController.showPicker(pickerName)
	local view = PickerController.createPickerview(pickerName)
	if view == nil then
		return
	end
	local options = {}
	picker.notes(view, options)
end

function PickerController.createPickerview(fileName)
	logger.info("called with fileName: " .. tostring(fileName))
	if fileName ~= nil and fileName ~= "" then
		local view = ViewFactory.readFromFile(fileName)
		if view == nil then
			logger.error("Failed to load picker view from file: " .. fileName)
			vim.notify("Failed to load picker view from file: " .. fileName, vim.log.levels.ERROR)
			return
		end
		return view
	else
		logger.info("No fileName provided, using default picker view")
		if pickerView == nil then
			logger.error("Failed to load PickerView module")
			vim.notify("Failed to load PickerView module", vim.log.levels.ERROR)
			return
		end
		return pickerView.getDefaultPicker()
	end
end

function PickerController.validateValuesPickerView(view)
	if view == nil then
		logger.error("Picker view is nil")
		vim.notify("Picker view is nil", vim.log.levels.ERROR)
		return false
	end

	if view.sqlMode ~= nil and view.sqlMode ~= "" then
		logger.error("A view defining a values Picker cannot use sqlMode: : " .. tostring(view.sqlMode))
		vim.notify(
			"A view defining a values Picker cannot use sqlMode: : " .. tostring(view.sqlMode),
			vim.log.levels.ERROR
		)
		return false
	end

	if view.colums ~= nil then
		if type(view.colums) ~= "table" then
			logger.error("A view defining a values Picker must have colums as a table")
			vim.notify("A view defining a values Picker must have colums as a table", vim.log.levels.ERROR)
			return false
		end
		local hasValueColumn = false
		for _, col in ipairs(view.colums) do
			if type(col) ~= "string" then
				logger.error("A view defining a values Picker must have colums as a table of strings")
				vim.notify(
					"A view defining a values Picker must have colums as a table of strings",
					vim.log.levels.ERROR
				)
				return false
			end
			if col == "value" then
				hasValueColumn = true
			end
		end
		if not hasValueColumn then
			logger.error("A view defining a values Picker must have a 'value' column")
			vim.notify("A view defining a values Picker must have a 'value' column", vim.log.levels.ERROR)
			return false
		end
	end

	if view.selectStatement ~= nil and view.selectStatement ~= "" then
		logger.error("A view defining a values Picker must have a selectStatement")
		vim.notify("A view defining a values Picker must have a selectStatement", vim.log.levels.ERROR)
		return false
	end

	return true
end

function PickerController.showValuesPicker(pickerName)
	if type(pickerName) ~= "string" or pickerName == "" then
		vim.notify("Values picker requires a view name", vim.log.levels.ERROR)
		return
	end
	logger.info("showValuesPicker called with pickerName: " .. tostring(pickerName))
	local view = ViewFactory.readFromFile(pickerName)
	if view == nil then
		logger.error("Failed to load picker view from file: " .. pickerName)
		vim.notify("Failed to load picker view from file: " .. pickerName, vim.log.levels.ERROR)
		return
	end
	if view.sqlMode ~= nil then
		vim.notify("A values picker cannot use sqlMode " .. view.sqlMode, vim.log.levels.ERROR)
		return
	end
	local getSqlResult = view:getSqlResult()
	local values = {}
	for _, row in ipairs(getSqlResult) do
		table.insert(values, row.value)
	end
	valuePicker.open(values, view.description)
end

return PickerController
