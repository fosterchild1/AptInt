--!native
--!strict
--!optimize 2

local Pow = {}

local ViewUtils = require("./Utils/ViewUtils")
local Mul = require("./Mul")
local Div = require("./Div")
local Types = require("../Types")

type IntView = Types.IntView

Pow.PowInt = require("@self/PowInt")

function Pow.PowLimbs(self: IntView, exp: IntView): IntView
	--> exponentiation by squaring
	local result: IntView = {limbs = {1}, viewStart = 1, viewEnd = 1}
	
	while ViewUtils.Len(exp) > 0 do
		if exp.limbs[exp.viewStart] % 2 == 1 then
			result = Mul.MulLimbs(result, self)
		end

		self = Mul.MulLimbs(self, self)
		Div.DivByReciprocal(exp, 2, true)
	end
	
	return result
end

return table.freeze(Pow)