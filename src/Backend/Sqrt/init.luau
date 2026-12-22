--!native
--!strict
--!optimize 2

local Sqrt = {}

local Utils = require("./Utils/Utils")
local ViewUtils = require("./Utils/ViewUtils")
local ScratchUtils = require("./Utils/ScratchUtils")
local Constants = require("../Constants")
local Add = require("./Add")
local Sub = require("./Sub")
local Mul = require("./Mul")
local Div = require("./Div")
local Cmp = require("./Cmp")
local Types = require("../Types")

type IntView = Types.IntView

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const ReturnAlloc = Utils.ReturnAlloc
const GetUpper = Utils.GetUpper
const GetLower = Utils.GetLower
const GetSlice = Utils.GetSlice
const LeftShift = Utils.LeftShift

const AddLimbs = Add.AddLimbs
const SubLimbs = Sub.SubLimbs

-- =================
--> NORMAL CONSTANTS
-- =================

const tcreate: (number, number) -> {number} = table.create

const SQRT_KARATSUBA_THRESHOLD: number = Constants.SQRT_KARATSUBA_THRESHOLD
const SQRT_NEWTON_THRESHOLD: number = Constants.SQRT_NEWTON_THRESHOLD

const KARATSUBA_THRESHOLD: number = Constants.KARATSUBA_THRESHOLD
const TOOM3_THRESHOLD: number = Constants.TOOM3_THRESHOLD

Sqrt.BinarySearchSqrt = require("@self/BinarySearchSqrt")
Sqrt.NewtonHeronSqrt = require("@self/NewtonHeronSqrt")

local function KaratsubaSqrt(n: {number}): ({number}, {number})
	-- https://gmplib.org/manual/Square-Root-Algorithm
	-- https://en.wikipedia.org/wiki/Integer_square_root#Karatsuba_square_root_algorithm

	--> needed here too
	local limbLen: number = #n
	if limbLen < SQRT_KARATSUBA_THRESHOLD then
		local isq: {number} = Sqrt.ISqrtLimbs(n)
		local remainder: {number} = SubLimbs(n, Mul.MulLimbs(isq, isq))
		
		ReturnAlloc(remainder)
		return isq, remainder
	end

	--> get splits
	local m: number = limbLen//4
	local m2: number = m*2

	-- s1,r1 = sqrtrem (a3*b + a2)
	local a3a2: {number} = GetUpper(n, m2) -- m2+1
	local s1: {number}, r1: {number} = KaratsubaSqrt(a3a2)

	local a1: {number} = GetSlice(n, m+1, m2) -- takes s2 or q's place, check below

	--> q,u = divrem (r1*b + a1, 2*s1)
	local r1b: {number} = AddLimbs(LeftShift(r1, m, true), a1, true)

	ReturnAlloc(a1) -- free up a1, then ds1 getalloc takes its place
	local ds1: {number} = AddLimbs(s1, s1)
	local q: {number}, u: {number} = Div.DivLimbs(r1b, ds1)

	ReturnAlloc(r1b); ReturnAlloc(ds1) -- a0 takes ds1
	local a0: {number} = GetLower(n, m)

	-- s=s1*b+q
	local s: {number} = AddLimbs(LeftShift(s1, m, true), q, true)
	-- r=u*b+a0-q^2
	local r: {number} = AddLimbs(LeftShift(u, m, true), a0, true)
	
	--> return a3a2 such that one step of mullimbs uses it
	local qLen: number = #q
	ReturnAlloc(a3a2)
	local qSquared: {number} = Mul.MulLimbs(q, q)
	
	local willCorrect: boolean = Cmp.LowerThan(r, qSquared) -- if r will be negative
	r = SubLimbs(r, qSquared, true)
	ReturnAlloc(q)
	
	--> correct
	if willCorrect then
		local s2: {number} = AddLimbs(s, s)
		r = Sub.SubInt(AddLimbs(r, s2, true), 1, true)
		s = Sub.SubInt(s, 1, true)
		
		ReturnAlloc(s2)
	end
	
	return s, r 
end

function Sqrt.ISqrtLimbs(n: IntView): IntView
	local len: number = ViewUtils.Len(n)
	
	local rp: IntView, tp: IntView
	local rpSize: number, tpSize: number
	
	--[[if len >= SQRT_KARATSUBA_THRESHOLD then
		local s: IntView, _: IntView = KaratsubaSqrt(n)
		return s
	elseif len >= SQRT_NEWTON_THRESHOLD then
		rpSize, tpSize = ScratchUtils.SizeBinarySearchSqrt(n)
		rp, tp = Utils.GetAlloc(rpSize), Utils.GetAlloc(tpSize)
		
		return Sqrt.NewtonHeronSqrt(n, rp, tp)
	else]]
		rpSize, tpSize = ScratchUtils.SizeBinarySearchSqrt(n)
		rp, tp = Utils.GetAlloc(rpSize), Utils.GetAlloc(tpSize)
		
		Sqrt.BinarySearchSqrt(n, rp, tp)
	--end

	if tp then Utils.ReturnAlloc(tp) end
	return rp
end

return table.freeze(Sqrt)