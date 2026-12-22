--!native
--!strict
--!optimize 2

local Utils = {}

local ViewUtils = require("./ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const floor: (number) -> number = math.floor
const ceil: (number) -> number = math.ceil
const max: (number, number) -> number = math.max 
const abs: (number) -> number = math.abs

const tinsert: ({{number}}, {number}) -> () = table.insert
const tcreate: (number, number) -> {number} = table.create
const tclone: ({number}) -> {number} = table.clone
const tmove: ({number}, number, number, number, {number}) -> {number} = table.move
const tclear: ({any}) -> () = table.clear

const BASE: number = Constants.BASE
const ALLOC_MIN_SIZE: number = Constants.ALLOC_MIN_SIZE
const ALLOC_POOL_SIZE: number = Constants.ALLOC_POOL_SIZE
const ALLOC_POOL_MAX_ENTRIES: number = Constants.ALLOC_POOL_MAX_ENTRIES

const ZEROS: {number} = tcreate(300_000, 0)
const EMPTY: {number} = {}

local tblPools: {{{number}}} = {}
for i: number = 1, 300_000//ALLOC_POOL_SIZE do
	local pool: {{number}} = tcreate(ALLOC_POOL_MAX_ENTRIES)

	--> initialize it with a small pool of tables
	if i <= 128 then
		for _: number = 1, ALLOC_POOL_MAX_ENTRIES/2 do
			tinsert(pool, tcreate(i * ALLOC_POOL_SIZE, 0))
		end
	end

	tinsert(tblPools, pool)
end

const clock: () -> number = os.clock

local function GetLimbsAlloc(size: number): {number}
	const s: number = clock()
	size = max(size, 0)

	if size < ALLOC_MIN_SIZE then
		return tcreate(size, 0)
	end

	local idx: number = ceil(size / ALLOC_POOL_SIZE)
	local pool: {{number}} = tblPools[idx]
	local numTbls: number = pool and #pool or 0

	--> if pool is empty, try the next one
	if numTbls == 0 then
		pool = tblPools[idx + 1]
		numTbls = #pool
	end

	if numTbls > 0 then
		local extTbl: {number} = pool[numTbls]
		pool[numTbls] = nil

		if #extTbl == size then return extTbl end -- no change needed
		tclear(extTbl)
		return tmove(ZEROS, 1, size, 1, extTbl)
	end

	return tcreate(size, 0)
end

function Utils.GetAlloc(size: number): IntView
	return {
		limbs = GetLimbsAlloc(size),
		viewStart = 1,
		viewEnd = size
	}
end

function Utils.ReturnAlloc(self: IntView): ()
	local alloc: {number} = self.limbs
	local size: number = #alloc
	if size < ALLOC_MIN_SIZE then return end

	local pool: {{number}} = tblPools[ceil(size / ALLOC_POOL_SIZE)]
	if not pool or #pool >= ALLOC_POOL_MAX_ENTRIES then return end

	tinsert(pool, alloc)
end

function Utils.StripLeadingZeros(self: IntView): ()
	local limbs: {number} = self.limbs
	local start: number = self.viewStart

	local endIdx: number = self.viewEnd
	while endIdx >= start and limbs[endIdx] == 0 do
		endIdx -= 1
	end
	
	self.viewEnd = endIdx
end

function Utils.LeftShift(limbs: {number}, amount: number, inPlace: boolean?): {number}
	local limbLen: number = #limbs
	if limbLen == 0 then return limbs end

	if inPlace then
		tmove(limbs, 1, limbLen, amount + 1, limbs)
		for i: number = 1, amount do
			limbs[i] = 0
		end
		return limbs
	end

	local allocTbl: {number} = Utils.GetAlloc(limbLen + amount)
	tmove(ZEROS, 1, amount, 1, allocTbl)
	return tmove(limbs, 1, limbLen, amount + 1, allocTbl)
end

function Utils.DivByInt(self: IntView, div: number, inPlace: boolean?): (IntView, IntView)
	local selfLen: number = ViewUtils.Len(self)
	local quotient: IntView = (inPlace and self or Utils.GetAlloc(selfLen))
	
	local selfLimbs: {number}, quotLimbs: {number} = self.limbs, quotient.limbs
	local selfStart: number, quotStart: number = self.viewStart, quotient.viewStart
	
	local carry: number = 0
	for i: number = selfLen - 1, 0, -1 do
		local x: number = selfLimbs[selfStart + i] + carry * BASE
		local qDigit: number = x // div

		carry = x - qDigit * div
		quotLimbs[quotStart + i] = qDigit
	end

	Utils.StripLeadingZeros(quotient)
	if carry == 0 then
		return quotient, {limbs = {}, viewStart = 1, viewEnd = 0}
	end

	return quotient, {limbs = {carry}, viewStart = 1, viewEnd = 1}
end

-- Divides using <code> * 1/div</code> other than <code>//div</code>.
-- Due to floating point precision, this should only be used when the divisor is a power of 2
function Utils.DivByReciprocal(self: IntView, div: number, result: IntView): IntView
	local selfLimbs: {number}, quotLimbs: {number} = self.limbs, result.limbs
	local selfStart: number, quotStart: number = self.viewStart - 1, result.viewStart - 1
	
	local len: number = ViewUtils.Len(self)
	
	local invDiv: number = 1/div
	local carry: number = 0
	for i: number = len, 1, -1 do
		local x: number = selfLimbs[selfStart + i] + carry * BASE
		local qDigit: number = floor(x * invDiv)

		carry = x - qDigit * div
		quotLimbs[quotStart + i] = qDigit
	end

	result.viewEnd = quotStart + len
	Utils.StripLeadingZeros(result)
	return result
end

return Utils