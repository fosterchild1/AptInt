--!native
--!strict
--!optimize 2

local ViewUtils = {}

local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

function ViewUtils.Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

function ViewUtils.Clone(view: IntView): IntView
	return {
		limbs = tclone(view.limbs),
		viewStart = view.viewStart,
		viewEnd = view.viewEnd
	}
end

--> get limbs of view
function ViewUtils.Limbs(view: IntView): {number}
	return tmove(view.limbs, view.viewStart, view.viewEnd, 1, {})
end

function ViewUtils.ToView(limbs: {number}): IntView
	return {
		limbs = limbs,
		viewStart = 1,
		viewEnd = #limbs,
	}
end

--> get limbs from startIdx to endIdx
function ViewUtils.ViewSlice(self: IntView, startIdx: number, endIdx: number): IntView
	local start: number = self.viewStart
	return {
		limbs = self.limbs, 
		viewStart = start + startIdx,
		viewEnd = start + endIdx
	}
end

--> get lower n limbs
function ViewUtils.ViewLower(self: IntView, n: number): IntView
	return ViewUtils.ViewSlice(self, 0, n-1)
end

--> get upper n limbs
function ViewUtils.ViewUpper(self: IntView, n: number): IntView
	local len: number = ViewUtils.Len(self)
	return ViewUtils.ViewSlice(self, len-n, len-1)
end

return ViewUtils