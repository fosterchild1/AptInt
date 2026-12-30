--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const floor: (number) -> number = math.floor
const max: (number, number) -> number = math.max
const min: (number, number) -> number = math.min

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

-- Normal O(n^2) algorithm

local function Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

return function(self: IntView, factor: IntView, result: IntView)
	local selfLen: number, factorLen: number = ViewUtils.Len(self), ViewUtils.Len(factor)
	local selfStart: number, factorStart: number, resultStart: number =
		self.viewStart - 1, 
		factor.viewStart - 1,
		result.viewStart - 1
	
	local selfLimbs: {number}, factorLimbs: {number}, resultLimbs: {number} = 
		self.limbs, 
		factor.limbs,
		result.limbs
	
	local len: number = selfLen + factorLen
	
	
	factorLen -= 1
	local carry: number = 0
	for i: number = 1, len do
		local p: number = carry
		local sum: number = selfStart + factorStart + i + 1

		for j: number = selfStart + max(i - factorLen, 1), selfStart + min(i, selfLen) do
			p += selfLimbs[j] * factorLimbs[sum - j]
		end

		if p >= BASE then
			carry = p // BASE
			resultLimbs[resultStart + i] = p % BASE
			continue
		end

		carry = 0
		resultLimbs[resultStart + i] = p
	end
	
	result.viewEnd = result.viewStart + len - 1
end