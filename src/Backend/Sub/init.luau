--!native
--!strict
--!optimize 2

local Sub = {}

local Utils = require("./Utils/Utils")
local ViewUtils = require("./Utils/ViewUtils")
local Constants = require("../Constants")
local Types = require("../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

Sub.SubInt = require("@self/SubInt")

local function Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

function Sub.SubLimbs(self: IntView, term: IntView, result: IntView)
	local selfLen: number, termLen: number = ViewUtils.Len(self), ViewUtils.Len(term)
	
	local selfLimbs: {number}, termLimbs: {number}, resultLimbs: {number} = 
		self.limbs, 
		term.limbs,
		result.limbs

	--> get view starts
	local selfStart: number, termStart: number, resultStart: number = 
		self.viewStart,
		term.viewStart,
		result.viewStart

	local borrow: number = 0
	for i: number = 0, selfLen-1 do
		local diff: number = borrow + selfLimbs[selfStart + i] - (i < termLen and termLimbs[termStart + i] or 0)

		if diff < 0 then
			resultLimbs[resultStart + i] = diff + BASE
			borrow = -1
			continue
		end

		resultLimbs[resultStart + i] = diff
		borrow = 0
	end
	
	result.viewEnd = resultStart + selfLen - 1
	Utils.StripLeadingZeros(result)
end

return table.freeze(Sub)