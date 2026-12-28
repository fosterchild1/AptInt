--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Add = require("../Add")
local Div = require("../Div")
local Cmp = require("../Cmp")
local Types = require("../../Types")

type IntView = Types.IntView

const ToView = ViewUtils.ToView
const AddLimbs = Add.AddLimbs

const tcreate: (number, number) -> {number} = table.create

return function(n: IntView, rp: IntView, tp: IntView)
	-- https://en.wikipedia.org/wiki/Integer_square_root#Algorithm_using_Newton's_method
	
	local half: number = (ViewUtils.Len(n) + 1)//2

	local prev1: IntView = ViewUtils.ViewLower(tp, half + 1)
	local x1: IntView = ViewUtils.ViewSlice(tp, half + 1, 2*half + 1)
	
	local q: IntView = ViewUtils.ViewSlice(tp, 2*half + 2, 3*half + 2)
	local divTP: IntView = ViewUtils.ViewUpper(tp, 3*half + 3)

	--> zero out getalloc, and set prev1 = BASE^half
	for i: number = prev1.viewStart, prev1.viewEnd do prev1.limbs[i] = 0 end
	prev1.limbs[prev1.viewEnd] = 1

	while true do
		Div.DivInto(n, prev1, q, divTP)
		AddLimbs(prev1, q, x1)
		Div.DivByReciprocal(x1, 2, x1)
		
		if Cmp.LowerOrEqual(prev1, x1) then
			return ViewUtils.Replace(rp, prev1)
		end
		
		--> a second comparison is not needed, starting above the sqrt every time
		--> makes it useless

		prev1, x1 = x1, prev1  --> swap, so they never alias
	end
end