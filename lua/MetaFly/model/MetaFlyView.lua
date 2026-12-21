local SqlBuilder = require("MetaFly.utils.SqlBuilder")
local logger = require("MetaFly.config"):getInstance():getLogger().child("model").child("MetaFlyView")
local MetaFlyView = {}
MetaFlyView.__index = MetaFlyView

---@class MetaFlyView
---@field public name string
---@field public type string
---@field public description string
---@field public selectStatement string
---@field public columns string|table
---@field public from string|table
---@field public where string
---@field public inherits string|table
---@field public orderBy string|table
---@field public limit number
---@field public groupBy string|table
---@field public sqlMode string
---@field public resultHandlers table|nil
---@field public formatter table|nil

---@param values table
---@return MetaFlyView
function MetaFlyView.new(values)
	local self = setmetatable({}, MetaFlyView)

	-- Object initialization
	self.name = values["name"]
	self.type = values["type"]
	self.description = values["description"]
	if values["selectStatement"] ~= nil then
		self.selectStatement = values["selectStatement"]
	else
		self.columns = vim.deepcopy(values["columns"])
		self.from = values["from"]
		self.where = values["where"]
		self.sqlMode = values["sqlMode"]
		self.inherits = values["inherits"]
		self.orderBy = values["orderBy"]
		self.groupBy = values["groupBy"]
		self.limit = values["limit"]
	end
	if values["sqlMode"] ~= nil then
		self.sqlMode = values["sqlMode"]
	end
	self.resultHandlers = values["resultHandlers"]
	self.formatter = values["formatter"]

	return self
end

---@return string
function MetaFlyView:getSelectStatement()
	if self.selectStatement ~= nil then
		return self.selectStatement
	end

	local builder = SqlBuilder:new()
	return builder
		:withColumns(self.columns)
		:withFrom(self.from)
		:withWhere(self.where)
		:withInherits(self.inherits)
		:withOrderBy(self.orderBy)
		:withLimit(self.limit)
		:withGroupBy(self.groupBy)
		:build()
end

---@return table
function MetaFlyView:getSqlResult()
	local database = require("MetaFly.model.database"):getInstance()
	local statement = self:getSelectStatement()
	return database:executeQuery(statement, self.sqlMode)
end

function MetaFlyView:applyResultHandlers(result)
	if self.resultHandlers ~= nil then
		for _, handler in ipairs(self.resultHandlers) do
			result = handler(result)
		end
	end
	return result
end

function MetaFlyView:applyFormatter(result)
	logger:debug("Applying formatter for view '%s'", self.name)
	logger:debug("Formatter configuration: %s", vim.inspect(self.formatter or {}))
	local formatterConfig = self.formatter or {}
	local formatterFunction = nil
	if formatterConfig.name ~= nil then
		lugger:debug(
			"Applying formatter '%s' with options: %s",
			formatterConfig.name or " ,",
			vim.inspect(self.formatter.options)
		)
		formatterFunction = require("MetaFly.config"):getInstance():getFormatter(self.formatter.name)
	end
	local options = self.formatter.options or {}
	if formatterFunction ~= nil then
		return formatterFunction(result, options)
	end
	return nil
end

function MetaFlyView:getViewData()
	local result = self:getSqlResult()
	logger:debug("Raw SQL result for view '%s': %s", self.name, vim.inspect(result))
	local processedResult = self:applyResultHandlers(result)

	return self:applyFormatter(processedResult)
end

return MetaFlyView
