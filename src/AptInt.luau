--!optimize 2
--!native
--!strict

-- ===============================================================
--[[ 
-- AptInt.luau // fosterchild 2026 - Luau implementation of BigInteger, with added typechecking.
-- Licensed under The Unlicense.

-- Documentation and source can be found at: https://github.com/fosterchild1/AptInt/
--]]
-- ===============================================================

local AptInt = {}
AptInt.__index = AptInt

local Constants = require("./Constants")
local Add = require("./Modules/Add")
local Sub = require("./Modules/Sub")
local Mul = require("./Modules/Mul")
local Div = require("./Modules/Div")
local Sqrt = require("./Modules/Sqrt")
local Pow = require("./Modules/Pow")
local Cmp = require("./Modules/Cmp")
local Radix = require("./Modules/Radix")
local Type = require("./Type")

export type AptInt = Type.AptInt
export type AptIntMetatable = Type.AptIntMetatable
export type ValidMetamethodArgument = Type.ValidMetamethodArgument
export type ValidConstructor = Type.ValidConstructor

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const log10: (number) -> number = math.log10
const log: (number, number) -> number = math.log
const floor: (number) -> number = math.floor
const max: (number, number) -> number = math.max
const abs: (number) -> number = math.abs
const sign: (number) -> number = math.sign

const bband: (number, number) -> number = bit32.band

-- the types here may be off, but native optimizes them more than their actual types
const tcreate: (number, number) -> {number} = table.create
const tinsert: ({number}, number) -> () = table.insert
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move
const tclone: ({number}) -> {number} = table.clone

-- =================
--> NORMAL CONSTANTS
-- =================

const BASE: number = Constants.BASE
const BASE_MASK: number = Constants.BASE_MASK

const RADIX_LEN_CONST: number = Constants.RADIX_LEN_CONST
const MAX_TONUMBER_LEN: number = Constants.MAX_TONUMBER_LEN

local AP_NEG_ONE: AptInt

--> CONSTRUCTOR
local typeConstructors: {[string]: (any) -> ({number}, number)} = {
	["string"] = Radix.FromString,

	["number"] = function(num: number): ({number}, number)
		if num == 0 then
			return {}, 0
		elseif num == -1 then
			return {1}, -1
		end

		local actualSign: number = sign(num)
		num = floor(abs(num))

		local arr: {number} = {}
		while num > 0 do
			tinsert(arr, num % BASE)
			num //= BASE
		end

		return arr, actualSign
	end,

	["table"] = function(tbl: {any}): ({number}, number)	
		local len: number = #tbl
		if len == 0 then
			return {}, 0
		elseif tbl[len] ~= 0 then
			return tbl, 1
		end

		--> strip leading zeros
		while len > 0 and tbl[len] == 0 do
			len -= 1
		end

		if len == 0 then
			return {}, 0
		end

		return tmove(tbl, 1, len, 1, {}), 1
	end,

	["nil"] = function(_: nil): ({number}, number)
		return {}, 0
	end,
}

-- ==================
--> PRIVATE FUNCTIONS
-- ==================

local function ArgumentToAptInt(num: ValidMetamethodArgument?, errContext: string): AptInt
	local bigint: AptInt
	
	if getmetatable(num :: AptInt?) == AptInt then -- is aptint
		return num :: AptInt
	end
		
	local numType: string = typeof(num)
	local constructor = typeConstructors[numType]
	if not constructor then
		error(`attempt to perform arithmetic ({errContext}) on AptInt and {numType}`)
	end
	
	return AptInt.new(num :: ValidConstructor)
end

local function NegateRef(n: AptInt): AptInt
	return setmetatable({
		view = n.view,
		signum = -n.signum
	}, AptInt :: AptInt) :: AptInt
end

local function FromLimbs(limbs: {number}): AptInt
	return setmetatable({
		limbs = limbs,
		viewStart = 0,
		viewEnd = #limbs,
		signum = #limbs == 0 and 0 or 1,
	}, AptInt :: AptInt) :: AptInt
end

local function CorrectRemainder(self: AptInt, divisor: AptInt, remainder: AptInt): AptInt
	local selfSign: number, divSign: number = self.signum, divisor.signum
	local sameSign: boolean = selfSign == divSign
	
	if remainder.signum == 0 then return remainder end

	if sameSign and divSign == -1 then
		remainder.signum = -1
		return remainder
	elseif selfSign == 1 and divSign == -1 then
		return divisor:AddRaw(remainder)
	elseif not sameSign then -- selfsign -1, divsign 1
		remainder.signum = 1
		return divisor:SubtractRaw(remainder)
	end

	return remainder
end

-- ====================
--> METATABLE FUNCTIONS
-- ====================

