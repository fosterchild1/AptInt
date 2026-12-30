--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local ViewUtils = require("../Utils/ViewUtils")
local Types = require("../../Types")

type IntView = Types.IntView

const BASE: number = Constants.BASE

return function(self: IntView, result: IntView)
	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, resultStart: number = self.viewStart, result.viewStart

	local len: number = ViewUtils.Len(self)
	
	local carry: number = 0
	for i: number = 0, len-1 do
		local sum: number = carry + 2*selfLimbs[selfStart + i]

		if sum >= BASE then
			resultLimbs[resultStart + i] = sum - BASE
			carry = 1
			continue
		end
		
		carry = 0
		resultLimbs[resultStart + i] = sum
	end

	result.viewEnd = resultStart + len - 1
	if carry > 0 then
		result.viewEnd += 1
		resultLimbs[result.viewEnd] = carry
	end
end