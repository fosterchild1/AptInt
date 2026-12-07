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

return function(self: IntView, num: number): IntView
	local selfLen: number = Utils.Len(self)
	local result: IntView = Utils.GetAlloc(selfLen)
	
	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number = self.viewStart - 1 -- -1 because loop starts at 1
	
	local carry: number = 0
	for i: number = 1, selfLen do
		local product: number = selfLimbs[selfStart + i] * num + carry

		carry = floor(product * INV_BASE)
		resultLimbs[i] = product % BASE
	end

	if carry > 0 then
		resultLimbs[selfLen + 1] = carry
		result.viewEnd += 1
	end

	return result
end