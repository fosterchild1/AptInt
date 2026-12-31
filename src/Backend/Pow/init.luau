--!native
--!strict
--!optimize 2

local Pow = {}

local ViewUtils = require("./Utils/ViewUtils")
local ScratchUtils = require("./Utils/ScratchUtils")
local Utils = require("./Utils/Utils")
local Mul = require("./Mul")
local Div = require("./Div")
local Types = require("../Types")

type IntView = Types.IntView

Pow.PowInt = require("@self/PowInt")

function Pow.PowLimbs(self: IntView, exp: IntView,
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
	
	--> TODO: this allocates here and when it grows, pre-allocate from the start
	exp = ViewUtils.Clone(exp)
	
	while ViewUtils.Len(exp) > 0 do
		if exp.limbs[exp.viewStart] % 2 == 1 then
			Mul.MulInto(rp, x, temp, rec)
			ViewUtils.Replace(rp, temp)
		end

		Div.DivByReciprocal(exp, 2, exp)
		if ViewUtils.Len(exp) <= 0 then break end
		
		Mul.MulInto(x, x, temp, rec)
		ViewUtils.Replace(x, temp)
	end
end

function Pow.Pow(self: IntView, exp: IntView): IntView
	local len = ViewUtils.Len(exp)
	
	local rp: IntView, tp: IntView
	local rpSize: number, tpSize: number
	
	if len == 1 then
		local expInt: number = exp.limbs[exp.viewStart]
		rpSize, tpSize = ScratchUtils.SizePowInt(self, expInt)
		rp, tp = Utils.GetAlloc(rpSize), Utils.GetAlloc(tpSize)
		Pow.PowInt(self, expInt, rp, tp)
	else
		rpSize, tpSize = ScratchUtils.SizePow(self, exp)
		rp, tp = Utils.GetAlloc(rpSize), Utils.GetAlloc(tpSize)
		
		Pow.PowLimbs(self, exp, rp, tp)
	end
	
	Utils.ReturnAlloc(tp)
	return rp
end

return table.freeze(Pow)