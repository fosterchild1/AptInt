--!optimize 2
--!native

local Intermediate = {}

local Add = require("./Backend/Add")
local Sub = require("./Backend/Sub")
local Mul = require("./Backend/Mul")
local Radix = require("./Backend/Radix")
local Cmp = require("./Backend/Cmp")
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

local function ToView(n: AptInt): IntView
	return {
		limbs = n.limbs,
		viewStart = 1,
		viewEnd = #n.limbs
	}
end

local function FromView(view: IntView): AptInt
	local viewStart: number, viewEnd: number = view.viewStart, view.viewEnd
	
	local signum: number = ((viewEnd - viewStart + 1) == 0 and 0 or 1)
	
	--> if it spans the whole view, doesnt need cropping
	if viewStart == 1 and viewEnd == #view.limbs then
		return setmetatable({
			limbs = view.limbs,
			signum = signum
		}, APTINT_MTBL :: never) :: AptInt
	end
	
	--> needs to be cropped, view is only a part of limbs
	return setmetatable({
		limbs = tmove(view.limbs, viewStart, viewEnd, 1, {}),
		signum = signum,
	}, APTINT_MTBL :: never) :: AptInt
end

local function FromLimbs(limbs: {number}): AptInt
	return setmetatable({
		limbs = limbs,
		signum = #limbs == 0 and 0 or 1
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
		return Intermediate.Sub(self, NegateRef(term), inPlace)
	end
	
	local resultView: IntView = Add.AddLimbs(ToView(self), ToView(term), inPlace)
	local result: AptInt = (inPlace and self or FromView(resultView))
	
	result.signum = selfSign -- keep sign for same-sign additions	
	return result
end

-- Returns an AptInt equal to <code>a - b</code>.
function Intermediate.Sub(self: AptInt, term: AptInt, inPlace: boolean?): AptInt
	local selfSign: number, termSign: number = self.signum, term.signum
	
	--> CASES
	if termSign == 0 then -- b - 0 = 0
		return (inPlace and self or self:clone())
	elseif selfSign == 0 then -- 0 - b = -b
		local negated = term:Negate()
		if inPlace then
			self.limbs, self.signum = negated.limbs, -termSign
			return self
		end

		return negated
	elseif termSign == -1 and selfSign == 1 then -- a-(-b) = a+b
		return Intermediate.Add(self, NegateRef(term), inPlace)
	elseif termSign == -1 and selfSign == -1 then -- (-a-(-b)) = b-a
		return Intermediate.Sub(NegateRef(self), NegateRef(term), inPlace):Negate(true)
	end
	
	--> a - b = b - a, if a < b
	if Intermediate.LowerThanRaw(self, term) then
		local result: AptInt = Intermediate.Sub(term, self):Negate(true)
		if inPlace then
			self.limbs, self.signum = result.limbs, result.signum
			return self
		end

		return result
	end

	local resultView: IntView = Sub.SubLimbs(ToView(self), ToView(term), inPlace)
	local result: AptInt = (inPlace and self or FromView(resultView))
	return result
end

-- Returns an AptInt equal to <code>a * b</code>.
function Intermediate.Mul(self: AptInt, factor: AptInt): AptInt
	local selfSign: number, factorSign: number = self.signum, factor.signum

	--> CASES
	if selfSign == 0 or factorSign == 0 then
		return FromLimbs({})
	end

	local factorLimbs: {number} = factor.limbs

	--> single limb multiplication
	local resultView: IntView
	if #factorLimbs == 1 then
		resultView = Mul.MulInt(ToView(self), factorLimbs[1])
	else
		resultView = Mul.MulLimbs(ToView(self), ToView(factor))
	end

	local result: AptInt = FromView(resultView)
	result.signum = selfSign * factorSign
	return result
end

-- Returns true if <code>self < num</code>.
function Intermediate.LowerThanRaw(self: AptInt, num: AptInt): boolean
	local selfSign: number, numSign: number = self.signum, num.signum

	--> compare signs first
	if selfSign < numSign then
		return true
	elseif selfSign > numSign then
		return false
	end

	if selfSign == -1 then -- inverted
		return Cmp.LowerThan(ToView(num), ToView(self))
	end

	return Cmp.LowerThan(ToView(self), ToView(num))
end

-- Returns a new string representation of an AptInt
function Intermediate.ToString(self: AptInt): string
	if self.signum == 0 then
		return "0"
	end

	local absValue: string = Radix.ToString(ToView(self))
	return self.signum == 1 and absValue or `-{absValue}`
end

function Intermediate.GiveMetatable(metatable: Types.AptIntMetatable)
	APTINT_MTBL = metatable
end

return table.freeze(Intermediate)