-- Returns a new AptInt from the given argument.
function AptInt.new(num: ValidConstructor): AptInt
	local limbs: {number}, signum: number = typeConstructors[typeof(num)](num)

	return setmetatable({
		view = {
			limbs = limbs,
			viewStart = 1,
			viewEnd = #limbs,
		},
		signum = signum
	}, AptInt :: AptInt) :: AptInt
end

--> this is ugly
AP_NEG_ONE = AptInt.new(-1)

-- Returns a copy of the AptInt.
function AptInt:clone(): AptInt
	return setmetatable({
		view = {
			limbs = tclone(self.view.limbs),
			viewStart = self.viewStart,
			viewEnd = self.viewEnd,
		},
		signum = self.signum,
	}, AptInt :: AptInt) :: AptInt
end

-- Returns an AptInt with its sign flipped.
function AptInt:Negate(inPlace: boolean): AptInt
	if inPlace then
		self.signum = -self.signum
		return self
	end

	local negated: AptInt = self:clone()
	negated.signum = -negated.signum
	return negated
end

-- =====================
--> ARITHMETIC FUNCTIONS
-- =====================

-- Returns an AptInt equal to <code>a + b</code>.
function AptInt:AddRaw(term: AptInt, inPlace: boolean?): AptInt
	local selfSign: number, termSign: number = self.signum, term.signum

	--> CASES
	if termSign == 0 then
		return (inPlace and self or self:clone())
	elseif selfSign == 0 then
		local clone: AptInt = term:clone()
		if inPlace then 
			self.view.limbs, self.signum = clone.view.limbs, clone.signum
		end

		return term
	elseif selfSign == -1 and termSign == 1 then -- -a+b = b+(-a) = b-a
		return (NegateRef(self):SubtractRaw(term, inPlace)):Negate(true)
	elseif selfSign ~= termSign then -- +a+(-b)=a-b
		return self:SubtractRaw(NegateRef(term), inPlace)
	end
	
	local resultLimbs: {number} = Add.AddLimbs(self.view.limbs, term.view.limbs, inPlace)
	local result: AptInt = (inPlace and self or FromLimbs(resultLimbs))
	result.signum = selfSign -- keep sign for same-sign additions
	return result
end

-- Returns an AptInt equal to <code>a - b</code>.
function AptInt:SubtractRaw(term: AptInt, inPlace: boolean?): AptInt
	local selfSign: number, termSign: number = self.signum, term.signum

	--> CASES
	if termSign == 0 then -- b - 0 = 0
		return (inPlace and self or self:clone())
	elseif selfSign == 0 then -- 0 - b = -b
		local negated = term:Negate()
		if inPlace then
			self.view.limbs, self.signum = negated.view.limbs, -termSign
			return self
		end

		return negated
	elseif termSign == -1 and selfSign == 1 then -- a-(-b) = a+b
		return self:AddRaw(NegateRef(term), inPlace)
	elseif termSign == -1 and selfSign == -1 then -- (-a-(-b)) = b-a
		return (NegateRef(self):SubtractRaw(NegateRef(term), inPlace)):Negate(true)
	end

	if self:LowerThanRaw(term) then
		local result: AptInt = term:SubtractRaw(self):Negate(true)
		if inPlace then
			self.view.limbs, self.signum = result.view.limbs, result.signum
			return self
		end

		return result
	end
	
	local resultLimbs: {number} = Sub.SubLimbs(self.view.limbs, term.view.limbs, inPlace)
	return (inPlace and self or FromLimbs(resultLimbs))
end

-- Returns an AptInt equal to <code>a * b</code>.
function AptInt:MultiplyRaw(factor: AptInt): AptInt
	local selfSign: number, factorSign: number = self.signum, factor.signum

	--> CASES
	if selfSign == 0 or factorSign == 0 then
		return FromLimbs({})
	end
	
	local factorLimbs: {number} = factor.view.limbs
	
	--> single limb multiplication
	local resultLimbs: {number}
	if #factorLimbs == 1 then
		resultLimbs = Mul.MulInt(self.view.limbs, factorLimbs[1])
	else
		resultLimbs = Mul.MulLimbs(self.view.limbs, factorLimbs)
	end
	
	local result: AptInt = FromLimbs(resultLimbs)
	result.signum = selfSign * factorSign
	return result
end

