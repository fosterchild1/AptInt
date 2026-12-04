--!native
--!strict
--!optimize 2

local Mul = require("../Mul")

return function(limbs: {number}, exp: number): {number}
	local result: {number} = {1}
	while exp > 0 do
		if exp % 2 == 1 then
			result = Mul.MulLimbs(limbs, result)
		end

		limbs = Mul.MulLimbs(limbs, limbs)
		exp //= 2
	end

	return result
end