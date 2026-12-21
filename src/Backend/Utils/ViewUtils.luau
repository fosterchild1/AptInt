--!native
--!strict
--!optimize 2

local ViewUtils = {}

local Types = require("../../Types")

type IntView = Types.IntView

const min: (number, number) -> number = math.min

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const DEFAULT_VIEW: IntView = {limbs = {}, viewStart = 1, viewEnd = 1}

const views: {IntView} = table.create(5_000_000, DEFAULT_VIEW)
local viewsIdx: number = 1
for i = 1, 5_000_000 do
	views[i] = table.clone(DEFAULT_VIEW)
end

function ViewUtils.Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

function ViewUtils.Clone(view: IntView): IntView
	local clone: IntView = views[viewsIdx]
	viewsIdx += 1
	
	clone.limbs = tclone(clone.limbs)
	clone.viewStart = clone.viewStart
	clone.viewEnd = clone.viewEnd
	return clone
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
	local clampedEnd: number = min(self.viewEnd, start + endIdx)
	
	local slice: IntView = views[viewsIdx]
	viewsIdx += 1
	
	slice.limbs = self.limbs
	slice.viewStart = start + startIdx
	slice.viewEnd = clampedEnd
	return slice
end
--> get lower n limbs
function ViewUtils.ViewLower(self: IntView, n: number): IntView
	return ViewUtils.ViewSlice(self, 0, n-1)
end

--> get upper n limbs
function ViewUtils.ViewUpper(self: IntView, n: number): IntView
	local len: number = ViewUtils.Len(self)
	return ViewUtils.ViewSlice(self, n, len-1)
end

return ViewUtils