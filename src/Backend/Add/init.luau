--!native
--!strict
--!optimize 2

local Add = {}

local Constants = require("../Constants")
local Utils = require("./Utils")
local Types = require("../Types")

type IntView = Types.IntView

const tinsert: ({number}, number) -> () = table.insert
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

Add.AddInt = require("@self/AddInt")

function Add.AddLimbs(self: IntView, term: IntView, inPlace: boolean?): IntView
	local selfLen: number, termLen: number = Utils.LenView(self), Utils.LenView(term)
	local selfLimbs: {number}, termLimbs: {number} = self.limbs, term.limbs
	
	--> choose the longer number to be self, so loop optimizations can be done
	--> only need to iterate min(self, term) steps while adding both number,
	--> then from min(self-term) -> max(self, term) only add the larger number with carry
	
	local result: IntView
	if selfLen < termLen then
		result = Utils.GetAlloc(termLen, termLimbs)
		self, term = term, self
		selfLen, termLen = termLen, selfLen
	else
		result = (inPlace and self or Utils.GetAlloc(selfLen, selfLimbs))
	end
	
	--> get start indexes, subtract -1 because the loop starts at 1
	local selfStart: number, termStart: number, resultStart: number = 
		self.viewStart - 1, 
		term.viewStart - 1,
		result.viewStart - 1
	
	local resultLimbs: {number} = result.limbs
	local carry: number = 0
	
	--> add the smaller number first
	for i: number = 1, termLen do
		local sum: number = carry + termLimbs[termStart + i] + selfLimbs[selfStart + i]

		if sum >= BASE then
			resultLimbs[resultStart + i] = sum - BASE
			carry = 1
			continue
		end
		
		resultLimbs[resultStart + i] = sum
		carry = 0
	end

	--> add only the larger number's extra limbs, propagating carry
	for i: number = termLen + 1, selfLen do
		local sum: number = carry + selfLimbs[selfStart + i]
		if sum >= BASE then
			resultLimbs[resultStart + i] = sum - BASE
			carry = 1
			continue
		end

		--> no more carry: just copy the other limbs, no digit will change
		resultLimbs[resultStart + i] = sum
		if i < selfLen then
			local startIdx: number = selfStart + i + 1
			local endIdx: number = resultStart + i + 1
			tmove(selfLimbs, startIdx, selfStart + selfLen, endIdx, resultLimbs)
		end
		return result
	end
	
	--> carry the carry
	if carry > 0 then 
		resultLimbs[resultStart + selfLen + 1] = carry 
		result.viewEnd += 1
	end
	return result
end

return table.freeze(Add)