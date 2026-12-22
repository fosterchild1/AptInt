--!native
--!strict
--!optimize 2

local Utils = require("../Utils/Utils")
local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

const BASE: number = Constants.BASE

return function(self: IntView, minuend: number, result: IntView)
	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, resultStart: number = self.viewStart, result.viewStart

	local len: number = ViewUtils.Len(self)
	local selfEnd: number = self.viewEnd
	
	local borrow: number = minuend
	for i: number = 0, len - 1 do
		local diff: number = selfLimbs[selfStart + i] - borrow

		if diff < 0 then
			resultLimbs[resultStart + i] = diff + BASE
			borrow = 1
			continue
		end

		--> no more borrow: copy the remaining limbs
		resultLimbs[resultStart + i] = diff
		tmove(selfLimbs, selfStart + i + 1, selfEnd, resultStart + i + 1, resultLimbs)
		break
	end

	result.viewEnd = resultStart + len - 1
	Utils.StripLeadingZeros(result)
	return result
end