--!native
--!strict
--!optimize 2

local Mul = {}

local Utils = require("./Utils/Utils")
local ViewUtils = require("./Utils/ViewUtils")
local ScratchUtils = require("./Utils/ScratchUtils")
local Constants = require("../Constants")
local Add = require("./Add")
local Sub = require("./Sub")
local Cmp = require("./Cmp")
local Types = require("../Types")

type IntView = Types.IntView

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const ReturnAlloc = Utils.ReturnAlloc
const ViewLower = ViewUtils.ViewLower
const ViewUpper = ViewUtils.ViewUpper
const ViewSlice = ViewUtils.ViewSlice
const LeftShift = Utils.LeftShift

const AddLimbs = Add.AddLimbs
const SubLimbs = Sub.SubLimbs

const floor: (number) -> number = math.floor
const max: (number, number) -> number = math.max
const min: (number, number) -> number = math.min

const tclone: ({number}) -> {number} = table.clone
const tinsert: ({number}, number) -> () = table.insert

-- =================
--> NORMAL CONSTANTS
-- =================

const KARATSUBA_THRESHOLD: number = Constants.KARATSUBA_THRESHOLD
const TOOM3_THRESHOLD: number = Constants.TOOM3_THRESHOLD

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

-- ==========
--> FUNCTIONS
-- ==========
Mul.MulInt = require("@self/MulInt")
Mul.MulBasecase = require("@self/MulBasecase")

local function MulKaratsuba(a: IntView, b: IntView, 
							rp: IntView, tp: IntView)
	
	local m2: number = (max(ViewUtils.Len(a), ViewUtils.Len(b)) + 1)//2

	local a0: IntView, b0: IntView = ViewLower(a, m2), ViewLower(b, m2)
	local a1: IntView, b1: IntView = ViewUpper(a, m2), ViewUpper(b, m2)
	
	local p0Slice: IntView = ViewLower(rp, 2*m2)
	local p2Slice: IntView = ViewUpper(rp, 2*m2)
	
	local a0a1Slice: IntView = ViewLower(tp, m2+1)
	local b0b1Slice: IntView = ViewSlice(tp, m2+1, 2*m2+1)
	
	local p1rp: IntView = ViewSlice(tp, 2*m2+2, 4*m2+3)
	local p1tp: IntView = ViewUpper(tp, 4*m2+4)
	--print(p0Slice, p2Slice, a0a1Slice, b0b1Slice, p1rp, p1tp)
	--> do not need any allocations, they will recurse down eventually into mulbasecase
	local p0: IntView = Mul.MulInto(a0, b0, p0Slice, p1tp)
	local p2: IntView = Mul.MulInto(a1, b1, p2Slice, p1tp)
	
	--> p1 = (a0+a1)(b0+b1)
	AddLimbs(a0, a1, a0a1Slice); AddLimbs(b0, b1, b0b1Slice)
	
	local p1: IntView = Mul.MulInto(a0a1Slice, b0b1Slice, p1rp, p1tp)
	
	--> result is now [ p2 ][ p0 ] = p2 << m2*2 + p0
	--> result needs to be = (p2 << m2 + (p1 - p2 - p0)) << m2 + p0
	local rpAddend: IntView = ViewSlice(rp, m2, 4*m2-1)
	--print(p1, p2, p0)
	SubLimbs(p1, p2, p1)
	SubLimbs(p1, p0, p1)
	
	AddLimbs(rpAddend, p1, rpAddend)
end

