--!native
--!strict
--!optimize 2

local Add = require("../Add")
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

const tcreate: (number, number) -> {number} = table.create

return function(n: IntView): IntView
	local prev2: IntView = ToView{1}

	-- local prev1 = AP_ONE:LeftShift((#n.limbs-1)//2) -- initial guess
	local prev1: {number} = tcreate(Utils.Len(n)//2, 0)-- ^^
	prev1[#prev1] = 1
	
	local prevView: IntView = Utils.ToView(prev1)

	while true do
		local q: IntView, _: IntView = Div.DivLimbs(n, prevView)
		local x1: IntView = Div.DivByReciprocal(AddLimbs(prevView, q), 2, true)

		if Cmp.Equals(x1, prevView) then
			return x1
		end

		if Cmp.Equals(x1, prev2) then
			return (Cmp.LowerThan(x1, prevView) and x1 or prevView) -- min(x1, prev1)
		end

		prev2, prevView = prevView, x1
	end
end