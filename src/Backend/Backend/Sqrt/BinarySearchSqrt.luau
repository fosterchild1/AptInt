--!native
--!strict
--!optimize 2

local Add = require("../Add")
local Sub = require("../Sub")
local Mul = require("../Mul")
local Div = require("../Div")
local Cmp = require("../Cmp")

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const AddLimbs = Add.AddLimbs

-- =================
--> NORMAL CONSTANTS
-- =================

const tcreate: (number, number) -> {number} = table.create

return function(n: {number}) : {number}
	--> get low and high, range of high to low is BASE
	--> at most BASE_POW checks

	local half: number = (#n + 1)//2
	local low: {number} = tcreate(half, 0) -- initial guess
	low[#low] = 1

	local high: {number} = tcreate(half+1, 0)
	high[#high] = 1

	while Cmp.LowerOrEqualTo(low, high) do
		local mid: {number} = AddLimbs(low, high)
		Div.DivByReciprocal(mid, 2, true)

		local sq: {number} = Mul.MulLimbs(mid, mid)
		local comparison: number = Cmp.Compare(sq, n)
		if comparison == 0 then -- sq == n
			return mid
		elseif comparison == -1 then -- sq < n
			low = Add.AddInt(mid, 1, true)
			continue
		end

		high = Sub.SubByInt(mid, 1, true)
	end

	return high
end