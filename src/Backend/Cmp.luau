--!native
--!strict
--!optimize 2

local Cmp = {}

local ViewUtils = require("./Utils/ViewUtils")
local Constants = require("../Constants")
local Types = require("../Types")

type IntView = Types.IntView

function Cmp.LowerThan(x: IntView , y: IntView): boolean
	local xLen: number, yLen: number = ViewUtils.Len(x), ViewUtils.Len(y)
	
	if xLen < yLen then
		return true
	elseif xLen > yLen then
		return false
	end
	
	local xLimbs: {number}, yLimbs: {number} = x.limbs, y.limbs
	local xEnd: number, yEnd: number = x.viewEnd, y.viewEnd

	for i: number = 0, xLen-1 do
		local xLimb: number, yLimb: number = xLimbs[xEnd - i], yLimbs[yEnd - i]
		if xLimb == yLimb then continue end

		return xLimb < yLimb
	end
	
	return false 
end

function Cmp.LowerOrEqual(x: IntView, y: IntView): boolean
	local xLen: number, yLen: number = ViewUtils.Len(x), ViewUtils.Len(y)
	
	if xLen < yLen then
		return true
	elseif xLen > yLen then
		return false
	end
	
	local xLimbs: {number}, yLimbs: {number} = x.limbs, y.limbs
	local xEnd: number, yEnd: number = x.viewEnd, y.viewEnd

	for i: number = 0, xLen-1 do
		local xLimb: number, yLimb: number = xLimbs[xEnd - i], yLimbs[yEnd - i]
		if xLimb == yLimb then continue end
		
		return xLimb < yLimb
	end

	return true 
end

function Cmp.Equals(x: IntView, y: IntView): boolean
	local xLen: number = ViewUtils.Len(x)
	if xLen ~= ViewUtils.Len(y) then
		return false
	end
	
	local xLimbs: {number}, yLimbs: {number} = x.limbs, y.limbs
	local xEnd: number, yEnd: number = x.viewEnd, y.viewEnd

	for i: number = 0, xLen-1 do
		if xLimbs[xEnd - i] ~= yLimbs[yEnd - i] then return false end
	end

	return true 
end

function Cmp.Compare(x: IntView, y: IntView): number
	local xLen: number, yLen: number = ViewUtils.Len(x), ViewUtils.Len(y)
	if xLen < yLen then
		return -1
	elseif xLen > yLen then
		return 1
	end
	
	local xLimbs: {number}, yLimbs: {number} = x.limbs, y.limbs
	local xEnd: number, yEnd: number = x.viewEnd, y.viewEnd
	
	for i: number = 0, xLen-1 do
		local xLimb: number, yLimb: number = xLimbs[xEnd - i], yLimbs[yEnd - i]
		if xLimb == yLimb then continue end
		return xLimb > yLimb and 1 or -1
	end
	
	return 0
end

return table.freeze(Cmp)