-- Returns the quotient and remainder of a / b.
function AptInt:DivideRaw(divisor: AptInt): (AptInt, AptInt)
	local divSign: number, selfSign: number = divisor.signum, self.signum
	local sameSign: boolean = divSign == selfSign
	
	--> CASES
	local U: {number}, V: {number} = self.view.limbs, divisor.view.limbs
	if divSign == 0 or selfSign == 0 then -- division by 0
		return FromLimbs({}), FromLimbs({})
	end
	
	local comparison: number = Cmp.Compare(U, V)
	if comparison == -1 then -- U < V
		if selfSign == 1 and divSign == -1 then
			return AP_NEG_ONE:clone(), divisor:AddRaw(self)
		elseif selfSign == -1 and divSign == 1 then
			return AP_NEG_ONE:clone(), divisor:SubtractRaw(NegateRef(self))
		end

		return FromLimbs({}), self:clone()
	elseif comparison == 0 then -- U == V, x/x = 1
		local div: AptInt = FromLimbs({1})
		div.signum = selfSign / divSign

		return div, FromLimbs({})
	end
	
	local quotientLimbs: {number}, remLimbs: {number}
	if #V == 1 then -- single limb division
		quotientLimbs, remLimbs = Div.DivByInt(U, V[1])
	else
		quotientLimbs, remLimbs = Div.DivLimbs(U, V)
	end
	
	local quotient: AptInt, remainder: AptInt = FromLimbs(quotientLimbs), FromLimbs(remLimbs)
	
	remainder = CorrectRemainder(self, divisor, remainder)
	if not sameSign and #remLimbs > 0 then
		--> floor semantics: mixed-sign non-exact division needs one extra step
		Add.AddInt(quotient.view.limbs, 1, true)
	end

	quotient.signum = sameSign and 1 or -1
	return quotient, remainder
end

-- Returns a new AptInt equal to <code>a % b</code>.
function AptInt:ModRaw(div: AptInt): AptInt
	local divLimbs: {number}, selfLimbs: {number} = div.view.limbs, self.view.limbs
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
		return AptInt.new(selfFirst % (divFirst * divSign))
	end
	
	--> 2^k mod fast paths
	if divLen == 1 and selfSign == 1 and divSign == 1 then
		local exp: number = log(divFirst, 2)
		if floor(exp) == exp then
			return AptInt.new(bband(selfLimbs[1], divFirst-1))
		end
	end
	
	local _: AptInt, r: AptInt = self:DivideRaw(div)
	return r
end

-- Returns a new AptInt equal to <code>a ^ b</code>.
function AptInt:PowRaw(pow: AptInt): AptInt
	local selfSign: number, powSign: number = self.signum, pow.signum
	local selfLimbs: {number}, powLimbs: {number} = self.view.limbs, pow.view.limbs
	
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

	local resultLimbs: {number}
	if powLen == 1 then -- single-limb exponentiation
		resultLimbs =  Pow.PowInt(selfLimbs, powLimbs[1])
	else
		resultLimbs = Pow.PowLimbs(selfLimbs, tclone(powLimbs))
	end

	local result: AptInt = FromLimbs(resultLimbs)
	if selfSign == -1 and oddPow then
		result.signum = -1
	end

	return result
end

-- Returns a new AptInt equal to <code>sqrt(n)</code>.
function AptInt:sqrt(): AptInt
	--> we compute the isqrt via Newton-Heron iteration for small numbers
	--> for big numbers, we use karatsuba square root algorithm
	if self.signum ~= 1 then
		return FromLimbs({})
	end
	
	return FromLimbs(Sqrt.ISqrtLimbs(self.view.limbs))
end

-- ==============
--> QoL FUNCTIONS
-- ==============

-- Returns a new string representation of an AptInt
function AptInt:ToString(): string
	if self.signum == 0 then
		return "0"
	end
	
	local absValue: string = Radix.ToString(self.view.limbs)
	return self.signum == 1 and absValue or `-{absValue}`
end

-- Returns a double equal to <code>tonumber(x)</code>
function AptInt:ToNumber(): number
	if #(self :: AptInt).view.limbs >= MAX_TONUMBER_LEN then
		return math.huge * (self :: AptInt).signum
	end
	
	return tonumber(self:ToString()) :: number
end

-- Returns a new AptInt equal to <code>math.abs(self)</code>.
function AptInt:Abs(inPlace: boolean?): AptInt
	if inPlace then
		self.signum = abs(self.signum)
		return self
	end
	
	local result: AptInt = self:clone()
	result.signum = abs(result.signum)
	return result
end

-- Returns the maximum value among the arguments passed to the function.
function AptInt:Max(...: AptInt)
	local max: AptInt = self
	
	for _: number, num: AptInt in {...} do
		if num:LowerThanRaw(max) then continue end
		max = num
	end
	
	return max:clone()
end

-- Returns the minimum value among the arguments passed to the function.
function AptInt:Min(...: AptInt)
	local min: AptInt = self

	for _: number, num: AptInt in {...} do
		if min:LowerThanRaw(num) then continue end
		min = num
	end

	return min:clone()
end

-- =====================
--> COMPARISON FUNCTIONS
-- =====================

