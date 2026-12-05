--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")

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
return function(self: {number}, factor: {number}): {number}
	local selfLen: number, factorLen: number = #self, #factor
	local len: number = selfLen + factorLen
	local result: {number} = Utils.GetAlloc(len)

	factorLen -= 1
	local carry: number = 0
	for i: number = 1, len do
		local p: number = carry
		local iplus: number = i + 1

		for j: number = max(i - factorLen, 1), min(i, selfLen) do
			p += self[j] * factor[iplus - j]
		end

		-- apply carry to current limb 
		if p >= BASE then 
			carry = p // BASE 
			result[i] = p % BASE
			continue
		end 

		carry = 0
		result[i] = p
	end

	return result
end