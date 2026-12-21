--!native
--!strict
--!optimize 2

local Utils = require("../Utils/Utils")
local ViewUtils = require("../Utils/ViewUtils")
local Constants = require("../../Constants")
local Types = require("../../Types")

type IntView = Types.IntView

const tcreate: <V>(number, V?) -> {V} = table.create
const tclone: ({number}) -> {number} = table.clone
const tconcat: ({string}) -> string = table.concat

const ceil: (number) -> number = math.ceil
const floor: (number) -> number = math.floor
const log10: (number) -> number = math.log10
const sformat: (string, number) -> string = string.format

--> -1 because 2^BASE < RADIX_CHUNK_SIZE
const RADIX_CHUNK_SIZE: number = Constants.RADIX_CHUNK_SIZE

const BASE: number = Constants.BASE

return function(self: IntView): string
	local newView: IntView = ViewUtils.Clone(self) -- dont mutate
	local limbs: {number} = newView.limbs
	
	if ViewUtils.Len(newView) == 0 then
		return "0"
	end
	--print(newView)
	local len: number = ViewUtils.Len(newView)
	local chunkAmount: number = ceil(len * log10(BASE) / floor(log10(RADIX_CHUNK_SIZE)))
	local chunks: {string} = tcreate(chunkAmount, "")

	local chunkIdx: number = chunkAmount
	while newView.viewEnd >= newView.viewStart do
		local carry: number = 0
		for i: number = newView.viewEnd, 1, -1 do
			local val: number = limbs[i] + carry * BASE

			carry = val % RADIX_CHUNK_SIZE
			limbs[i] = val // RADIX_CHUNK_SIZE
		end

		--> we write in reverse order
		chunks[chunkIdx] = sformat("%08d", carry)
		chunkIdx -= 1
		
		Utils.StripLeadingZeros(newView)
	end
	
	local str: string = tconcat(chunks):gsub("^0+", "") -- removes leading zeros, fast
	return str
end
