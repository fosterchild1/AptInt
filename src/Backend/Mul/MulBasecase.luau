--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const max: (number, number) -> number = math.max
const min: (number, number) -> number = math.min

-- =================
--> NORMAL CONSTANTS
-- =================

const BASE: number = Constants.BASE

-- Normal O(n^2) algorithm
return function(self: IntView, factor: IntView, result: IntView): IntView
	local selfLen: number, factorLen: number = Utils.Len(self), Utils.Len(factor)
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
		local iplus: number = i + 1

		for j: number = max(i - factorLen, 1), min(i, selfLen) do
			p += selfLimbs[selfStart + j] * factorLimbs[factorStart + iplus - j]
		end

		-- apply carry to current limb 
		if p >= BASE then 
			carry = p // BASE 
			resultLimbs[resultStart + i] = p % BASE
			continue
		end 

		carry = 0
		resultLimbs[resultStart + i] = p
	end

	return result
end