local function MulToom3(x: {number}, y: {number}): {number}
	local largest: number = max(#x, #y)

	local k: number = largest//3
	local khalf: number = k//2
	local r: number = largest*2//3

	--> get slices
	local x0: {number}, x1: {number} = GetLower(x, k), GetSlice(x, k+1, 2*k)
	local x2: {number} = GetSlice(x, 2*k+1, 2*k+r)

	local y0: {number}, y1: {number} = GetLower(y, k), GetSlice(y, k+1, 2*k)
	local y2: {number} = GetSlice(y, 2*k+1, 2*k+r)
	
	local da1: {number} = AddLimbs(x2, x0)
	local db1: {number} = AddLimbs(y2, y0)
	
	--> these can be negative so we have to account for their sign
	local da1neg: boolean, db1neg: boolean = Cmp.LowerThan(da1, x1), Cmp.LowerThan(db1, y1)
	local vm1lhs: {number} = da1neg and SubLimbs(x1, da1) or SubLimbs(da1, x1)
	local vm1rhs: {number} = db1neg and SubLimbs(y1, db1) or SubLimbs(db1, y1)
	
	local vm1: {number} = Mul.MulLimbs(vm1lhs, vm1rhs)
	local vm1neg: boolean = da1neg ~= db1neg
	
	da1 = AddLimbs(da1, x1, true)
	db1 = AddLimbs(db1, y1, true)

	ReturnAlloc(x1); ReturnAlloc(y1)
	ReturnAlloc(vm1lhs); ReturnAlloc(vm1rhs)
	local v0: {number} = Mul.MulLimbs(x0, y0)
	local v1: {number} = Mul.MulLimbs(da1, db1)
	
	da1 = AddLimbs(da1, x2, true)
	db1 = AddLimbs(db1, y2, true)

	local v2: {number} = SubLimbs(AddLimbs(da1, da1, true), x0, true)
	v2 = Mul.MulLimbs(v2, SubLimbs(AddLimbs(db1, db1, true), y0, true))
	
	ReturnAlloc(da1); ReturnAlloc(db1)
	ReturnAlloc(x0); ReturnAlloc(y0)
	local vinf: {number} = Mul.MulLimbs(x2, y2)
	
	--> all divisions here are single-limb, so they are linear.
	v2 = (vm1neg and AddLimbs(v2, vm1, true) or SubLimbs(v2, vm1, true))
	local tm1: {number} = vm1neg and AddLimbs(v1, vm1) or SubLimbs(v1, vm1)
	Utils.DivByReciprocal(v2, 3, true)
	Utils.DivByReciprocal(tm1, 2, true)
	
	v1 = SubLimbs(v1, v0, true)
	
	ReturnAlloc(vm1)
	local vinf2: {number} = AddLimbs(vinf, vinf)
	
	Utils.DivByReciprocal(SubLimbs(v2, v1, true), 2, true)
	v1 = SubLimbs(SubLimbs(v1, tm1, true), vinf, true)
	v2 = SubLimbs(v2, vinf2, true)
	tm1 = SubLimbs(tm1, v2, true)
	
	--> combine to get result = (vinf << 4k) + (v2 << 3k) + (v1 << 2k) + (tm1 << k) + v0
	local result: {number} = LeftShift(vinf, k, true)
	result = AddLimbs(result, v2, true)
	
	LeftShift(result, k, true)
	result = AddLimbs(result, v1, true)
	
	LeftShift(result, k, true)
	result = AddLimbs(result, tm1, true)
	
	LeftShift(result, k, true)
	result = AddLimbs(result, v0, true)
	
	--> inside toomcook3, all mullimbs are placed right after eachother
	--> these will be reused by getslice and adds/subs in next toomcook3 call
	ReturnAlloc(x2); ReturnAlloc(y2)
	ReturnAlloc(vinf2, khalf)
	ReturnAlloc(v0, khalf); ReturnAlloc(v1, khalf); ReturnAlloc(v2, khalf); ReturnAlloc(tm1, khalf)
	--> dont return vinf, as its the result
	return result
end

function Mul.MulInto(self: IntView, factor: IntView, 
					rp: IntView, tp: IntView): IntView
	
	local selfLen: number, factorLen: number = ViewUtils.Len(self), ViewUtils.Len(factor)
	
	if selfLen < KARATSUBA_THRESHOLD or factorLen < KARATSUBA_THRESHOLD then
		Mul.MulBasecase(self, factor, rp)
	else--[[if selfLen < TOOM3_THRESHOLD or factorLen < TOOM3_THRESHOLD then]]
		MulKaratsuba(self, factor, rp, tp)
	--[[else
		MulToom3(self, factor, rp, tp)]]
	end
	
	Utils.StripLeadingZeros(rp)
	return rp
end

function Mul.MulLimbs(self: IntView, factor: IntView): IntView
	local selfLen: number, factorLen: number = ViewUtils.Len(self), ViewUtils.Len(factor)
	
	local rp: IntView, tp: IntView
	local rpLen: number, tpLen: number
	
	if selfLen < KARATSUBA_THRESHOLD or factorLen < KARATSUBA_THRESHOLD then
		rp = Utils.GetAlloc(selfLen + factorLen)
		Mul.MulBasecase(self, factor, rp)
	else--[[if selfLen < TOOM3_THRESHOLD or factorLen < TOOM3_THRESHOLD then]]
		rpLen, tpLen = ScratchUtils.SizeMulKaratsuba(self, factor)
		rp, tp = Utils.GetAlloc(rpLen), Utils.GetAlloc(tpLen)

		MulKaratsuba(self, factor, rp, tp)
	--[[else
		MulToom3(self, factor)]]
	end

	if tp then Utils.ReturnAlloc(tp) end
	
	Utils.StripLeadingZeros(rp)
	return rp
end

return table.freeze(Mul)