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
	local selfLen: number = Utils.LenView(self)
	local result: IntView = Utils.GetAlloc(selfLen)
	
	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, resultStart: number = self.viewStart, result.viewStart
	
	local carry: number = 0
	for i: number = 0, selfLen - 1 do
		local product: number = selfLimbs[selfStart + i] * num + carry

		carry = floor(product * INV_BASE)
		resultLimbs[resultStart + i] = product % BASE
	end

	if carry > 0 then
		resultLimbs[result.viewEnd + 1] = carry
		result.viewEnd += 1
	end

	return result
end