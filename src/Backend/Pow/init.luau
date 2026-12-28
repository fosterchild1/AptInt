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
	--> https://en.wikipedia.org/wiki/Exponentiation_by_squaring
	
	local result: IntView = ViewUtils.ToView({1})
	exp = ViewUtils.Clone(exp)
	
	while ViewUtils.Len(exp) > 0 do
		if exp.limbs[exp.viewStart] % 2 == 1 then
			result = Mul.MulLimbs(result, self)
		end

		self = Mul.MulLimbs(self, self)
		Div.DivByReciprocal(exp, 2, exp)
	end
	
	return result
end

return table.freeze(Pow)