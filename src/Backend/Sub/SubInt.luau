--!native
--!strict
--!optimize 2

local Utils = require("../Utils/Utils")
local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

return function(self: IntView, minuend: number, inPlace: boolean?): IntView
	local result: IntView = (inPlace and self or ViewUtils.Clone(self))
	local resultLimbs: {number} = result.limbs
	
	local diff: number = resultLimbs[result.viewStart] - minuend
	local borrow: number = 0

	if diff < 0 then
		resultLimbs[result.viewStart] = diff + BASE
		borrow = -1
	else
		resultLimbs[result.viewStart] = diff
		
		--> no borrow needed
		Utils.StripLeadingZeros(result)
		return result
	end
	
	for i: number = result.viewStart + 1, result.viewEnd do
		local diff: number = borrow + resultLimbs[i]
		
		if diff < 0 then
			resultLimbs[i] = diff + BASE
			borrow = -1
			continue
		end
		
		resultLimbs[i] = diff
		break
	end

	Utils.StripLeadingZeros(result)
	return result
end