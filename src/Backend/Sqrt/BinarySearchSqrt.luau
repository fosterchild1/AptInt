--!native
--!strict
--!optimize 2

local Add = require("../Add")
local Sub = require("../Sub")
local Mul = require("../Mul")
local Div = require("../Div")
local Cmp = require("../Cmp")
local Utils = require("../Utils")
local Types = require("../../Types")

type IntView = Types.IntView

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const ToView = Utils.ToView
const AddLimbs = Add.AddLimbs

-- =================
--> NORMAL CONSTANTS
-- =================

const tcreate: (number, number) -> {number} = table.create

return function(n: IntView) : IntView
	--> get low and high, range of high to low is BASE
	--> at most log2 BASE checks

	local half: number = (Utils.Len(n) + 1)//2
	local low: {number} = tcreate(half, 0) -- initial guess
	low[#low] = 1

	local high: {number} = tcreate(half+1, 0)
	high[#high] = 1
	
	local lowView: IntView, highView: IntView = ToView(low), ToView(high)

	while Cmp.LowerOrEqual(lowView, highView) do
		local mid: IntView = AddLimbs(lowView, highView)
		Div.DivByReciprocal(mid, 2, true)

		local sq: IntView = Mul.MulLimbs(mid, mid)
		local comparison: number = Cmp.Compare(sq, n)
		if comparison == 0 then -- sq == n
			return mid
		elseif comparison == -1 then -- sq < n
			lowView = Add.AddInt(mid, 1, true)
			continue
		end

		highView = Sub.SubInt(mid, 1, true)
	end

	return highView
end