--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

return function(limbs: IntView, exp: number): IntView
	--> exponentiation by squaring
	--> https://en.wikipedia.org/wiki/Exponentiation_by_squaring

	local result: IntView = ViewUtils.ToView({1})
	
	while exp > 0 do
		if exp % 2 == 1 then
			result = Mul.MulLimbs(limbs, result)
		end

		limbs = Mul.MulLimbs(limbs, limbs)
		exp //= 2
	end

	return result
end