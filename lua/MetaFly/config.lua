local Config = {}

Config.__index = Config

local instance = nil

---@class MetaFly.config.NoteBoxConfig
---@field name string
---@field path string
---@field maxdepth integer
---@field ignored string[]

---@alias MetaFly.config.LoggerLevel
---| "trace"
---| "debug"
---| "info"
---| "warn"
---| "error"
---| "off"

---@class MetaFly.config.Logger
---@field level MetaFly.config.LoggerLevel
---@filed logFile string

---@class MetaFly.config
---@field database string
---@field noteBoxes MetaFly.config.NoteBoxConfig[]
---@field logger MetaFly.config.Logger
---@field views string
---@field valuesSeparator string
---@field formatters table<string, function(table, table): table>

-- Standardwerte (ptional)
local defaults = {
	enable = true,
	symbol = "🪰",
	speed = "fast",
}

function Config:new()
	local newConfig = setmetatable({}, Config)
	newConfig.theLogger = nil
	return newConfig
end

function Config:getInstance()
	if not instance then
		instance = self:new()
	end
	return instance
end

---@type MetaFly.config
local DefaultConfig = {
	database = "~/.config/metafly_database.db",
	noteBoxes = {},
	views = "~/.config/views/",
	valuesSeparator = " | ",
	logger = {
		level = "error",
		logFile = "~/.config/metafly.log",
	},
	formatters = {
		["default"] = function(viewData, options)
			return require("MetaFly.utils.ViewFormatter").format(viewData, options)
		end,
		["markdownTable"] = function(viewData, options)
			return require("MetaFly.utils.ViewFormatter").formatMarkdownTable(viewData, options)
		end,
		["swimlanes"] = function(viewData, options)
			return require("MetaFly.utils.ViewFormatter").formatSwimlane(viewData, options)
		end,
	},
}

function Config:getFormatter(name)
	local logger = self:getLogger().child("config").child("getFormatter")
	logger:debug("Getting formatter for name: " .. name)
	logger:debug("Available formatters: " .. vim.inspect(self.formatters))
	if self.formatters[name] then
		return self.formatters[name]
	else
		return self.formatters["default"]
	end
end

-- setup() wird vom Benutzer aufgerufen
function Config:setOptions(opts)
	opts = opts or {}
	local user_config = vim.tbl_deep_extend("force", DefaultConfig, opts)
	if user_config.database ~= nil then
		self.database = user_config.database
	end
	if user_config.noteBoxes ~= nil then
		self.noteBoxes = user_config.noteBoxes
	end
	if user_config.views ~= nil then
		self.views = user_config.views
	end
	if user_config.valuesSeparator ~= nil then
		self.valuesSeparator = user_config.valuesSeparator
	end
	if user_config.logger ~= nil then
		self.logger = user_config.logger
	end
	if user_config.formatters ~= nil then
		self.formatters = user_config.formatters
	else
		self.formatters = DefaultConfig.formatters
	end
end

function Config:getViewsDirectory()
	return self.views or DefaultConfig.views
end

function Config:getLogger()
	if self.theLogger == nil then
		local loggerConfig = self.logger or DefaultConfig.logger
		self.theLogger = require("MetaFly.utils.Logger").setup({
			name = "MetaFly",
			level = loggerConfig.level or "error",
			file = loggerConfig.logFile,
			rotation = {
				max_size = 10 * 1024 * 1024,
				max_files = 5,
			},
		})
	end
	return self.theLogger
end

return Config
