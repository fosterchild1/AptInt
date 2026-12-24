--!optimize 2
--!native
--!strict

-- TODO: document this

local ScratchUtils = {}

local ViewUtils = require("./ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const max: (number, number) -> number = math.max

const KARATSUBA_THRESHOLD: number = Constants.KARATSUBA_THRESHOLD

local dummyView1: IntView = {limbs = {}, viewStart = 1, viewEnd = 1}
local dummyView2: IntView = {limbs = {}, viewStart = 1, viewEnd = 1}

local function SetDummy(dummy: IntView, vStart: number, vEnd: number): ()
	dummy.viewStart = vStart
	dummy.viewEnd = vEnd
end

local function SizeLower(x: IntView, n: number): number
	return math.min(ViewUtils.Len(x), n)
end

local function SizeUpper(x: IntView, n: number): number
	local len: number = ViewUtils.Len(x)
	if len < n then return 0 end
	return len - n
end

function ScratchUtils.SizeMul(x: IntView, y: IntView): number
	return ViewUtils.Len(x) + ViewUtils.Len(y)
end

function ScratchUtils.SizeMulKaratsuba(x: IntView, y: IntView): (number, number)
	--[[
		rp [ m2 m2 ] [ m2 m2 ]
		       [         ]
		   ^P0 ^P1   ^P2
		total space: 2n
		
		tp [ m2 + 1 ] [ m2 + 1 ] [ m2 m2 + 2 ] [ rec ]
		   ^A1+A0     ^B1 + B0   ^ P1		   ^ P1 karatsuba values
		total space: 2n + 4 + rec(a1 + a0, b1 + b0)
	]]
	
	local lenX: number, lenY: number = ViewUtils.Len(x), ViewUtils.Len(y)
	local m2: number = (max(lenX, lenY) + 1)//2
	
	local rp: number = lenX + lenY
	local tp: number = 4*m2 + 4
	
	local a0Len: number, b0Len: number = SizeLower(x, m2), SizeLower(y, m2)
	local a1Len: number, b1Len: number = SizeUpper(x, m2), SizeUpper(y, m2)
	
	--> check if rec needs to be allocated too
	local sumA = max(a0Len, a1Len) + 1
	local sumB = max(b0Len, b1Len) + 1

	if sumA >= KARATSUBA_THRESHOLD and sumB >= KARATSUBA_THRESHOLD then
		SetDummy(dummyView1, 1, sumA)
		SetDummy(dummyView2, 1, sumB)
		local _, recTp = ScratchUtils.SizeMulKaratsuba(dummyView1, dummyView2)
		return rp, tp + recTp
	end
	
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
	
	local len: number = ViewUtils.Len(n)
	
	return (len+1)//2 + 1, 2*len+4
end

function ScratchUtils.SizeNewtonHeronSqrt(n: IntView): (number, number)
	--[[
		rp [ half + 1 ]
		total space: n/2 + 1
	
		tp [ half + 1 ] [ half + 1 ] [ half + 1 ]
	   	   ^prev1       ^x1           ^q
		total space: 3(n/2) + 3
	]]
	
	local len: number = ViewUtils.Len(n)
	local half:number = (len+1)//2
	
	return half + 1, 3*half+3
end

return ScratchUtils