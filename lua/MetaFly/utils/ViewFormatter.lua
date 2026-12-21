local logger = require("MetaFly.config"):getInstance():getLogger().child("utils").child("ViewFormatter")

ViewFormatter = {}

function ViewFormatter.format(viewData, options)
	logger:debug("Default formatting viewData")
	local lines = {}
	for _, value in pairs(viewData) do
		table.insert(lines, vim.inspect(value))
	end
	return lines
end

function ViewFormatter.formatMarkdownTable(viewData, options)
	print("Formatting markdown table with viewData and options:")
	if viewData == nil or options == nil then
		return nil
	end
	if options.columns == nil or type(options.columns) ~= "table" then
		logger.error("Columns must be provided as a table for formatting markdown table")
		vim.notify("Columns must be provided as a table for formatting markdown table", vim.log.levels.ERROR)
		return
	end
	if options.headers == nil or type(options.headers) ~= "table" then
		logger.error("headers is required for formatting markdown table")
		vim.notify("headers is required for formatting markdown table", vim.log.levels.ERROR)
		return
	end

	local columnWidths = {}
	for i, header in ipairs(options.headers) do
		columnWidths[i] = header:len()
	end

	for _, row in ipairs(viewData) do
		for j, cell in ipairs(options.columns) do
			if row[cell] and ("" .. row[cell]):len() > columnWidths[j] then
				columnWidths[j] = ("" .. row[cell]):len()
			end
		end
	end

	local lines = {}
	local headerLine = "|"
	local separatorLine = "|"
	for i, cell in ipairs(options.headers) do
		headerLine = headerLine .. " " .. string.format("%-" .. columnWidths[i] .. "s", cell) .. " |"
		separatorLine = separatorLine .. "-" .. string.rep("-", columnWidths[i]) .. "-|"
	end
	table.insert(lines, headerLine)
	table.insert(lines, separatorLine)
	for _, row in ipairs(viewData) do
		local rowLine = "|"
		for j, cell in ipairs(options.columns) do
			rowLine = rowLine .. " " .. string.format("%-" .. columnWidths[j] .. "s", row[cell] or "") .. " |"
		end
		table.insert(lines, rowLine)
	end

	return lines
end

function ViewFormatter.formatSwimlane(viewData, options)
	if viewData == nil or options == nil then
		return nil
	end
	if options.columns == nil or type(options.columns) ~= "table" then
		logger.error("Columns must be provided as a table for formatting swimlane")
		vim.notify("Columns must be provided as a table for formatting swimlane", vim.log.levels.ERROR)
		return
	end

	local swimlaneData = {}
	for _, row in ipairs(viewData) do
		local laneKey = row[options.laneKey]
		if laneKey and row[options.contentKey] then
			local data = {}
			data[laneKey] = row[options.contentKey]
			table.insert(swimlaneData, data)
		end
	end

	local tableOptions = {
		headers = options.headers,
		columns = options.columns,
	}

	return ViewFormatter.formatMarkdownTable(swimlaneData, tableOptions)
end

return ViewFormatter
