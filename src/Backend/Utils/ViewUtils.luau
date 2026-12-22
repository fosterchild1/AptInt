--!native
--!strict
--!optimize 2

local ViewUtils = {}

local Types = require("../../Types")

type IntView = Types.IntView

const min: (number, number) -> number = math.min
const max: (number, number) -> number = math.max

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const EMPTY_TBL: {number} = {}
const DEFAULT_VIEW: IntView = {limbs = EMPTY_TBL, viewStart = 1, viewEnd = 1}

const views: {IntView} = {}
local viewsIdx: number = 0
local reservedViews: number = 0

local function NewView(): IntView
	viewsIdx += 1
	return views[viewsIdx] or table.clone(DEFAULT_VIEW)
end

function ViewUtils.ReserveViews(amount: number)
	--> create up to amount
	viewsIdx = 0
	for i: number = reservedViews, amount do
		views[i] = table.clone(DEFAULT_VIEW)
	end

	reservedViews = max(reservedViews, amount)
end

function ViewUtils.CleanupViews()
	--> delete all old ones, to save on memory
	for i: number, v: IntView in views do
		if v.limbs == EMPTY_TBL then break end
		v.limbs = EMPTY_TBL
	end
end

function ViewUtils.Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

function ViewUtils.Clone(view: IntView): IntView
	local clone: IntView = NewView()
	clone.limbs = tclone(view.limbs)
	clone.viewStart = view.viewStart
	clone.viewEnd = view.viewEnd
	return clone
end

--> get limbs of view
function ViewUtils.Limbs(view: IntView): {number}
	return tmove(view.limbs, view.viewStart, view.viewEnd, 1, {})
end

function ViewUtils.ToView(limbs: {number}): IntView
	local view: IntView = NewView()
	view.limbs = limbs
	view.viewStart = 1
	view.viewEnd = #limbs
	return view
end

-- Replaces a with b in-place
function ViewUtils.Replace(a: IntView, b: IntView)
	a.limbs = tclone(b.limbs) -- TODO: Think of a better way to fix this horribleness
	a.viewStart = b.viewStart
	a.viewEnd = b.viewEnd
end

--> get limbs from startIdx to endIdx
function ViewUtils.ViewSlice(self: IntView, startIdx: number, endIdx: number): IntView
	local start: number = self.viewStart
	local clampedEnd: number = min(self.viewEnd, start + endIdx)
	
	local slice: IntView = NewView()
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