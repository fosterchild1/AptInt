--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

return function(self: IntView, exp: number,
				rp: IntView, tp: IntView)
	
	--> exponentiation by squaring
	--> https://en.wikipedia.org/wiki/Exponentiation_by_squaring
	
	--> slicing
	local size: number = ViewUtils.Len(rp)
	
	local x: IntView = ViewUtils.ViewLower(tp, size)
	local temp: IntView = ViewUtils.ViewSlice(tp, size, 2*size-1)
	local rec: IntView = ViewUtils.ViewUpper(tp, 2*size)
	
	--> set result = 1
	rp.limbs[rp.viewStart] = 1
	rp.viewEnd = rp.viewStart
	
	ViewUtils.Replace(x, self)
	while exp > 0 do
		if exp % 2 == 1 then
			Mul.MulInto(x, rp, temp, rec)
			ViewUtils.Replace(rp, temp)
		end

		exp //= 2
		if exp <= 0 then break end
		
		Mul.MulInto(x, x, temp, rec)
		ViewUtils.Replace(x, temp)
	end
end