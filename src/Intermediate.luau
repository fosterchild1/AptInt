--!optimize 2
--!native

local Intermediate = {}

local Add = require("./Backend/Add")
local Types = require("./Types")

type AptInt = Types.AptInt
type IntView = Types.IntView

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

local APTINT_MTBL: Types.AptIntMetatable = {} :: Types.AptIntMetatable

local function NegateRef(n: AptInt): AptInt
	return setmetatable({
		limbs = n.limbs,
		signum = -n.signum
	}, APTINT_MTBL :: never) :: AptInt
end

local function ToView(limbs: {number}): IntView
	return {
		limbs = limbs,
		viewStart = 1,
		viewEnd = #limbs
	}
end

local function FromView(view: IntView): AptInt
	local limbs: {number} = {}
	tmove(view.limbs, view.viewStart, view.viewEnd, 1, limbs)
	
	return setmetatable({
		limbs = limbs,
		signum = #limbs == 0 and 0 or 1,
	}, APTINT_MTBL :: never) :: AptInt
end

local function CloneView(view: IntView): IntView
	return {
		limbs = tclone(view.limbs),
		viewStart = view.viewStart,
		viewEnd = view.viewEnd
	}
end

-- Returns an AptInt equal to <code>a + b</code>.
function Intermediate.Add(self: AptInt, term: AptInt, inPlace: boolean?): AptInt
	local selfSign: number, termSign: number = self.signum, term.signum

	--> CASES
	if termSign == 0 then
		return (inPlace and self or self:clone())
	elseif selfSign == 0 then
		local clone: AptInt = term:clone()
		if inPlace then 
			self.limbs, self.signum = clone.limbs, clone.signum
		end

		return term
	elseif selfSign == -1 and termSign == 1 then -- -a+b = b+(-a) = b-a
		return Intermediate.Sub(NegateRef(self), term, inPlace):Negate(true)
	elseif selfSign ~= termSign then -- +a+(-b)=a-b
		return self:SubtractRaw(NegateRef(term), inPlace)
	end
	
	local resultLimbs: IntView = Add.AddLimbs(ToView(self.limbs), ToView(term.limbs), inPlace)
	local result: AptInt = (inPlace and self or FromView(resultLimbs))
	
	result.signum = selfSign -- keep sign for same-sign additions	
	return result
end

function Intermediate.GiveMetatable(metatable: Types.AptIntMetatable)
	APTINT_MTBL = metatable
end

return table.freeze(Intermediate)