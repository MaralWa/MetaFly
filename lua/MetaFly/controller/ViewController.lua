local ViewFactory = require("MetaFly.view.ViewFactory")

ViewController = {
	viewStack = {},
	currentView = nil,
}

function ViewController.openView(view, beginline, endline)
	local viewData = view:getViewData()
	if viewData == nil then
		logger.error("MetaFly view: Failed to get view data for view: " .. view.name)
		vim.notify("MetaFly view: Failed to get view data for view: " .. view.name, vim.log.levels.ERROR)
		return
	end

	logger.debug("MetaFly view: viewData for view " .. view.name .. ": " .. vim.inspect(viewData))

	local viewWindow = require("MetaFly.view.SqlResultWindow"):new("MetaFly View: " .. view.name)
	viewWindow:setContent(viewData, beginline, endline)
	viewWindow:open()
end

function ViewController.showQueryView(query)
	local view = ViewFactory.createQueryView(query)
	ViewController.openView(view, nil, nil)
end

function ViewController.showView(viewName)
	if viewName == nil or viewName == "" then
		logger.error("MetaFly view: showView called with invalid viewName: " .. tostring(viewName))
		vim.notify("MetaFly view: showView called with invalid viewName: " .. tostring(viewName), vim.log.levels.ERROR)
		return
	end

	logger.info("MetaFly view: showView " .. viewName)
	vim.notify("MetaFly view: showView " .. viewName)

	local view = ViewFactory.readFromFile(viewName)
	if view == nil then
		logger.error("MetaFly view: Failed to load view from file: " .. viewName)
		vim.notify("MetaFly view: Failed to load view from file: " .. viewName, vim.log.levels.ERROR)
		return
	end

	local beginline = '<!-- MetaFlyViewBegin "' .. view.name .. '" -->'
	local endline = '<!-- MetaFlyViewEnd "' .. view.name .. '" -->'

	ViewController.openView(view, beginline, endline)
end

return ViewController
