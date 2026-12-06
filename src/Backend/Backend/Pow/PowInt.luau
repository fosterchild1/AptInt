--!native
--!strict
--!optimize 2

local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

return function(limbs: IntView, exp: number): IntView
	local result: IntView = {limbs = {1}, viewStart = 1, viewEnd = 1}
	
	while exp > 0 do
		if exp % 2 == 1 then
			result = Mul.MulLimbs(limbs, result)
		end

		limbs = Mul.MulLimbs(limbs, limbs)
		exp //= 2
	end

	return result
end