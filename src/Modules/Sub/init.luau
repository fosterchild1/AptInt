--!native
--!strict
--!optimize 2

local Sub = {}

local Utils = require("./Utils")
local Constants = require("../Constants")

const tclone: ({number}) -> {number} = table.clone

const BASE: number = Constants.BASE

Sub.SubInt = require("@self/SubInt")

function Sub.SubLimbs(self: {number}, term: {number}, inPlace: boolean?): {number}
	local result: {number} = (inPlace and self or Utils.GetAlloc(#self, self))
	
	local diff: number = 0
	for i: number, selfDigit: number in self do
		diff += selfDigit - (term[i] or 0)
		
		if diff < 0 then
			result[i] = diff + BASE
			diff = -1
			continue
		end

		result[i] = diff
		diff = 0
	end
	
	Utils.StripLeadingZeros(result)
	return result
end

return table.freeze(Sub)