--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const floor: (number) -> number = math.floor
const tinsert: ({number}, number) -> () = table.insert

-- =================
--> NORMAL CONSTANTS
-- =================

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

-- ==========
--> FUNCTIONS
-- ==========

return function(self: {number}, num: number): {number}
	local result: {number} = Utils.GetAlloc(#self, self)
	
	local carry: number = 0
	for i: number, limb: number in self do
		local product: number = limb * num + carry

		carry = floor(product * INV_BASE)
		result[i] = product % BASE
	end

	if carry > 0 then
		tinsert(result, carry)
	end

	return result
end