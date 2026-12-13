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
	local getSqlResult = view:getSqlResult()
	local values = {}
	for _, row in ipairs(getSqlResult) do
		table.insert(values, row.value)
	end
	valuePicker.open(values, view.description)
end

return PickerController
