--!native
--!strict
--!optimize 2

local Utils = require("../Utils")
local Constants = require("../../Constants")
local Mul = require("../Mul")

-- ================================
--> OPTIMIAZTION FUNCTION CONSTANTS
-- ================================

const floor: (number) -> number = math.floor

-- =================
--> NORMAL CONSTANTS
-- =================

const BASE: number = Constants.BASE
const INV_BASE: number = Constants.INV_BASE

return function(U: {number}, V: {number}): ({number}, {number})
	--> d0. defs
	local n: number = #V
	local m: number = #U - n

	--> d1. normalize (get Vn and Un)
	local D: number = BASE // (V[n] + 1)

	local Un: {number} = Mul.MulByInt(U, D)
	local Vn: {number} = Mul.MulByInt(V, D)

	local Vnn: number = Vn[n]
	local penultimateVn: number = Vn[n-1] or 0

	local quotient: {number} = Utils.GetAlloc(m + 1)

	--> pad Un up to its max potential length
	--> avoids (un[nPlusJ] or 0). no table.move cause its slower
	for i: number = #Un + 1, m + n + 1 do
		Un[i] = 0
	end
	
	--> d2. init j
	local qhat: number, rhat: number = 0, 0
	for j: number = m, 0, -1 do
		--> d3. calculate qhat and rhat
		local nPlusJ: number = n + j + 1
		local top: number = Un[nPlusJ] * BASE + Un[nPlusJ - 1]
		qhat = top // Vnn
		rhat = top % Vnn

		--> first correction
		if qhat * penultimateVn > rhat * BASE + Un[nPlusJ - 2] then
			qhat -= 1
			rhat += Vnn

			--> second correction
			if rhat < BASE and qhat * penultimateVn > rhat * BASE + Un[nPlusJ - 2] then
				qhat -= 1
			end
		end

		if qhat == 0 then 
			quotient[j + 1] = 0
			continue 
		end

		--> d4. multiply & subtract
		local k: number = 0
		for i: number = 1, n do
			local exact: number = Un[i + j] - qhat * Vn[i] + k
			k = floor(exact * INV_BASE)
			
			Un[i + j] = exact - k * BASE
		end

		local lastSub: number = Un[nPlusJ] + k 
		Un[nPlusJ] = lastSub

		--> d6. add back
		if lastSub >= 0 then
			quotient[j + 1] = qhat
			continue
		end

		quotient[j + 1] = qhat - 1

		local carry: number = 0
		for i: number = 1, n do
			local sum: number = Un[i + j] + Vn[i] + carry

			if sum >= BASE then
				carry = 1
				Un[i + j] = sum - BASE
				continue
			end

			carry = 0
			Un[i + j] = sum
		end

		Un[nPlusJ] = (Un[nPlusJ] + carry) % BASE
	end

	--> d8. unnormalize
	local carry: number = 0
	for i: number = #Un, 1, -1 do
		local x: number = carry * BASE + Un[i]

		carry = x % D 
		Un[i] = x // D
	end

	Utils.StripLeadingZeros(Un)

	return quotient, Un
end