--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Add = require("../Add")
local Sub = require("../Sub")
local Mul = require("../Mul")
local Div = require("../Div")
local Cmp = require("../Cmp")
local Types = require("../../Types")

type IntView = Types.IntView

const ToView = ViewUtils.ToView
const AddLimbs = Add.AddLimbs

const tcreate: (number, number) -> {number} = table.create

return function(n: IntView, rp: IntView, tp: IntView)
	--> get low and high, range of high to low is BASE
	--> at most log2 BASE checks
	local half: number = (ViewUtils.Len(n) + 1)//2
	
	local low: IntView = ViewUtils.ViewLower(tp, half)
	local high: IntView = ViewUtils.ViewSlice(tp, half + 1, 2*half + 1)
	local sqSlice: IntView = ViewUtils.ViewUpper(tp, 2*half+2)
	
	--> zero out the getalloc data, then set low = 10...0 and high = 10...0
	local lowLimbs: {number}, highLimbs: {number} = low.limbs, high.limbs
	for i: number = low.viewStart, low.viewEnd do lowLimbs[i] = 0 end
	for i: number = high.viewStart, high.viewEnd do highLimbs[i] = 0 end
	low.limbs[low.viewEnd] = 1
	high.limbs[high.viewEnd] = 1
	
	while Cmp.LowerOrEqual(low, high) do
		AddLimbs(low, high, rp)
		Div.DivByReciprocal(rp, 2, rp)
		
		-- mul always go to basecase, tp doesnt matter
		Mul.MulInto(rp, rp, sqSlice, sqSlice)
		
		local comparison: number = Cmp.Compare(sqSlice, n)
		if comparison == 0 then -- sq == n
			return
		elseif comparison == -1 then -- sq < n
			Add.AddInt(rp, 1, low)
			continue
		end

		Sub.SubInt(rp, 1, high)
	end
	
	ViewUtils.Replace(rp, high)
end