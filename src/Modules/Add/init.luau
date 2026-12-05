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

Add.AddInt = require("@self/AddInt")

function Add.AddLimbs(self: IntView, term: IntView, inPlace: boolean?): IntView
	local selfLen: number, termLen: number = Utils.LenView(self), Utils.LenView(term)
	local selfLimbs: {number}, termLimbs: {number} = self.limbs, term.limbs
	
	--> choose the longer number to be self
	local result: IntView
	if selfLen < termLen then
		result = Utils.GetAlloc(termLen, termLimbs)
		self, term = term, self
		selfLen, termLen = termLen, selfLen
	else
		result = (inPlace and self or Utils.GetAlloc(selfLen, selfLimbs))
	end
	
	local resultLimbs: {number} = result.limbs
	local carry: number = 0
	
	--> smaller number first, to avoid "or 0" inside loop
	for i: number = term.viewStart, term.viewEnd do
		local sum: number = carry + termLimbs[i] + selfLimbs[i]

		if sum >= BASE then
			resultLimbs[i] = sum - BASE
			carry = 1
			continue
		end
		
		resultLimbs[i] = sum
		carry = 0
	end

	--> add the larger number's extra limbs
	for i: number = term.viewEnd + 1, self.viewEnd do
		local sum: number = carry + selfLimbs[i]
		if sum >= BASE then
			resultLimbs[i] = sum - BASE
			carry = 1
			continue
		end

		--> no more carry: just copy the other limbs, nothing will change
		resultLimbs[i] = sum
		if i < selfLen then
			tmove(selfLimbs, i + 1, selfLen, i + 1, resultLimbs)
		end
		return result
	end

	if carry > 0 then 
		resultLimbs[self.viewEnd + 1] = carry 
		result.viewEnd += 1
	end
	return result
end

return table.freeze(Add)