-- Returns true if <code>self == num</code>.
function AptInt:EqualsRaw(num: AptInt): boolean
	if self.signum ~= num.signum then
		return false
	end

	return Cmp.Equals(self.view.limbs, num.view.limbs)
end

-- Returns true if <code>self < num</code>.
function AptInt:LowerThanRaw(num: AptInt): boolean
	local selfSign: number, numSign: number = self.signum, num.signum

	--> check sign
	if selfSign < numSign then
		return true
	elseif selfSign > numSign then
		return false
	end

	if selfSign == -1 then
		return Cmp.LowerThan(num.view.limbs, self.view.limbs)
	end

	return Cmp.LowerThan(self.view.limbs, num.view.limbs)
end

-- Returns true if <code>self <= num</code>.
function AptInt:LowerOrEqualToRaw(num: AptInt): boolean
	local selfSign: number, numSign: number = self.signum, num.signum

	--> check sign
	if selfSign < numSign then
		return true
	elseif selfSign > numSign then
		return false
	end

	if selfSign == -1 then
		return Cmp.LowerOrEqualTo(num.view.limbs, self.view.limbs)
	end
	
	return Cmp.LowerOrEqualTo(self.view.limbs, num.view.limbs)
end

-- ================
--> OTHER FUNCTIONS
-- ================

-- Returns a new AptInt equal to <code>self*BASE<sup>n</sup></code>
function AptInt:LeftShift(n: number): AptInt
	-- this is the fastest way to leftshift
	local selfSign: number = self.signum
	if selfSign == 0 then
		return FromLimbs({})
	end

	local shifted: AptInt = FromLimbs(tmove(self.view.limbs, 1, #self.view.limbs, n+1, tcreate(n, 0)))
	shifted.signum = selfSign
	return shifted
end

-- Returns a new AptInt equal to <code>self/BASE<sup>n</sup></code>
function AptInt:RightShift(n: number): AptInt
	local selfSign: number = self.signum
	local limbLen: number = #self.view.limbs
	if selfSign == 0 or n >= limbLen then
		return FromLimbs({})
	end

	local shifted: AptInt = FromLimbs(tmove(self.view.limbs, n+1, limbLen, 1, {}))
	shifted.signum = selfSign
	return shifted
end

-- ============
--> METAMETHODS
-- ============

AptInt.__tostring = AptInt.ToString
AptInt.__unm = AptInt.Negate

AptInt.__add = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "add")
	local term2: AptInt = ArgumentToAptInt(b, "add")

	return term1:AddRaw(term2)
end

AptInt.__sub = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "sub")
	local term2: AptInt = ArgumentToAptInt(b, "sub")

	return term1:SubtractRaw(term2)
end

AptInt.__mul = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "mul")
	local term2: AptInt = ArgumentToAptInt(b, "mul")

	return term1:MultiplyRaw(term2)
end

local function divMeta(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "div")
	local term2: AptInt = ArgumentToAptInt(b, "div")

	local quotient: AptInt, _: AptInt = term1:DivideRaw(term2)
	return quotient
end
AptInt.__div, AptInt.__idiv = divMeta, divMeta

AptInt.__mod = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "mod")
	local term2: AptInt = ArgumentToAptInt(b, "mod")

	return term1:ModRaw(term2)
end

AptInt.__pow = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): AptInt
	local term1: AptInt = ArgumentToAptInt(a, "pow")
	local term2: AptInt = ArgumentToAptInt(b, "pow")

	return term1:PowRaw(term2)
end

AptInt.__eq = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): boolean
	local term1: AptInt = ArgumentToAptInt(a, "compare")
	local term2: AptInt = ArgumentToAptInt(b, "compare")

	return term1:EqualsRaw(term2)
end

AptInt.__lt = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): boolean
	local term1: AptInt = ArgumentToAptInt(a, "compare")
	local term2: AptInt = ArgumentToAptInt(b, "compare")

	return term1:LowerThanRaw(term2)
end

AptInt.__le = function(a: ValidMetamethodArgument, b: ValidMetamethodArgument): boolean
	local term1: AptInt = ArgumentToAptInt(a, "compare")
	local term2: AptInt = ArgumentToAptInt(b, "compare")

	return term1:LowerOrEqualToRaw(term2)
end

AptInt.__len = function(n: AptInt): number
	if n.signum == 0 then return 0 end
	
	local limbs: {number} = n.view.limbs
	local len: number = #limbs
	
	if len == 1 then
		return floor(log10(limbs[1])) + 1
	end
	
	--> use the top two instead of top one, just the top one offers innacuracies
	local topVal: number = limbs[len] * BASE + limbs[len - 1]
	return floor(log10(topVal) + (len - 2) * RADIX_LEN_CONST) + 1
end

return table.freeze(AptInt)