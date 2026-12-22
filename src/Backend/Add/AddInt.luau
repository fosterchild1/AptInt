--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local ViewUtils = require("../Utils/ViewUtils")
local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const BASE: number = Constants.BASE

return function(self: IntView, addend: number, result: IntView)
	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, resultStart: number = self.viewStart, result.viewStart

	local len: number = ViewUtils.Len(self)
	local selfEnd: number = self.viewEnd

	result.viewEnd = resultStart + len - 1

	local carry: number = addend
	for i: number = 0, len - 1 do
		local sum: number = selfLimbs[selfStart + i] + carry

		if sum >= BASE then
			resultLimbs[resultStart + i] = sum - BASE
			carry = 1
			continue
		end

		--> no more carry: copy the remaining limbs
		resultLimbs[resultStart + i] = sum
		tmove(selfLimbs, selfStart + i + 1, selfEnd, resultStart + i + 1, resultLimbs)
		return result
	end

	if carry > 0 then
		result.viewEnd += 1
		resultLimbs[result.viewEnd] = carry
	end
	
	return result
end