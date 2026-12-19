local lyaml = require("lyaml")
local MetaFlyView = require("MetaFly.model.MetaFlyView")
local Utils = require("MetaFly.utils.Utils")

local ViewFactory = {}

local logger = require("MetaFly.config"):getInstance():getLogger().child("view").child("ViewFactory")

function ViewFactory.resolveFileName(viewName)
	logger.info("Resolving file name for view: " .. viewName)
	local config = require("MetaFly.config"):getInstance()
	local viewDir = config:getViewsDirectory()
	if viewDir == nil then
		logger.error("View directory is null")
		return nil
	end
	logger.info("View directory: " .. tostring(viewDir))
	return Utils.findFileByBasename(viewDir, viewName, { ".yml", ".yaml" })
end

function ViewFactory.createQueryView(query)
	local viewData = {
		name = "Query Result",
		type = "View",
		selectStatement = query,
	}
	return MetaFlyView.new(viewData)
end

function ViewFactory.hasRequiredColumn(viewData, requiredColumn)
	if viewData.selectStatement ~= nil then
		-- Spaltenliste zwischen SELECT und FROM extrahieren
		local columns = viewData.selectStatement:match("[Ss][Ee][Ll][Ee][Cc][Tt]%s+(.-)%s+[Ff][Rr][Oo][Mm]")

		if not columns then
			return false
		end

		-- Prüfen, ob eine Spalte "value" enthalten ist
		for column in columns:gmatch("[^,]+") do
			-- remove leading and trailing whitespace
			column = column:match("^%s*(.-)%s*$")

			-- Alias prüfen (z.B. SELECT foo AS value)
			if column:match("[Aa][Ss]%s+['\"`%[]?" .. requiredColumn) then
				return true
			end

			-- Direkter Spaltenname (z.B. SELECT value)
			if column:match('^[`"%[]?' .. requiredColumn .. '[`"%]]?$') then
				return true
			end
		end
		return false
	end

	if viewData.columns ~= nil then
		for _, column in ipairs(viewData.columns) do
			if type(column) == "table" then
				if column[requiredColumn] ~= nil then
					return true
				end
			elseif type(column) == "string" then
				column = column:match("^%s*(.-)%s*$")
				if column:match('^[`"%[]?' .. requiredColumn .. '[`"%]]?$')
					or column:match("[Aa][Ss]%s+['\"`%[]?" .. requiredColumn .. "['\"`%]]?$")
				then
					return true
				end
			end
		end
	end

	return false
end

---@param viewName string
---@return MetaFlyView|nil
function ViewFactory.readFromFile(viewName)
	local create = {}

	create["Picker"] = function(values)
		logger.debug("Creating picker view from values: " .. vim.inspect(values))
		return require("MetaFly.model.PickerView").new(values)
	end
	create["View"] = function(values)
		logger.debug("Creating view from values: " .. vim.inspect(values))
		return require("MetaFly.model.MetaFlyView").new(values)
	end
	create["Values"] = function(values)
		if not ViewFactory.hasRequiredColumn(values, "value") then
			logger.error("Notes picker view does not have 'value' column")
			vim.notify("Notes picker view does not have 'value' column", vim.log.levels.ERROR)
			return nil
		end
		logger.debug("Creating values picker view from values: " .. vim.inspect(values))
		return require("MetaFly.model.PickerView").new(values)
	end

	logger.info("Resolving file name for view: " .. viewName)
	local fileName = ViewFactory.resolveFileName(viewName)
	if fileName == nil then
		logger.error("No view file found for view name: " .. viewName)
		return nil
	end
	logger.info("Reading view from file: " .. fileName)
	local viewFile = io.open(fileName, "r")
	if viewFile == nil then
		logger.error("viewFile ist null")
		return nil
	end
	local viewYaml = viewFile:read("*all")
	viewFile:close()
	local viewData = lyaml.load(viewYaml)

	if viewData == nil then
		logger.error("viewData ist null")
		return nil
	end
	local viewType = viewData["type"]
	if create[viewType] == nil then
		logger.error("Unknown view type: " .. tostring(viewType))
		return nil
	end

	logger.info("Creating view of type: " .. viewType)
	return create[viewType](viewData)
end

return ViewFactory
