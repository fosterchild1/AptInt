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

function Sub.SubLimbs(self: IntView, term: IntView, result: IntView): IntView
	local selfLen: number = ViewUtils.Len(self)
	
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
		--print(selfStart + i, termStart + i)
		local diff: number = borrow + selfLimbs[selfStart + i] - (termLimbs[termStart + i] or 0)

		if diff < 0 then
			resultLimbs[resultStart + i] = diff + BASE
			borrow = -1
			continue
		end

		resultLimbs[resultStart + i] = diff
		borrow = 0
	end

	Utils.StripLeadingZeros(result)
	return result
end

return table.freeze(Sub)