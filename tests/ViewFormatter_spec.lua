describe("MetaFly.utils.ViewFormatter", function()
	local formatter = require("MetaFly.utils.ViewFormatter")
	local viewData = {
		{
			author = "J.R. R. Tolkien",
			title = "The Lord of the Rings",
			year = 1954,
			rating = 4,
		},
		{
			author = "George R. R. Martin",
			title = "A Song of Ice and Fire",
			year = 1996,
			rating = 4.5,
		},
		{
			author = "J.K. Rowling",
			title = "Harry Potter and the Philosopher's Stone",
			year = 1997,
			rating = 4.9,
		},
		{
			author = "N.K. Jemisin",
			title = "The Fifth Season",
			year = 2015,
			rating = 4.8,
		},
	}

	it("formats view data into a markdown table", function()
		local options = {
			headers = { "Author", "Title", "Rating" },
			columns = { "author", "title", "rating" },
			align = { "left", "left", "center", "right" },
		}
		local formattedData = formatter.formatMarkdownTable(viewData, options)
		local expectedOutput = {
			"| Author              | Title                                    | Rating |",
			"|---------------------|------------------------------------------|--------|",
			"| J.R. R. Tolkien     | The Lord of the Rings                    | 4      |",
			"| George R. R. Martin | A Song of Ice and Fire                   | 4.5    |",
			"| J.K. Rowling        | Harry Potter and the Philosopher's Stone | 4.9    |",
			"| N.K. Jemisin        | The Fifth Season                         | 4.8    |",
		}
		assert.is_table(formattedData)
		assert.equals(#expectedOutput, #formattedData)
		for i, _ in ipairs(expectedOutput) do
			assert.equals(expectedOutput[i], formattedData[i])
		end
	end)
end)
