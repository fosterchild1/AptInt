--!native
--!strict
--!optimize 2

local Div = {}

local Utils = require("./Utils/Utils")
local ScratchUtils = require("./Utils/ScratchUtils")
local ViewUtils = require("./Utils/ViewUtils")
local Constants = require("../Constants")
local Mul = require("./Mul")
local Add = require("./Add")
local Sub = require("./Sub")
local Cmp = require("./Cmp")
local Types = require("../Types")

type IntView = Types.IntView
-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const ReturnAlloc = Utils.ReturnAlloc
const ViewUpper = ViewUtils.ViewUpper
const ViewLower = ViewUtils.ViewLower
const ViewSlice = ViewUtils.ViewSlice
const LeftShift = Utils.LeftShift

const AddLimbs = Add.AddLimbs
const SubLimbs = Sub.SubLimbs

const max: (number, number) -> number = math.max
const ceil: (number) -> number = math.ceil
const floor: (number) -> number = math.floor
const log: (number, number) -> number = math.log

const tclone: ({number}) -> {number} = table.clone
const tcreate: (number, number?) -> {number} = table.create
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move
local tclear: ({number}) -> () = table.clear

-- =================
--> NORMAL CONSTANTS
-- =================

const BURNIKEL_THRESHOLD: number = Constants.BURNIKEL_THRESHOLD
const MIN_BURNIKEL_OFFSET: number = Constants.MIN_BURNIKEL_OFFSET

const KARATSUBA_THRESHOLD: number = Constants.KARATSUBA_THRESHOLD
const TOOM3_THRESHOLD: number = Constants.TOOM3_THRESHOLD

const BASE: number = Constants.BASE
const BASE_MASK: number = Constants.BASE_MASK

Div.DivKnuths = require("@self/DivKnuths")

--> BURNIKEL ZIEGLER
local function DivBZ3n2n(a1: {number}, a2: {number}, a3: {number}, b1: {number}, b2: {number}): 
	({number}, {number})

	--> Algorithm 2 from https://pure.mpg.de/rest/items/item_1819444_4/component/file_2599480/content
	local n: number = #b2

	local q: {number}, R: {number}, D: {number}, a1a2: {number}
	if Cmp.LowerThan(a1, b1) then -- step 3a: a1 < b1
		a1a2 = AddLimbs(LeftShift(a1, n), a2, true)
		q, R = DivBZ2n1n(a1a2, b1, true)
		
		-- step 4: d = q * b2
		if #q == 0 then
			D = {}
		else
			ReturnAlloc(a1a2)
			D = Mul.MulLimbs(q, b2)
		end
	else -- step 3b: a1 >= b1
		q = tcreate(n, BASE_MASK) -- q = beta^n-1

		R = LeftShift(SubLimbs(a1, b1, true), n) -- [a1, 0] - [b1, 0]
		R = AddLimbs(AddLimbs(R, b1, true), a2, true) -- [0, a2] + [0, b1]

		-- step 4: D = (b2 << n) - b2
		D = SubLimbs(LeftShift(b2, n), b2, true)
	end

	AddLimbs(LeftShift(R, n, true), a3, true) -- paper says a4 but its actually a3
	
	--> only do B = if R<D. comparison runs twice but comparison never was slow
	if Cmp.LowerThan(R, D) then
		if a1a2 then ReturnAlloc(a1a2) end
		local B: {number} = AddLimbs(LeftShift(b1, n), b2, true) -- [b1, b2]
		
		while Cmp.LowerThan(R, D) do
			Sub.SubInt(q, 1, true)
			AddLimbs(R, B, true)
		end
	end
	
	SubLimbs(R, D, true)
	return q, R
end

function DivBZ2n1n(A: {number}, B: {number}, noRet: boolean?): ({number}, {number})
	--> this function has to be global because of its use in DivBZ3n2n.
	--> Algorithm 1 from https://pure.mpg.de/rest/items/item_1819444_4/component/file_2599480/content

	local bLen: number = #B
	
	if #A < bLen then
		return {}, tclone(A)
	end
	
	--> basecase
	if bLen % 2 == 1 or bLen < BURNIKEL_THRESHOLD then
		local q: {number}, r: {number} = Div.DivKnuths(A, B)
		Utils.StripLeadingZeros(q)
		return q, r
	end

	local k: number = bLen//2

	--> get a1,a2,a3,a4 and b1,b2, where a=[a1,a2,a3,a4] and b=[b1,b2]
	local b1: {number}, b2: {number} = ViewUpper(B, k), ViewLower(B, k)
	
	local a1: {number}, a2: {number} = ViewSlice(A, 3*k+1, 4*k), ViewSlice(A, 2*k+1, 3*k)
	local a3: {number} = ViewSlice(A, k+1, 2*k)

	--> get q1,R
	local q1: {number}, r: {number} = DivBZ3n2n(a1, a2, a3, b1, b2)
	
	ReturnAlloc(a1); ReturnAlloc(a2); ReturnAlloc(a3)
	local r1: {number}, r2: {number} = ViewUpper(r, k), ViewLower(r, k)
	local a4: {number} = ViewLower(A, k)
	local q2: {number}, S: {number} = DivBZ3n2n(r1, r2, a4, b1, b2)

	--> Q=[q1,q2]
	local Q: {number} = AddLimbs(LeftShift(q1, k, true), q2, true) -- Q = [q1,q2]
	ReturnAlloc(r1); ReturnAlloc(r2)
	ReturnAlloc(q2); ReturnAlloc(a4)
	
	return Q, S
