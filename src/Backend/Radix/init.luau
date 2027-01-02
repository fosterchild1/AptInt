--!native
--!strict
--!optimize 2

local Radix = {}

local ViewUtils = require("./Utils/ViewUtils")
local Constants = require("../Constants")
local Div = require("./Div")
local Pow = require("./Pow")
local Types = require("../Types")

type IntView = Types.IntView

const ToView = ViewUtils.ToView

const floor: (number) -> number = math.floor
const log10: (number) -> number = math.log10

const srep: (string, number) -> string = string.rep

--> -1 because 2^BASE < RADIX_CHUNK_SIZE
const RADIX_CHUNK_SIZE: number = Constants.RADIX_CHUNK_SIZE
const RADIX_LEN_CONST: number = Constants.RADIX_LEN_CONST
const RADIX_CHUNK_POW: number = Constants.RADIX_CHUNK_POW - 1

const FAST_TOSTRING_THRESHOLD: number = Constants.FAST_TOSTRING_THRESHOLD
const BASE: number = Constants.BASE

const TEN: IntView = ToView({10})

local powCache: {IntView} = {
	ToView{10}, ToView{10^2}, ToView{10^3}, ToView{10^4}, ToView{10^5}, ToView{10^6}, ToView{10^7}
}

Radix.FromString = require("@self/FromString")
Radix.NaiveToString = require("@self/NaiveToString")

local function PowBase(k: number): IntView
	if not powCache[k] then
		powCache[k] = Pow.Pow(TEN, ToView({k}))
	end
	
	return powCache[k]
end

function Radix.ToString(self: IntView): string
	--> Algorithm 1.26: FastIntegerOutput
	--> https://maths-people.anu.edu.au/~brent/pd/mca-cup-0.5.9.pdf
	local len: number = ViewUtils.Len(self)
	if len <= FAST_TOSTRING_THRESHOLD then
		return Radix.NaiveToString(self)
	end
	
	--> get digits in base 10, same as .__tostring
	local limbs: {number} = self.limbs
	
	local topVal: number = limbs[self.viewEnd] * BASE + limbs[self.viewEnd - 1]
	local k: number = floor(log10(topVal) + (len - 2) * RADIX_LEN_CONST) + 1
	k//=2
	
	local Bk: IntView = PowBase(k)
	local Q: IntView, R: IntView = Div.DivLimbs(self, Bk)

	local r: string = Radix.ToString(R)

	return Radix.ToString(Q)..srep("0", k-#r)..r
end

return table.freeze(Radix)