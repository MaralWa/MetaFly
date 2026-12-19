local uv = vim.loop

local PickerView = require("MetaFly.model.PickerView")

describe("MetaFly.model.PickerView", function()
	it("Check DefaultPicker", function()
		local pickerView = PickerView.getDefaultPicker()

		assert.equals("DefaultView", pickerView.name)
		assert.equals("Picker", pickerView.type)
		assert.equals("All Metafly notes", pickerView.description)
		assert.equals(nil, pickerView.sqlMode)
		local sqlStatement = pickerView:getSelectStatement()
		local expectedStatement =
			"SELECT Note.title AS text, NoteBox.path || '/' || Note.fileName AS file FROM NoteBox, Note WHERE Note.idNoteBox = NoteBox.id"
		assert.equals(expectedStatement, sqlStatement)
	end)

	it("Check select has required column", function() end)
end)
