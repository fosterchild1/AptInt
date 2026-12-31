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
Mul.Double = require("@self/Double")
Mul.MulBasecase = require("@self/MulBasecase")

local function Len(view: IntView): number
	return view.viewEnd - view.viewStart + 1
end


local function MulKaratsuba(a: IntView, b: IntView, 
							rp: IntView, tp: IntView)
	--> https://en.wikipedia.org/wiki/Karatsuba_algorithm
	
	local lenA: number, lenB: number = ViewUtils.Len(a), ViewUtils.Len(b)
	rp.viewEnd = rp.viewStart + lenA + lenB - 1
	
	--> TODO: move this to a function
	local rpLimbs: {number} = rp.limbs
	for i: number = rp.viewStart, rp.viewEnd do rpLimbs[i] = 0 end

	local m2: number = (max(lenA, lenB) + 1)//2
	
	local a0: IntView, b0: IntView = ViewLower(a, m2), ViewLower(b, m2)
	local a1: IntView, b1: IntView = ViewUpper(a, m2), ViewUpper(b, m2)
	
	local p0Slice: IntView = ViewLower(rp, 2*m2)
	local p2Slice: IntView = ViewUpper(rp, 2*m2)
	
	local a0a1Slice: IntView = ViewLower(tp, m2+1)
	local b0b1Slice: IntView = ViewSlice(tp, m2+1, 2*m2+1)
	
	local p1rp: IntView = ViewSlice(tp, 2*m2+2, 4*m2+3)
	local p1tp: IntView = ViewUpper(tp, 4*m2+4)

	local p0: IntView = Mul.MulInto(a0, b0, p0Slice, p1tp)
	local p2: IntView = Mul.MulInto(a1, b1, p2Slice, p1tp)
	
	--> p1 = (a0+a1)(b0+b1)
	AddLimbs(a0, a1, a0a1Slice); AddLimbs(b0, b1, b0b1Slice)
	local p1: IntView = Mul.MulInto(a0a1Slice, b0b1Slice, p1rp, p1tp)
	
	--> result is now [ p2 ][ p0 ] = p2 << m2*2 + p0
	--> result needs to be = (p2 << m2 + (p1 - p2 - p0)) << m2 + p0
	local rpAddend: IntView = ViewSlice(rp, m2, 4*m2-1)

	SubLimbs(p1, p2, p1)
	SubLimbs(p1, p0, p1)
	AddLimbs(rpAddend, p1, rpAddend)
end

