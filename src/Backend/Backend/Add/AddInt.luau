--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local Utils = require("../Utils")
local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

return function(self: IntView, sum: number, inPlace: boolean?): IntView
	local result: IntView = (inPlace and self or Utils.CloneView(self))
	local resultLimbs: {number} = result.limbs
	
	--> carry loop
	local carry: number = 0
	for i: number = result.viewStart, result.viewEnd do
		local sum: number = carry + resultLimbs[i]

		if sum >= BASE then
			resultLimbs[i] = sum - BASE
			carry = 1
			continue
		end

		break
	end
	
	if carry > 0 then resultLimbs[result.viewEnd + 1] = carry end
	return result
end