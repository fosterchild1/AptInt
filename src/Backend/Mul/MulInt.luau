--!native
--!strict
--!optimize 2

local Utils = require("../Utils/Utils")
local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const floor: (number) -> number = math.floor
const tinsert: ({number}, number) -> () = table.insert

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

local function Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end

return function(self: IntView, num: number, result: IntView)
	local selfLen: number = Len(self)

	local selfLimbs: {number}, resultLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, resultStart: number = self.viewStart, result.viewStart
	
	local carry: number = 0
	for i: number = 0, selfLen-1 do
		local product: number = selfLimbs[selfStart + i] * num + carry

		carry = floor(product * INV_BASE)
		resultLimbs[resultStart + i] = product % BASE
	end
	
	result.viewEnd = resultStart + selfLen - 1
	if carry > 0 then
		resultLimbs[resultStart + selfLen] = carry
		result.viewEnd += 1
	end
end