end

local function DivBurnikelZiegler(A: {number}, B: {number}): ({number}, {number})
	--> https://pure.mpg.de/rest/items/item_1819444_4/component/file_2599480/content
	--> https://github.com/leif-ibsen/BigInt/blob/master/Sources/BigInt/BurnikelZiegler.swift
	--> github.com/tbuktu/bigint/blob/master/src/main/java/java/math/MutableBigInteger.java#L1249

	--> this was a really horrible algorithm to implement. never again.

	--> 0. s = B length
	local s: number = #B

	--> 1. get m, j and n
	local m: number = 2^floor(log(s/BURNIKEL_THRESHOLD, 2) + 1)

	local j: number = ceil(s/m)
	local n: number = j * m

	--> 3. set sigma to normalize B and A, so that B[#B] >= BASE/2
	--> sigma is single-limb, so multiplication here is linear.
	local sigma: number = BASE // (B[s] + 1)
	local shift: number = n-s

	local bShifted: {number}, aShifted: {number} = Mul.MulByInt(B, sigma), Mul.MulByInt(A, sigma)
	if shift > 0 then
		bShifted = LeftShift(bShifted, shift, true)
		aShifted = LeftShift(aShifted, shift, true)
	end

	local r: number = #aShifted
	s = #bShifted

	--> 5. calculate t: how many n-sized chunks are in A, t >= 2
	local t: number = max(ceil(r/n), 2)

	--> 6. calculate z
	local zHi: {number} = ViewSlice(aShifted, (t - 1) * n + 1, t * n)
	local zLo: {number} = ViewSlice(aShifted, (t - 2) * n + 1, (t - 1) * n)
	local z: {number} = AddLimbs(LeftShift(zHi, n, true), zLo, true)

	--> 7. for i = t - 2, 1 do
	local quotient: {number} = {}
	for i: number = t-2, 1, -1 do
		--> get ai1
		local startIdx: number = (i- 1) * n + 1
		local endIdx: number = i * n
		local ai1: {number} = ViewSlice(aShifted, startIdx, endIdx)
		
		--> 8a. qi, ri
		local qi: {number}, ri: {number} = DivBZ2n1n(z, bShifted)
		quotient = AddLimbs(quotient, LeftShift(qi, i*n, true), true)

		z = AddLimbs(LeftShift(ri, n, true), ai1, true)
		ReturnAlloc(qi) -- will be used inside divbz2n1n by getslice
		ReturnAlloc(ai1) -- will be used by next iteration ai1
	end
	
	local qi: {number}, ri: {number} = DivBZ2n1n(z, bShifted)
	quotient = AddLimbs(quotient, qi, true)
	z = ri
	
	--> undo shifts from step 3
	Utils.DivByInt(z, sigma, true)
	
	if shift > 0 then
		local len: number = #z
		
		if len > shift then
			tmove(z, shift + 1, len, 1, z)
			for i: number = len - shift + 1, len do
				z[i] = nil
			end
		elseif len > 0 then
			tclear(z)
		end
	end
	
	return quotient, z
end

--> these are needed in multiplication too
Div.DivByInt = Utils.DivByInt
Div.DivByReciprocal = Utils.DivByReciprocal

function Div.DivInto(self: IntView, divisor: IntView, rp: IntView, tp: IntView): (IntView, IntView)
	local selfLen: number, divLen: number = ViewUtils.Len(self), ViewUtils.Len(divisor)
	local diff: number = selfLen - divLen

	local quotient: IntView, remainder: IntView
	--if selfLen > BURNIKEL_THRESHOLD and divLen > BURNIKEL_THRESHOLD and diff > MIN_BURNIKEL_OFFSET then
	--	quotient, remainder = DivBurnikelZiegler(self, divisor)
	--else
		quotient, remainder = Div.DivKnuths(self, divisor, rp, tp)
	--end

	Utils.StripLeadingZeros(quotient)
	return quotient, remainder
end

function Div.DivLimbs(self: IntView, divisor: IntView): (IntView, IntView)
	local selfLen: number, divLen: number = ViewUtils.Len(self), ViewUtils.Len(divisor)
	local diff: number = selfLen - divLen

	local rp: IntView, remainder: IntView, tp: IntView
	local rpSize: number, tpSize: number
	
	--if selfLen > BURNIKEL_THRESHOLD and divLen > BURNIKEL_THRESHOLD and diff > MIN_BURNIKEL_OFFSET then
	--	quotient, remainder = DivBurnikelZiegler(self, divisor)
	--else
		rpSize, tpSize = ScratchUtils.SizeDivKnuths(self, divisor)
		rp, tp = Utils.GetAlloc(rpSize), Utils.GetAlloc(tpSize)
	
		rp, remainder = Div.DivKnuths(self, divisor, rp, tp)
	--end
	
	Utils.ReturnAlloc(tp)
	Utils.StripLeadingZeros(rp)
	return rp, remainder
end

return table.freeze(Div)