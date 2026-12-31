--!optimize 2
--!native
--!strict

-- TODO: document this

local ScratchUtils = {}

local ViewUtils = require("./ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const Len = ViewUtils.Len

const floor: (number) -> number = math.floor
const log: (number, number) -> number = math.log
const max: (...number) -> number = math.max

const BASE: number = Constants.BASE

const KARATSUBA_THRESHOLD: number = Constants.KARATSUBA_THRESHOLD
const TOOM3_THRESHOLD: number = Constants.TOOM3_THRESHOLD

local dummyView1: IntView = {limbs = {}, viewStart = 1, viewEnd = 1}
local dummyView2: IntView = {limbs = {}, viewStart = 1, viewEnd = 1}

local function SetDummy(dummy: IntView, vStart: number, vEnd: number): ()
	dummy.viewStart = vStart
	dummy.viewEnd = vEnd
end

local function SizeLower(x: IntView, n: number): number
	return math.min(Len(x), n)
end

local function SizeUpper(x: IntView, n: number): number
	local len: number = Len(x)
	if len < n then return 0 end
	return len - n
end

local function SizeSlice(x: IntView, startIdx: number, endIdx: number): number
	local len: number = Len(x)
	startIdx = max(startIdx, 0)
	
	if endIdx >= len then endIdx = len - 1 end
	if startIdx > endIdx then return 0 end
	return endIdx - startIdx + 1
end

function ScratchUtils.SizeMulKaratsuba(a: IntView, b: IntView): (number, number)
	--[[
		rp [ m2 m2 ] [ m2 m2 ]
		       [         ]
		   ^P0 ^P1   ^P2
		total space: 2n
		
		tp [ m2 + 1 ] [ m2 + 1 ] [ m2 m2 + 2 ] [ rec ]
		   ^A1+A0     ^B1 + B0   ^ P1		   ^ P1 karatsuba values
		total space: 2n + 4 + rec(a1 + a0, b1 + b0)
	]]
	
	local lenX: number, lenY: number = Len(a), Len(b)
	local m2: number = (max(lenX, lenY) + 1)//2
	
	local rp: number = lenX + lenY
	local tp: number = 4*m2 + 4
	
	local a0Len: number, b0Len: number = SizeLower(a, m2), SizeLower(b, m2)
	local a1Len: number, b1Len: number = SizeUpper(a, m2), SizeUpper(b, m2)
	
	--> add recursive block [ rec ]
	local sumA = max(a0Len, a1Len) + 1
	local sumB = max(b0Len, b1Len) + 1
	
	tp += ScratchUtils.tpSizeMul(sumA, sumB)
	return rp, tp 
end


function ScratchUtils.SizeMulToom3(m: IntView, n: IntView): (number, number)
	--[[
		rp [ k k ] [ k k ] [ k k ]
		   ^v0     ^v1     ^vinf
		      [       ][      ]
		      ^tm1     ^v2
		total space: 6k
		
		tp [ k + 4 ] [ k + 4 ] [ k + 1 ] [ k + 1 ] [ 2k + 9 ]
		   ^bp0      ^bq0      ^pm1     ^qm1      ^vm1/tm1
		   [ 2k + 5 ] [ 2k + 9 ] [ 2k + 1 ] [      rec     ]
		   ^v1        ^v2        ^vinf2     ^mul temp values
		   
		total space: 12k + 34 + max(rec)
	]]
	
	--> base space needed
	local lenM: number, lenN: number = Len(m), Len(n)
	local large: number = max(lenM, lenN)
	local k: number = (large + 2)//3
	
	local rp: number = lenM + lenN
	local tp: number = 12*k+34
	
	--> now we account for rec in this really ugly way
	--> worst case: max(0, 1, 2) + 4
	local m0: number, m1: number = SizeLower(m, k), SizeSlice(m, k, 2*k - 1)
	local m2: number = SizeUpper(m, 2*k)

	local n0: number, n1: number = SizeLower(n, k), SizeSlice(n, k, 2*k - 1)
	local n2: number = SizeUpper(n, 2*k)
	
	local maxLen: number = max(m0, m1, m2, n0, n1, n2) + 4
	
	local rec: number = ScratchUtils.tpSizeMul(maxLen, maxLen)

	return rp, tp + rec
end

function ScratchUtils.tpSizeMul(lenX: number, lenY: number): number
	local x: IntView, y: IntView = dummyView1, dummyView2
	SetDummy(x, 1, lenX); SetDummy(y, 1, lenY)
	
	if lenX < KARATSUBA_THRESHOLD or lenY < KARATSUBA_THRESHOLD then
		return 0 -- basecase multiplication doesn't need scratch
	elseif lenX < TOOM3_THRESHOLD or lenY < TOOM3_THRESHOLD then
		local _: number, tp: number = ScratchUtils.SizeMulKaratsuba(x, y)
		return tp
	end

	local _: number, tp: number = ScratchUtils.SizeMulToom3(x, y)
	return tp
end

function ScratchUtils.SizeDivKnuths(U: IntView, V: IntView): (number, number)
	--[[
		rp [ m + 1 ]
		total space: U - V + 1
		
		tp [ U + 1 ] [ V + 1 ]
		   ^ Un      ^ Vn
		
		total space: U + V + 2
	]]
	
	local lenU: number, lenV: number = Len(U), Len(V)
	local m: number = lenU - lenV + 1
	
	local rp: number = m + 1
	local tp: number = lenU + lenV + 2
	
	return rp, tp
end

function ScratchUtils.SizeBinarySearchSqrt(n: IntView): (number, number)
	--[[
		rp [ half + 1 ]
		total space: n/2 + 1
		
		tp [ half + 1 ] [ half + 1 ] [ half half + 2 ]
		   ^low         ^high        ^mid
		
		total space: 2n+1
	]]
	
	local len: number = Len(n)
	
	return (len+1)//2 + 1, 2*len+4
end

function ScratchUtils.SizeNewtonHeronSqrt(n: IntView): (number, number)
	--[[
		rp [ half + 1 ]
		total space: n/2 + 1
	
		tp [ half + 1 ] [ half + 1 ] [ half + 1 ] [ 2*half + 1 ]
	   	   ^prev1       ^x1           ^q          ^ knuths division tp
	   	                                           
		total space: 5(n/2) + 4
	]]
	
	local len: number = Len(n)
	local half:number = (len+1)//2
	
	return half + 1,5 *half+4
end

function ScratchUtils.SizePowInt(n: IntView, exp: number): (number, number)
	--[[
		rp [ rp ]
		total space: rp
		
		tp [ rp ] [ rp ] [      rec    ]
		   ^x     ^temp  ^mul rec values
		total space: 2*rp + rec
	]]
	
	local len: number = ViewUtils.Len(n)
	
	local rp: number = len * exp + 1
	local tp: number = 2*rp
	
	local xSize: number = len * 2^floor(log(exp, 2))
	
	local xTP: number = ScratchUtils.tpSizeMul(xSize, xSize)
	local xrpTP: number = ScratchUtils.tpSizeMul(xSize, rp)
	
	return rp, tp + max(xTP, xrpTP)
end

function ScratchUtils.SizePow(n: IntView, exp: IntView): (number, number)
	local x: number = 0
	local expLimbs: {number} = exp.limbs
	
	for i: number = exp.viewEnd, exp.viewStart, -1 do
		x = x * BASE + expLimbs[i]
	end
	
	return ScratchUtils.SizePowInt(n, x)
end

return ScratchUtils