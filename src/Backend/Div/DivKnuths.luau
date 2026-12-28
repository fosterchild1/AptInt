--!native
--!strict
--!optimize 2

local Utils = require("../Utils/Utils")
local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

const floor: (number) -> number = math.floor

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

-- TODO: this is the worst code in this entire library

return function(U: IntView, V: IntView, 
				rp: IntView, tp: IntView): (IntView, IntView)
	
	--> d0. defs
	local n: number = ViewUtils.Len(V)
	local m: number = ViewUtils.Len(U) - n

	local Vlimbs: {number} = V.limbs

	--> d1. normalize (get Vn and Un)
	local vOffset: number = V.viewStart - 1
	local D: number = BASE // (Vlimbs[V.viewEnd] + 1)
	
	local Un: IntView = ViewUtils.ViewLower(tp, m + n + 1)
	local Vn: IntView = ViewUtils.ViewUpper(tp, m + n + 1)
	Mul.MulInt(U, D, Un)
	Mul.MulInt(V, D, Vn)

	local Unlimbs: {number}, Vnlimbs: {number} = Un.limbs, Vn.limbs

	local Vnn: number = Vnlimbs[Vn.viewEnd]
	local penVn: number = Vnlimbs[Vn.viewEnd - 1]
	
	local quotLimbs: {number} = rp.limbs
	local quotStart: number, Ustart: number, Vstart: number = 
		rp.viewStart,
		Un.viewStart,
		Vn.viewStart
	
	rp.viewEnd = quotStart + m

	--> pad Un up to its max potential length (index baseOffset + m + n + 1)
	--> avoids (un[nPlusJ] or 0). no table.move cause it's slower
	--[[for i: number = Un.viewEnd + 1, m + n + 1 do
		Unlimbs[i] = 0
	end]]

	--> d2. init j
	for j: number = m, 0, -1 do
		--> d3. calculate qhat and rhat
		local idx: number = Ustart + n + j
		local top: number = Unlimbs[idx] * BASE + Unlimbs[idx - 1]
		
		local qhat: number = top // Vnn
		local rhat: number = top % Vnn
		
		--> first correction
		if qhat * penVn > rhat * BASE + Unlimbs[idx - 2] then
			qhat -= 1
			rhat += Vnn

			--> second correction
			if rhat < BASE and qhat * penVn > rhat * BASE + Unlimbs[idx - 2] then
				qhat -= 1
			end
		end

		if qhat == 0 then
			quotLimbs[quotStart + j] = 0
			continue
		end

		--> d4. multiply & subtract
		local k: number = 0
		for i: number = 0, n - 1 do
			local UIdx: number = Ustart + i + j
			local exact: number = Unlimbs[UIdx] - qhat * Vnlimbs[Vstart + i] + k
			k = floor(exact  * INV_BASE)

			Unlimbs[UIdx] = exact - k * BASE
		end
		
		local lastSub: number = Unlimbs[idx] + k
		Unlimbs[idx] = lastSub

		--> d6. add back
		if lastSub >= 0 then
			quotLimbs[quotStart + j] = qhat
			continue
		end

		quotLimbs[quotStart + j] = qhat - 1

		local carry: number = 0
		for i: number = 0, n - 1 do
			local UIdx: number = Ustart + i + j
			local sum: number = Unlimbs[UIdx] + Vnlimbs[Vstart + i] + carry

			if sum >= BASE then
				carry = 1
				Unlimbs[UIdx] = sum - BASE
				continue
			end

			carry = 0
			Unlimbs[UIdx] = sum
		end

		Unlimbs[idx] = (Unlimbs[idx] + carry) % BASE
	end

	--> d8. unnormalize remainder
	Un.viewEnd = Ustart + n - 1

	local carry: number = 0
	for i: number = n-1, 0, -1 do
		local x: number = carry * BASE + Unlimbs[Ustart + i]

		carry = x % D
		Unlimbs[Ustart + i] = x // D
	end

	Utils.StripLeadingZeros(Un)
	return rp, Un
end