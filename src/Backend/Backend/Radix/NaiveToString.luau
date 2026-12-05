--!native
--!strict
--!optimize 2

local Constants = require("../../Constants")
local Utils = require("../Utils")
local Types = require("../../Types")

type IntView = Types.IntView

--> FUNCTION CONSTANTS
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
	local limbs: {number} = Utils.LimbsView(self)
	
	if #limbs == 0 then
		return  "0"
	end
	
	local newView: IntView = {limbs = limbs, viewStart = 1, viewEnd = #limbs} -- ugly
	
	local chunkAmount: number = ceil(#limbs * log10(BASE) / floor(log10(RADIX_CHUNK_SIZE)))
	local chunks: {string} = tcreate(chunkAmount, "")

	local chunkIdx: number = chunkAmount
	while #limbs > 0 do
		local carry: number = 0
		for i: number = #limbs, 1, -1 do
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
