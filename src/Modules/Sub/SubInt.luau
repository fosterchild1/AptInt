--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

return function(self: {number}, num: number, inPlace: boolean?): {number}
	local result: {number} = (inPlace and self or tclone(self))
	local diff: number = result[1] - num

	if diff >= 0 then result[1] = diff return result end

	--> first step of carry loop: carry = num
	result[1] = diff + BASE

	local resultIndex: number = 2
	while true do
		diff = (result[resultIndex] or 0) - 1
		if diff < 0 then
			result[resultIndex] = diff + BASE
			resultIndex += 1
			continue
		end

		result[resultIndex] = diff
		break
	end

	Utils.StripLeadingZeros(result)
	return result
end