local function MulToom3(m: IntView, n: IntView,
						rp: IntView, tp: IntView)
	--> https://en.wikipedia.org/wiki/Toom%E2%80%93Cook_multiplication
	--> using Bodrato's sequences for evaluation and interpolation
	
	local lenM: number, lenN: number = ViewUtils.Len(m), ViewUtils.Len(n)
	rp.viewEnd = rp.viewStart + lenM + lenN - 1
	
	local rpLimbs: {number} = rp.limbs
	for i: number = rp.viewStart, rp.viewEnd do rpLimbs[i] = 0 end

	--> splitting
	local large: number = max(lenM, lenN)
	local k: number = (large + 2)//3

	local m0: IntView, m1: IntView = ViewLower(m, k), ViewSlice(m, k, 2*k - 1)
	local m2: IntView = ViewUpper(m, 2*k)

	local n0: IntView, n1: IntView = ViewLower(n, k), ViewSlice(n, k, 2*k - 1)
	local n2: IntView = ViewUpper(n, 2*k)
	
	local rec: IntView = ViewUpper(tp, 12*k+34)
	
	--> evaluation and interpolation. they are combined to reuse scratch space
	--> chosen points: -1, 0, 1, 2, inf
	
	--> v0 and vinf are p(0)q(0) and p(inf)q(inf), which is just m0*n0 and m2*n2
	local v0: IntView = ViewLower(rp, 2*k)
	local vinf: IntView = ViewUpper(rp, 4*k)
	Mul.MulInto(m0, n0, v0, rec)
	Mul.MulInto(m2, n2, vinf, rec)

	--> p0, q0
	local bp0: IntView = ViewLower(tp, k+4)
	local bq0: IntView = ViewSlice(tp, k+4, 2*k+7)
	AddLimbs(m2, m0, bp0)
	AddLimbs(n2, n0, bq0)
	
	--> p(-1), q(-1) for vm1
	--> subtraction can result in a negative number, so we have to account for that
	local da1neg: boolean, db1neg: boolean = Cmp.LowerThan(bp0, m1), Cmp.LowerThan(bq0, n1)
	local pm1: IntView = ViewSlice(tp, 2*k+8, 3*k+8)
	local qm1: IntView = ViewSlice(tp, 3*k+9, 4*k+9)
	if da1neg then SubLimbs(m1, bp0, pm1) else SubLimbs(bp0, m1, pm1) end
	if db1neg then SubLimbs(n1, bq0, qm1) else SubLimbs(bq0, n1, qm1) end
	
	--> vm1
	local vm1neg: boolean = da1neg ~= db1neg
	local vm1: IntView = ViewSlice(tp, 4*k+10, 6*k+18)
	Mul.MulInto(pm1, qm1, vm1, rec)
	
	--> p(1), q(1) for v1
	AddLimbs(bp0, m1, bp0)
	AddLimbs(bq0, n1, bq0)
	local v1: IntView = ViewSlice(tp, 6*k+19, 8*k+23)
	Mul.MulInto(bp0, bq0, v1, rec)
	
	--> p(2), q(2) for v2
	AddLimbs(bp0, m2, bp0)
	AddLimbs(bq0, n2, bq0)
	local v2: IntView = ViewSlice(tp, 8*k+24, 10*k+32)
	Mul.Double(bp0, bp0)
	SubLimbs(bp0, m0, bp0)
	
	Mul.Double(bq0, bq0)
	SubLimbs(bq0, n0, bq0)
	
	Mul.MulInto(bp0, bq0, v2, rec)
	if vm1neg then AddLimbs(v2, vm1, v2) else SubLimbs(v2, vm1, v2) end
	
	local tm1: IntView = vm1
	if vm1neg then AddLimbs(v1, vm1, tm1) else SubLimbs(v1, vm1, tm1) end
	
	Utils.DivByInt(v2, 3, v2)
	Utils.DivByReciprocal(tm1, 2, tm1)
	
	SubLimbs(v1, v0, v1)
	
	local vinf2: IntView = ViewSlice(tp, 10*k+33, 12*k+33)
	Mul.Double(vinf, vinf2)
	
	SubLimbs(v2, v1, v2)
	Utils.DivByReciprocal(v2, 2, v2)
	SubLimbs(v1, tm1, v1)
	SubLimbs(v1, vinf, v1)
	
	SubLimbs(v2, vinf2, v2)
	SubLimbs(tm1, v2, tm1)
	
	--> recomposition
	
	--> result is currently [ v0 ] [ ] [ vinf ]
	--> result needs to be (vinf << 4k) + (v2 << 3k) + (v1 << 2k) + (tm1 << k) + v0
	
	local tm1rp: IntView = ViewUpper(rp, k)
	local v1rp: IntView = ViewUpper(rp, 2*k)
	local v2rp: IntView = ViewUpper(rp, 3*k)
	AddLimbs(tm1rp, tm1, tm1rp)
	AddLimbs(v1rp, v1, v1rp)
	AddLimbs(v2rp, v2, v2rp)
end

function Mul.MulInto(self: IntView, factor: IntView, 
					rp: IntView, tp: IntView): IntView
	
	local selfLen: number, factorLen: number = ViewUtils.Len(self), ViewUtils.Len(factor)
	
	--> multiplying by 0
	if selfLen == 0 or factorLen == 0 then
		rp.viewEnd = rp.viewStart - 1
		return rp
	end
	
	if selfLen < KARATSUBA_THRESHOLD or factorLen < KARATSUBA_THRESHOLD then
		Mul.MulBasecase(self, factor, rp)
	elseif selfLen < TOOM3_THRESHOLD or factorLen < TOOM3_THRESHOLD then
		MulKaratsuba(self, factor, rp, tp)
	else
		MulToom3(self, factor, rp, tp)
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
	elseif selfLen < TOOM3_THRESHOLD or factorLen < TOOM3_THRESHOLD then
		rpLen, tpLen = ScratchUtils.SizeMulKaratsuba(self, factor)
		rp, tp = Utils.GetAlloc(rpLen), Utils.GetAlloc(tpLen)
		MulKaratsuba(self, factor, rp, tp)
	else
		rpLen, tpLen = ScratchUtils.SizeMulToom3(self, factor)
		rp, tp = Utils.GetAlloc(rpLen), Utils.GetAlloc(tpLen)
		MulToom3(self, factor, rp, tp)
	end

	if tp then Utils.ReturnAlloc(tp) end
	
	Utils.StripLeadingZeros(rp)
	return rp
end

return table.freeze(Mul)