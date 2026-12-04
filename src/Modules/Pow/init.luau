--!native
--!strict
--!optimize 2

local Pow = {}

local Mul = require("./Mul")
local Div = require("./Div")

Pow.PowInt = require("@self/PowInt")

function Pow.PowLimbs(limbs: {number}, exp: {number}): {number}
	--> exponentiation by squaring
	local result: {number} = {1}
	while #exp > 0 do
		if exp[1] % 2 == 1 then
			result = Mul.MulLimbs(result, limbs)
		end

		limbs = Mul.MulLimbs(limbs, limbs)
		Div.DivByReciprocal(exp, 2, true)
	end
	
	return result
end

return table.freeze(Pow)