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

function Sub.SubLimbs(self: IntView, term: IntView, inPlace: boolean?): IntView
	local selfLen: number = ViewUtils.Len(self)
	local result: IntView = (inPlace and self or Utils.GetAlloc(selfLen, self.limbs))

	local selfLimbs: {number}, termLimbs: {number}, resultLimbs: {number} = 
		self.limbs, 
		term.limbs,
		result.limbs

	--> get view starts, -1 to acount for the loop starting at 1
	local selfStart: number, termStart: number, resultStart: number = 
		self.viewStart - 1,
		term.viewStart - 1,
		result.viewStart - 1

	local borrow: number = 0
	for i: number = 1, selfLen do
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