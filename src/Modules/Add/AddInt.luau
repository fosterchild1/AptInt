--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local Utils = require("../Utils")

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

return function(self: {number}, sum: number, inPlace: boolean?): {number}
	local result: {number} = (inPlace and self or tclone(self))

	--> carry loop
	local resultIndex: number = 1
	while true do
		sum += result[resultIndex] or 0

		if sum >= BASE then
			result[resultIndex] = sum - BASE
			resultIndex += 1
			sum = 1
			continue
		end

		break
	end

	result[resultIndex] = sum
	return result
end