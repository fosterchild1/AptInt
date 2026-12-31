--!native
--!strict
--!optimize 2

--[[
	This is a loop unrolled multiplying algorithm that is fast specifically for lua
	
	Long multiplication is like so:
	a0b0 + a1b0 + a2b0
           a0b1 + a1b1 + a2b1
                  a2b0 + a2b1 + a2b2

	Indexing is very slow, so you can unroll the loop and index 2 factor limb per 1 self limb
	For example: a0 only needs to be indexed once for b0 and b1
	
	Carry is handled in a seperate loop
]]
--> TODO: maybe more unroll (3x,4x) could work

local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const floor: (number) -> number = math.floor
const max: (number, number) -> number = math.max
const min: (number, number) -> number = math.min

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

return function(self: IntView, factor: IntView, result: IntView)
	local selfLen: number, factorLen: number = ViewUtils.Len(self), ViewUtils.Len(factor)
	
	--> select longer number
	if selfLen < factorLen then
		self, factor = factor, self
		selfLen, factorLen = factorLen, selfLen
	end

	local selfLimbs: {number}, factorLimbs: {number}, resultLimbs: {number} = 
		self.limbs, 
		factor.limbs, 
		result.limbs
	
	local selfStart: number, factorStart: number, resultStart: number =
		self.viewStart - 1, 
		factor.viewStart - 1, 
		result.viewStart - 1
	
	local len: number = selfLen + factorLen
	
	--> zero out result first
	for i: number = resultStart + 1, resultStart + len do
		resultLimbs[i] = 0
	end

	--> perform multiplication
	local carry: number = 0
	for i: number = 1, factorLen - 1, 2 do
		local idx: number = resultStart + i - 1
		
		local b0: number, b1: number = factorLimbs[factorStart + i], factorLimbs[factorStart + i + 1]
		local a0: number = 0
		for j: number = 1, selfLen do
			local a1: number = selfLimbs[selfStart + j]
			resultLimbs[idx + j] += a1*b0 + a0*b1
			a0 = a1
		end
		resultLimbs[idx + selfLen + 1] += a0*b1
	end

	--> when factorLen is odd, one row isnt touched
	if factorLen % 2 == 1 then
		local idx: number = resultStart + factorLen - 1
		
		local b0: number = factorLimbs[factorStart + factorLen]
		for i: number = 1, selfLen do
			resultLimbs[idx + i] += selfLimbs[selfStart + i] * b0
		end
	end

	--> handle carry
	local carry: number = 0
	for i: number = resultStart + 1, resultStart + len do
		local p: number = carry + resultLimbs[i]
		carry = floor(p * INV_BASE)
		resultLimbs[i] = p % BASE
	end

	result.viewEnd = result.viewStart + len - 1
end