--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")
local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const floor: (number) -> number = math.floor

-- =================
--> NORMAL CONSTANTS
-- =================

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

return function(U: IntView, V: IntView): (IntView, IntView)
	--> Getalloc returns views with starts at 1 and ends at #limbs
	--> this means no offset calculations need to be done
	--> MulInt also uses getalloc inside
	
	--> d0. defs
	local n: number = Utils.Len(V)
	local m: number = Utils.Len(U) - n

	local Vlimbs: {number} = V.limbs

	--> d1. normalize (get Vn and Un)
	local vOffset: number = V.viewStart - 1
	local D: number = BASE // (Vlimbs[V.viewEnd] + 1)

	local Un: IntView = Mul.MulInt(U, D)
	local Vn: IntView = Mul.MulInt(V, D)

	local Unlimbs: {number}, Vnlimbs: {number} = Un.limbs, Vn.limbs

	local Vnn: number = Vnlimbs[Vn.viewEnd]
	local penultimateVn: number = Vnlimbs[Vn.viewEnd - 1]

	local quotient: IntView = Utils.GetAlloc(m + 1)
	local quotLimbs: {number} = quotient.limbs

	--> pad Un up to its max potential length (index baseOffset + m + n + 1)
	--> avoids (un[nPlusJ] or 0). no table.move cause it's slower
	for i: number = Un.viewEnd + 1, m + n + 1 do
		Unlimbs[i] = 0
	end

	--> d2. init j
	local qhat: number, rhat: number = 0, 0
	for j: number = m, 0, -1 do
		--> d3. calculate qhat and rhat
		local nPlusJ: number = n + j + 1
		local top: number = Unlimbs[nPlusJ] * BASE + Unlimbs[nPlusJ - 1]
		qhat = top // Vnn
		rhat = top % Vnn
		
		--> first correction
		if qhat * penultimateVn > rhat * BASE + Unlimbs[nPlusJ - 2] then
			qhat -= 1
			rhat += Vnn

			--> second correction
			if rhat < BASE and qhat * penultimateVn > rhat * BASE + Unlimbs[nPlusJ - 2] then
				qhat -= 1
			end
		end

		if qhat == 0 then
			quotLimbs[j + 1] = 0
			continue
		end

		--> d4. multiply & subtract
		local k: number = 0
		for i: number = 1, n do
			local qv: number
			local exact: number = Unlimbs[i + j] - qhat * Vnlimbs[i] + k
			k = exact // BASE

			Unlimbs[i + j] = exact - k * BASE
		end
		
		local lastSub: number = Unlimbs[nPlusJ] + k
		Unlimbs[nPlusJ] = lastSub

		--> d6. add back
		if lastSub >= 0 then
			quotLimbs[j + 1] = qhat
			continue
		end

		quotLimbs[j + 1] = qhat - 1

		local carry: number = 0
		for i: number = 1, n do
			local sum: number = Unlimbs[i + j] + Vnlimbs[i] + carry

			if sum >= BASE then
				carry = 1
				Unlimbs[i + j] = sum - BASE
				continue
			end

			carry = 0
			Unlimbs[i + j] = sum
		end

		Unlimbs[nPlusJ] = (Unlimbs[nPlusJ] + carry) % BASE
	end

	--> d8. unnormalize remainder
	Un.viewEnd = n

	local carry: number = 0
	for i: number = n, 1, -1 do
		local x: number = carry * BASE + Unlimbs[i]

		carry = x % D
		Unlimbs[i] = x // D
	end

	Utils.StripLeadingZeros(Un)

	return quotient, Un
end