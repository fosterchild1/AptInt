--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local ViewUtils = require("../Utils/ViewUtils")
local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

--> TODO: modify with new self, addend, result syntax
return function(self: IntView, addend: number, inPlace: boolean?): IntView
	local result: IntView = (inPlace and self or ViewUtils.Clone(self))
	local resultLimbs: {number} = result.limbs
	
	local sum: number = resultLimbs[result.viewStart] + addend
	local carry: number = 0

	if sum >= BASE then
		resultLimbs[result.viewStart] = sum - BASE
		carry = 1
	else
		resultLimbs[result.viewStart] = sum
		return result
	end
	
	--> carry loop
	local carry: number = 0
	for i: number = result.viewStart, result.viewEnd do
		local sum: number = carry + resultLimbs[i]

		if sum >= BASE then
			resultLimbs[i] = sum - BASE
			carry = 1
			continue
		end
		
		resultLimbs[i] = sum
		carry = 0
		break
	end
	
	if carry > 0 then 
		resultLimbs[result.viewEnd + 1] = carry 
		result.viewEnd += 1
	end
	return result
end