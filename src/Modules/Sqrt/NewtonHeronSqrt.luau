--!native
--!strict
--!optimize 2

local Add = require("../Add")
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
	local prev2: {number} = {1}

	-- local prev1 = AP_ONE:LeftShift((#n.view.limbs-1)//2) -- initial guess
	local prev1: {number} = tcreate(#n//2, 0)-- ^^
	prev1[#prev1] = 1

	while true do
		local q: {number}, _: {number} = Div.DivLimbs(n, prev1)
		local x1: {number} = Div.DivByReciprocal(AddLimbs(prev1, q), 2, true)

		if Cmp.Equals(x1, prev1) then
			return x1
		end

		if Cmp.Equals(x1, prev2) then
			return (Cmp.LowerThan(x1, prev1) and x1 or prev1) -- min(x1, prev1)
		end

		prev2, prev1 = prev1, x1
	end
end