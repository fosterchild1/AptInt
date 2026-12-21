--!optimize 2
--!native
--!strict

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
		total space: 4*m2   
		
		tp [ m2 + 1 ] [ m2 + 1 ] [ m2 m2 + 2 ] [ rec ]
		   ^A1+A0     ^B1 + B0   ^ P1		   ^ P1 karatsuba values
		total space: 4*m2 + 4 + rec(a1 + a0, b1 + b0)
	]]
	
	local m2: number = (max(ViewUtils.Len(x), ViewUtils.Len(y)) + 1)//2
	
	local rp: number = 4*m2
	local tp: number = 4*m2 + 4
	
	local a0Len: number, b0Len: number = SizeLower(x, m2), SizeLower(y, m2)
	local a1Len: number, b1Len: number = SizeUpper(x, m2), SizeUpper(y, m2)
	
	--> check if rec needs to be allocated too
	if a0Len >= KARATSUBA_THRESHOLD or b0Len >= KARATSUBA_THRESHOLD
	or a1Len >= KARATSUBA_THRESHOLD or b1Len >= KARATSUBA_THRESHOLD then
		
		--> a1+a0, b1+b0 lengths
		SetDummy(dummyView1, 1, max(a0Len, a1Len) + 1)
		SetDummy(dummyView2, 1, max(b0Len, b1Len) + 1)
		
		local _: number, recTp: number = ScratchUtils.SizeMulKaratsuba(dummyView1, dummyView2)
		return rp, (tp + recTp)
	end
	
	return rp, tp 
end

return ScratchUtils