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
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const BASE: number = Constants.BASE

Sub.SubInt = require("@self/SubInt")

local function Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

function Sub.SubLimbs(self: IntView, term: IntView, result: IntView)
	local selfLen: number = ViewUtils.Len(self)
	local termLen: number = ViewUtils.Len(term)

	local selfLimbs: {number}, termLimbs: {number}, resultLimbs: {number} = 
		self.limbs,
		term.limbs,
		result.limbs

	local selfStart: number, termStart: number, resultStart: number = 
		self.viewStart,
		term.viewStart,
		result.viewStart

	--> subtract overlapping limbs
	local borrow: number = 0
	for i: number = 0, termLen-1 do
		local diff: number = selfLimbs[selfStart + i] - termLimbs[termStart + i] - borrow
		if diff < 0 then
			resultLimbs[resultStart + i] = diff + BASE
			borrow = 1
			continue
		end
		
		resultLimbs[resultStart + i] = diff
		borrow = 0
	end

	--> propagate borrow across remaining limbs
	for i: number = termLen, selfLen-1 do
		local diff: number = selfLimbs[selfStart + i] - borrow
		if diff < 0 then
			resultLimbs[resultStart + i] = diff + BASE
			borrow = 1
			continue
		end
		
		--> no more borrow remaining
		resultLimbs[resultStart + i] = diff
		if i + 1 < selfLen then
			local startIdx: number = selfStart + i + 1
			local endIdx: number = resultStart + i + 1
			tmove(selfLimbs, startIdx, selfStart + selfLen - 1, endIdx, resultLimbs)
		end
		break
	end

	result.viewEnd = resultStart + selfLen - 1
	Utils.StripLeadingZeros(result)
end

return table.freeze(Sub)