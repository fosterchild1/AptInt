--!optimize 2
--!native
--!strict

local ScratchUtils = {}

local Utils = require("./Utils")
local Types = require("../../Types")

type IntView = Types.IntView

function ScratchUtils.SizeKaratsuba(x: IntView, y: IntView): number
	--[[
		Scratch space is like so:
		[ m2 ] [ m2 ] [     m2   ] [ m2 m2 ]
		^low1  ^low2  ^high1 high2 ^z0
		
		[ m2 m2 ] [ m2 m2 + 2 ] [ m2 m2 m2 m2 + 3 ]
		^z2       ^z1           ^result
		
	
		total space: 13*(n + m)/2 + 5
	]]
	
	local a: number = (Utils.Len(x) + Utils.Len(y) + 1)//2
	return 13*a + 5
end

return ScratchUtils