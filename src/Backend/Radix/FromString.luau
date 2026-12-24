--!native
--!strict
--!optimize 2

local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Add = require("../Add")
local Mul = require("../Mul")
local Types = require("../../Types")

type IntView = Types.IntView

const ToView = ViewUtils.ToView

const tcreate: <V>(number, V?) -> {V} = table.create

const ceil: (number) -> number = math.ceil
const max: (number, number) -> number = math.max

--> -1 because 2^BASE < RADIX_CHUNK_SIZE
const RADIX_CHUNK_SIZE: number = Constants.RADIX_CHUNK_SIZE
const RADIX_CHUNK_POW: number = Constants.RADIX_CHUNK_POW - 1

local squareCache: {IntView} = {}

local function SquareBase(b: IntView, depth: number): IntView
	if squareCache[depth] then return squareCache[depth] end

	local sq: IntView = Mul.MulLimbs(b, b)
	squareCache[depth] = sq

	return sq
end

return function(str: string): (IntView, number)
	--> Algorithm 1.25: FastIntegerInput
	--> https://maths-people.anu.edu.au/~brent/pd/mca-cup-0.5.9.pdf
	if str == "0" then return ToView{}, 0 end
	
	--> KEEP IN MIND: l = bigint array, b = also bigint

	local isNegative: boolean = str:sub(1, 1) == "-"
	if isNegative then
		str = str:sub(2)
	end
	
	if #str <= 7 then
		return ToView{tonumber(str) :: number}, isNegative and -1 or 1
	end

	--> l = [val(s_0), val(s_1) ... val(s_m-1)]
	local strLen: number = #str
	local l: {IntView} = tcreate(strLen // RADIX_CHUNK_POW)
	local idx: number = 1

	for i: number = strLen, 1, -RADIX_CHUNK_POW do
		local chunk: string = str:sub(max(1, i - RADIX_CHUNK_POW + 1), i)

		l[idx] = ToView{tonumber(chunk) :: number}
		idx += 1
	end
	
	local b: IntView = ToView{RADIX_CHUNK_SIZE / 10}
	local k: number = #l -- (b, k) <- (B, m)
	local depth: number = 1

	while k > 1 do
		local lIdx: number = 1
		local new: {IntView} = tcreate(ceil(k/2))

		for i: number = 1, k - 1, 2 do
			local bli1: IntView = Mul.MulLimbs(l[i + 1], b)
			Add.AddLimbs(l[i], bli1, l[i]) -- [l_x + bl_x+1, ... ,l_k-2 + bl_k-1]
			new[lIdx] = l[i]
			lIdx += 1
		end

		--> if l odd l[k-1] = unchanged
		if k % 2 == 1 then
			new[lIdx] = l[k]
		end

		l = new
		b = SquareBase(b, depth); depth += 1
		k = ceil(k/2)
	end

	return l[1], isNegative and -1 or 1
end