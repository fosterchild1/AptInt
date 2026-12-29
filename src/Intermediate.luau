--!optimize 2
--!native

local Intermediate = {}


local ViewUtils = require("./Backend/Utils/ViewUtils")
local Utils = require("./Backend/Utils/Utils")
local Add = require("./Backend/Add")
local Sub = require("./Backend/Sub")
local Mul = require("./Backend/Mul")
local Div = require("./Backend/Div")
local Pow = require("./Backend/Pow")
local Sqrt = require("./Backend/Sqrt")
local Radix = require("./Backend/Radix")
local Cmp = require("./Backend/Cmp")
local Types = require("./Types")

type AptInt = Types.AptInt
type IntView = Types.IntView

const max: (number, number) -> number = math.max
const log: (number, number) -> number = math.log
const floor: (number) -> number = math.floor
const sign: (number) -> number = math.sign
const abs: (number) -> number = math.abs

const bband: (number, number) -> number = bit32.band

const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move

local APTINT_MTBL: Types.AptIntMetatable = {} :: Types.AptIntMetatable

local function NegateRef(n: AptInt): AptInt
	return setmetatable({
		limbs = n.limbs,
		signum = -n.signum
	}, APTINT_MTBL :: never) :: AptInt
end

local function ToView(a: AptInt): IntView return ViewUtils.ToView(a.limbs) end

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

local function CorrectRemainder(self: AptInt, divisor: AptInt, remainder: AptInt): AptInt
	local selfSign: number, divSign: number = self.signum, divisor.signum
	local sameSign: boolean = selfSign == divSign

	if remainder.signum == 0 then return remainder end

	if sameSign and divSign == -1 then
		remainder.signum = -1
		return remainder
	elseif selfSign == 1 and divSign == -1 then
		return Intermediate.Add(divisor, remainder)
	elseif not sameSign then -- selfsign -1, divsign 1
		remainder.signum = 1
		return Intermediate.Sub(divisor, remainder)
	end

	return remainder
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
	
	--> perform addition
	local selfView: IntView = ToView(self)
	
	local maxLen: number = max(#self.limbs, #term.limbs)
	local resultView: IntView = (inPlace and selfView or Utils.GetAlloc(maxLen))
	Add.AddLimbs(selfView, ToView(term), resultView)
	
	--> convert to aptint
	local result: AptInt = (inPlace and self or FromView(resultView))
	result.signum = selfSign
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
	if Intermediate.LowerThan(self, term) then
		local result: AptInt = Intermediate.Sub(term, self):Negate(true)
		if inPlace then
			self.limbs, self.signum = result.limbs, result.signum
			return self
		end

		return result
	end
	
	--> perform subtraction
	local selfView: IntView = ToView(self)
	local resultView: IntView = (inPlace and selfView or Utils.GetAlloc(#self.limbs))
	Sub.SubLimbs(selfView, ToView(term), resultView)
	
	--> convert to aptint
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

	local selfView: IntView = ToView(self)
	local resultView: IntView
	if #factorLimbs == 1 then -- single limb multiplication
		resultView = Utils.GetAlloc(ViewUtils.Len(selfView))
		Mul.MulInt(ToView(self), factorLimbs[1], resultView)
	else
		ViewUtils.ReserveViews(500_000) -- TODO: actually calculate this
		resultView = Mul.MulLimbs(ToView(self), ToView(factor))
	end

	local result: AptInt = FromView(resultView)
	result.signum = selfSign * factorSign
	
	ViewUtils.CleanupViews() -- TODO             ^^^^^^^^^^^^^^^^^^^^^^^^
	return result
end

-- Returns the quotient and remainder of a / b.
function Intermediate.Div(self: AptInt, divisor: AptInt): (AptInt, AptInt)
	local divSign: number, selfSign: number = divisor.signum, self.signum
	local sameSign: boolean = divSign == selfSign

	--> CASES
	local selfView: IntView, divisorView: IntView = ToView(self), ToView(divisor)
	if divSign == 0 or selfSign == 0 then -- division by 0
		return FromLimbs({}), FromLimbs({})
	end

	local comparison: number = Cmp.Compare(selfView, divisorView)
	if comparison == -1 then -- U < V
		local negOne: AptInt
		if selfSign == 1 and divSign == -1 then
			negOne = FromLimbs({1}); negOne.signum = -1
			return negOne, Intermediate.Add(divisor, self)
		elseif selfSign == -1 and divSign == 1 then
			negOne = FromLimbs({1}); negOne.signum = -1
			return negOne, Intermediate.Sub(divisor, NegateRef(self))
		end

		return FromLimbs({}), self:clone()
	elseif comparison == 0 then -- U == V, x/x = 1
		local div: AptInt = FromLimbs({1})
		div.signum = selfSign / divSign

		return div, FromLimbs({})
	end
	
	--> perform division
	local quotView: IntView, remView: IntView
	if ViewUtils.Len(divisorView) == 1 then -- single limb division
		quotView = Utils.GetAlloc(ViewUtils.Len(selfView))
		quotView, remView = Div.DivByInt(selfView, divisorView.limbs[divisorView.viewStart], quotView)
	else
		quotView, remView = Div.DivLimbs(selfView, divisorView)
	end
	
	--> correct remainder
	local remainder: AptInt = FromView(remView)
	remainder = CorrectRemainder(self, divisor, remainder)
	if not sameSign and ViewUtils.Len(remView) > 0 then
		--> floor semantics: mixed-sign non-exact division needs one extra step
		Add.AddInt(quotView, 1, quotView)
	end
	
	local quotient: AptInt = FromView(quotView)
	quotient.signum = sameSign and 1 or -1
	return quotient, remainder
end

-- Returns a new AptInt equal to <code>a % b</code>.
function Intermediate.Mod(self: AptInt, div: AptInt): AptInt
	local divLimbs: {number}, selfLimbs: {number} = div.limbs, self.limbs
	local divLen: number = #divLimbs

	local selfSign: number, divSign: number = self.signum, div.signum

	--> CASES
	if divSign == 0 or selfSign == 0 then
		return FromLimbs({})
	end

	local divFirst: number = divLimbs[1]
	if divLen == 1 and divFirst == 1 then
		return FromLimbs({})
	elseif #selfLimbs == 1 and divLen == 1 then
		local selfFirst: number = selfLimbs[1] * selfSign
		local mod: number = selfFirst % (divFirst * divSign)

		local resultMod: AptInt = FromLimbs({abs(mod)})
		resultMod.signum = sign(mod)
		return resultMod
	end

	--> 2^k mod fast paths
	if divLen == 1 and selfSign == 1 and divSign == 1 then
		local exp: number = log(divFirst, 2)
		if floor(exp) == exp then
			local mod: number = bband(selfLimbs[1], divFirst-1)
			
			local resultMod: AptInt = FromLimbs({abs(mod)})
			resultMod.signum = sign(mod)
			return resultMod
		end
	end

	local _: AptInt, r: AptInt = Intermediate.Div(self, div)
	return r
end

-- Returns a new AptInt equal to <code>a ^ b</code>.
function Intermediate.Pow(self: AptInt, pow: AptInt): AptInt
	local selfSign: number, powSign: number = self.signum, pow.signum
	local selfLimbs: {number}, powLimbs: {number} = self.limbs, pow.limbs

	local powLen: number = #powLimbs
	local oddPow: boolean = powLen > 0 and powLimbs[1] % 2 == 1

	--> CASES
	if powSign ~= 1 then
		return FromLimbs({1})
	elseif selfSign == 0 then
		return FromLimbs({})
	end

	if powLen == 1 and powLimbs[1] == 1 then
		return self:clone()
	elseif #selfLimbs == 1 and selfLimbs[1] == 1 then
		local unit: AptInt = FromLimbs({1})
		if selfSign == -1 and oddPow then
			unit.signum = -1
		end

		return unit
	end
	
	local resultView: IntView
	if powLen == 1 then -- single-limb exponentiation
		resultView = Pow.PowInt(ToView(self), powLimbs[1])
	else
		resultView = Pow.PowLimbs(ToView(self), ToView(pow))
	end

	local result: AptInt = FromView(resultView)
	if selfSign == -1 and oddPow then -- (-x)^k sign handling
		result.signum = -1
	end
	return result
end

-- Returns a new AptInt equal to <code>sqrt(n)</code>.
function Intermediate.sqrt(self: AptInt): AptInt
	if self.signum ~= 1 then
		return FromLimbs({})
	end

	return FromView(Sqrt.ISqrtLimbs(ToView(self)))
end


-- Returns true if <code>self < num</code>.
function Intermediate.LowerThan(self: AptInt, num: AptInt): boolean
	local selfSign: number, numSign: number = self.signum, num.signum

	--> compare signs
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

-- Returns true if <code>self == num</code>.
function Intermediate.Equals(self: AptInt, num: AptInt): boolean
	if self.signum ~= num.signum then
		return false
	end

	return Cmp.Equals(ToView(self), ToView(num))
end

-- Returns true if <code>self <= num</code>.
function Intermediate.LowerOrEqual(self: AptInt, num: AptInt): boolean
	local selfSign: number, numSign: number = self.signum, num.signum

	--> compare signs
	if selfSign < numSign then
		return true
	elseif selfSign > numSign then
		return false
	end

	if selfSign == -1 then
		return Cmp.LowerOrEqual(ToView(num), ToView(self))
	end

	return Cmp.LowerOrEqual(ToView(self), ToView(num))
end

-- Returns the string representation of <code>self</self>
function Intermediate.ToString(self: AptInt): string
	if self.signum == 0 then
		return "0"
	end

	local absValue: string = Radix.ToString(ToView(self))
	return self.signum == 1 and absValue or `-{absValue}`
end

function Intermediate.FromString(str: string): ({number}, number)
	local view: IntView, signum: number = Radix.FromString(str)
	return view.limbs, signum
end

function Intermediate.GiveMetatable(metatable: Types.AptIntMetatable)
	--> This is really ugly
	APTINT_MTBL = metatable
end

return table.freeze(Intermediate)