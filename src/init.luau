--!optimize 2
--!native

--[[
AlyaNum: Library for performing mathematical operations on numbers exceeding 2^1024.
Implements a number system with support for hyperoperations (tetration, pentation, etc.) and extremely large values.
]]

--- The number of decimal points to use when formatting numbers.
local DECIMAL_POINTS = 2

--- The default abbreviation style for large numbers.
local DEFAULT_ABBREVIATION: "suffix" | "scientific" = "suffix"

--- The biggest float64 number that can be represented. Equal to 1.797693015e308.
local FLOAT64_LIMIT = 1.797693015e308

--- The logarithm of the biggest float64 number that can be represented. Equal to 308.2547155.
local LOG10_FLOAT64_LIMIT = math.log10(FLOAT64_LIMIT)

--- The biggest float64 number that can be safely represented without losing precision. Equal to 9.0071993e15.
local FLOAT64_SAFE_LIMIT = math.pow(2, 53) - 1

--- The logarithm of the biggest float64 number that can be safely represented without losing precision. Equal to 15.95458977.
local LOG10_FLOAT64_SAFE_LIMIT = math.log10(FLOAT64_SAFE_LIMIT)

--- Infinity. Equal to math.huge.
local HUGE = math.huge

-- Precomputed float64 math constants
local LN10 = math.log(10)
local LOG10_2 = math.log10(2)
local LOG2_10 = math.log(10, 2)
local E_NUM = math.exp(1)
local NEG_INV_E = -1 / E_NUM
local ERECIPE_NUM = math.exp(1 / E_NUM)
local LOG10_E_NUM = math.log10(E_NUM)
local LOG10_LOG10_E_NUM = math.log10(LOG10_E_NUM)
local LOG10_LN10_NUM = math.log10(LN10)
local LOG10_LOG2_10_NUM = math.log10(LOG2_10)
local LOG10_SQRT_TWO_PI_NUM = math.log10(math.sqrt(2 * math.pi))
local STIRLING_C1_NUM = 1 / (12 * LN10)
local STIRLING_C3_NUM = 1 / (360 * LN10)
local STIRLING_C5_NUM = 1 / (1260 * LN10)
local MAX_FRACTIONAL_NUM = 0.000000001
local MAX_SUFFIX_EXP = 3000000

--- Suffixes used for number formatting. See AlyaNum.changeSuffixes for customization.
--- @see https://googology.fandom.com/wiki/Names_of_large_numbers
local suffixes = {
	beginning = { "K", "M", "B" },
	first = { "U", "D", "T", "Qd", "Qn", "Sx", "Sp", "Oc", "No" },
	second = { "De", "Vt", "Tg", "Qdg", "Qng", "Sxg", "Spg", "Ocg", "Nog" },
	third = { "Ce", "Dce", "Tce", "Qdce", "Qnce", "Sxce", "Spce", "Occe", "Noce" },
	mult = {
		"Mi",
		"Mc",
		"Na",
		"Pi",
		"Fm",
		"At",
		"Zp",
		"Yc",
		"Xo",
		"Ve",
		"Me",
		"Due",
		"Tre",
		"Te",
		"Pt",
		"He",
		"Hp",
		"Oct",
		"En",
		"Ic",
		"Mei",
		"Dui",
		"Tri",
		"Teti",
		"Pti",
		"Hei",
		"Hpi",
		"Oci",
		"Eni",
		"Tra",
		"TeC",
		"MTc",
		"DTc",
		"TrTc",
		"TeTc",
		"PeTc",
		"HTc",
		"HpT",
		"OcT",
		"EnT",
		"TetC",
		"MTetc",
		"DTetc",
		"TrTetc",
		"TeTetc",
		"PeTetc",
		"HTetc",
		"HpTetc",
		"OcTetc",
		"EnTetc",
		"PcT",
		"MPcT",
		"DPcT",
		"TPCt",
		"TePCt",
		"PePCt",
		"HePCt",
		"HpPct",
		"OcPct",
		"EnPct",
		"HCt",
		"MHcT",
		"DHcT",
		"THCt",
		"TeHCt",
		"PeHCt",
		"HeHCt",
		"HpHct",
		"OcHct",
		"EnHct",
		"HpCt",
		"MHpcT",
		"DHpcT",
		"THpCt",
		"TeHpCt",
		"PeHpCt",
		"HeHpCt",
		"HpHpct",
		"OcHpct",
		"EnHpct",
		"OCt",
		"MOcT",
		"DOcT",
		"TOCt",
		"TeOCt",
		"PeOCt",
		"HeOCt",
		"HpOct",
		"OcOct",
		"EnOct",
		"Ent",
		"MEnT",
		"DEnT",
		"TEnt",
		"TeEnt",
		"PeEnt",
		"HeEnt",
		"HpEnt",
		"OcEnt",
		"EnEnt",
		"Hect",
		"MeHect",
	},
}
local DP_OFFSET = math.pow(10, DECIMAL_POINTS)
local DEFAULT_RELATIVE_TOLERANCE = 1e-9

--- The base version of an AlyaNum object, stripped of its metatables and metamethods.
--- This type commonly appears when sending AlyaNum objects over the client-server boundary or saving it in datastores.
--- @example
--- {sign: -1, multiplicand: 4, exponent: 2, tetrate: 1, pentate: 0, hexate: 0, heptate: 0}
--- This represents -1 * 10 ^^ (10 ^ (10 ^ 4)).
export type BaseAlyaNum = {
	sign: number,
	multiplicand: number,
	exponent: number,
	tetrate: number,
	pentate: number,
	hexate: number,
	heptate: number,
}

--- An object representing a number in this library. This could be a number primitive, BaseAlyaNum or AlyaNum.
export type Number = BaseAlyaNum | number | AlyaNum

--- @class AlyaNum
--- Library for performing mathematical operations on numbers exceeding 2^1024.
local AlyaNum = {}
AlyaNum.__index = AlyaNum

local function makeAlya(sign: number, multiplicand: number, exponent: number): AlyaNum
	return setmetatable({
		sign = sign,
		multiplicand = multiplicand,
		exponent = exponent,
		tetrate = 0,
		pentate = 0,
		hexate = 0,
		heptate = 0,
	}, AlyaNum)
end

local function ensureAlyaNum(value: AlyaNum): AlyaNum
	if getmetatable(value) ~= AlyaNum then
		return setmetatable(value, AlyaNum)
	end
	return value
end

local function fromFiniteNumber(number: number): AlyaNum
	if number == 0 then
		return setmetatable({
			sign = 0,
			multiplicand = 0,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	local sign = if number > 0 then 1 else -1
	local multiplicand = if number > 0 then number else -number
	if multiplicand >= FLOAT64_SAFE_LIMIT then
		return setmetatable({
			sign = sign,
			multiplicand = math.log10(multiplicand),
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	return setmetatable({
		sign = sign,
		multiplicand = multiplicand,
		exponent = 0,
		tetrate = 0,
		pentate = 0,
		hexate = 0,
		heptate = 0,
	}, AlyaNum)
end

local function newNumber(number: number): AlyaNum
	if number > -HUGE and number < HUGE then
		if number == 0 then
			return setmetatable({
				sign = 0,
				multiplicand = 0,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		local sign = if number > 0 then 1 else -1
		local multiplicand = if number > 0 then number else -number
		if multiplicand >= FLOAT64_SAFE_LIMIT then
			return setmetatable({
				sign = sign,
				multiplicand = math.log10(multiplicand),
				exponent = 1,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		return setmetatable({
			sign = sign,
			multiplicand = multiplicand,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	if number ~= number then
		error("cannot parse NaN")
	end
	error("cannot parse math.huge")
end

local function clone(self: AlyaNum): AlyaNum
	return setmetatable({
		sign = self.sign,
		multiplicand = self.multiplicand,
		exponent = self.exponent,
		tetrate = self.tetrate,
		pentate = self.pentate,
		hexate = self.hexate,
		heptate = self.heptate,
	}, AlyaNum)
end

local function unary(self: AlyaNum): AlyaNum
	return setmetatable({
		sign = if self.sign == 0 then 0 else -self.sign,
		multiplicand = self.multiplicand,
		exponent = self.exponent,
		tetrate = self.tetrate,
		pentate = self.pentate,
		hexate = self.hexate,
		heptate = self.heptate,
	}, AlyaNum)
end

local function abs(self: AlyaNum): AlyaNum
	return setmetatable({
		sign = if self.sign == 0 then 0 else 1,
		multiplicand = self.multiplicand,
		exponent = self.exponent,
		tetrate = self.tetrate,
		pentate = self.pentate,
		hexate = self.hexate,
		heptate = self.heptate,
	}, AlyaNum)
end

local function mutableUnary(self: AlyaNum): AlyaNum
	if self.sign ~= 0 then
		self.sign = -self.sign
	end
	return self
end

local function fix(number: BaseAlyaNum): AlyaNum
	if number.sign == 0 then -- its just 0
		number.multiplicand = 0
		number.exponent = 0
		number.tetrate = 0
		number.pentate = 0
		number.hexate = 0
		number.heptate = 0
		return setmetatable(number, AlyaNum)
	end

	local mult = number.multiplicand
	local exp = number.exponent
	local tet = number.tetrate
	local pent = number.pentate
	local hex = number.hexate
	local hept = number.heptate

	if mult < 0 and exp == 0 and tet == 0 and pent == 0 and hex == 0 and hept == 0 then
		mult = -mult
		number.sign = -number.sign
	end

	if mult >= FLOAT64_SAFE_LIMIT then
		mult = math.log10(mult)
		exp += 1
	end

	if mult < LOG10_FLOAT64_SAFE_LIMIT and exp > 0 then
		mult = math.pow(10, mult)
		exp -= 1
		if mult < LOG10_FLOAT64_SAFE_LIMIT and exp > 0 then -- do it twice for cherry on top(??)
			mult = math.pow(10, mult)
			exp -= 1
		end
	end

	if exp == 0 then
		local total = tet + pent + hex + hept
		if mult == 0 and total == 0 then -- its just 0
			number.sign = 0
			number.multiplicand = 0
			number.exponent = 0
			return setmetatable(number, AlyaNum)
		elseif mult == 1 and total == 1 then -- case for 1 * 10^^..^^1
			mult = 10
			tet = 0
			pent = 0
			hex = 0
			hept = 0
		end
	end

	-- if above safe limit, increment next hyperoperation by 1
	if hex >= FLOAT64_SAFE_LIMIT then
		mult = math.log10(hex)
		hept += 1
		exp = 1
		tet = 0
		pent = 0
		hex = 0
	elseif pent >= FLOAT64_SAFE_LIMIT then
		mult = math.log10(pent)
		hex += 1
		exp = 1
		tet = 0
		pent = 0
	elseif tet >= FLOAT64_SAFE_LIMIT then
		mult = math.log10(tet)
		pent += 1
		exp = 1
		tet = 0
	elseif exp >= FLOAT64_SAFE_LIMIT then
		mult = math.log10(exp)
		tet += 1
		exp = 1
	end

	-- floor all hyperoperations
	--number.exponent = math.floor(number.exponent)
	--number.tetrate = math.floor(number.tetrate)
	--number.pentate = math.floor(number.pentate)
	--number.hexate = math.floor(number.hexate)
	--number.heptate = math.floor(number.heptate)

	number.multiplicand = mult
	number.exponent = exp
	number.tetrate = tet
	number.pentate = pent
	number.hexate = hex
	number.heptate = hept
	return setmetatable(number, AlyaNum)
end

--- Create a new AlyaNum object from a primitive number or BaseAlyaNum.
--- @param number number | BaseAlyaNum
--- @returns AlyaNum
function AlyaNum.new(number: number | BaseAlyaNum): AlyaNum
	if type(number) == "number" then
		return newNumber(number)
	end
	if getmetatable(number) ~= AlyaNum then
		return setmetatable(number :: BaseAlyaNum, AlyaNum)
	end
	return number :: AlyaNum
end

-- cached numbers
local ZERO = AlyaNum.new(0)
local ONE = AlyaNum.new(1)
local TWO = AlyaNum.new(2)
local THREE = AlyaNum.new(3)
local NEG_ONE = AlyaNum.new(-1)
local NEG_TWO = AlyaNum.new(-2)
local TEN = AlyaNum.new(10)
local ERECIPE = AlyaNum.new(ERECIPE_NUM)

local E308 = AlyaNum.new(1e308)
local LAMBERTW_TOL = 1e-10
local HALF = AlyaNum.new(0.5)
local LOG10_E = AlyaNum.new(LOG10_E_NUM)
local LOG10_SQRT_TWO_PI = AlyaNum.new(LOG10_SQRT_TWO_PI_NUM)
local MAX_SAFE = AlyaNum.new(FLOAT64_SAFE_LIMIT)
local MAX_ADD = AlyaNum.new({
	sign = 1,
	multiplicand = FLOAT64_SAFE_LIMIT,
	exponent = 1,
	tetrate = 0,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})
local MAX_MUL = AlyaNum.new({
	sign = 1,
	multiplicand = FLOAT64_SAFE_LIMIT,
	exponent = 2,
	tetrate = 0,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})
local MAX_POW = AlyaNum.new({
	sign = 1,
	multiplicand = 1,
	exponent = FLOAT64_SAFE_LIMIT,
	tetrate = 0,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})
local MAX_TETRATE = AlyaNum.new({
	sign = 1,
	multiplicand = 10000000000,
	exponent = 8,
	tetrate = FLOAT64_SAFE_LIMIT,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})
local MAX_PENTATE = AlyaNum.new({
	sign = 1,
	multiplicand = 10000000000,
	exponent = 8,
	tetrate = 8,
	pentate = FLOAT64_SAFE_LIMIT,
	hexate = 0,
	heptate = 0,
})
local MAX_HEXATE = AlyaNum.new({
	sign = 1,
	multiplicand = 10000000000,
	exponent = 8,
	tetrate = 8,
	pentate = 8,
	hexate = FLOAT64_SAFE_LIMIT,
	heptate = 0,
})
local MAX_SCIENTIFIC =
	AlyaNum.new({ sign = 1, multiplicand = 300008, exponent = 4, tetrate = 0, pentate = 0, hexate = 0, heptate = 0 })
local MAX_E_CHAIN = AlyaNum.new({
	sign = 1,
	multiplicand = 10000000000,
	exponent = 8,
	tetrate = 1,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})
local MAX_ENT =
	AlyaNum.new({ sign = 1, multiplicand = 306, exponent = 1, tetrate = 2, pentate = 0, hexate = 0, heptate = 0 })

local function fromExp1(sign: number, m: number): AlyaNum
	if m >= LOG10_FLOAT64_SAFE_LIMIT then
		if m >= FLOAT64_SAFE_LIMIT then
			return setmetatable({
				sign = sign,
				multiplicand = math.log10(m),
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		return setmetatable({
			sign = sign,
			multiplicand = m,
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	if m < -324 then
		return ZERO
	end
	local val = math.pow(10, m)
	if val == 0 then
		return ZERO
	end
	if val >= FLOAT64_SAFE_LIMIT then
		return setmetatable({
			sign = sign,
			multiplicand = m,
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	return setmetatable({
		sign = sign,
		multiplicand = val,
		exponent = 0,
		tetrate = 0,
		pentate = 0,
		hexate = 0,
		heptate = 0,
	}, AlyaNum)
end

--- Reverts the AlyaNum back to a primitive number.
--- For numbers beyond 2^1024, this will return math.huge.
--- @param self AlyaNum
--- @returns number
local function toNumber(self: AlyaNum): number
	local sign = self.sign
	if sign == 0 then
		return 0
	elseif
		self.heptate > 0
		or self.hexate > 0
		or self.pentate > 0
		or self.tetrate > 0
		or self.exponent >= 2
		or (self.exponent == 1 and self.multiplicand > LOG10_FLOAT64_LIMIT)
	then
		return HUGE * sign
	end
	if self.exponent == 1 then
		return math.pow(10, self.multiplicand) * sign
	end
	return self.multiplicand * sign
end

local function mutablePow10(number: AlyaNum): AlyaNum
	if number.sign == 1 then
		number.exponent += 1
		return fix(number)
	else
		return fromFiniteNumber(math.pow(10, toNumber(number)))
	end
end

local function pow10(number: AlyaNum): AlyaNum
	if number.sign == 1 then
		return fix({
			sign = number.sign,
			multiplicand = number.multiplicand,
			exponent = number.exponent + 1,
			tetrate = number.tetrate,
			pentate = number.pentate,
			hexate = number.hexate,
			heptate = number.heptate,
		})
	else
		return fromFiniteNumber(math.pow(10, toNumber(number)))
	end
end

-- Comparison helpers

local function absCompare(self: AlyaNum, number: AlyaNum): number
	if self.heptate ~= number.heptate then
		return if self.heptate > number.heptate then 1 else -1
	elseif self.hexate ~= number.hexate then
		return if self.hexate > number.hexate then 1 else -1
	elseif self.pentate ~= number.pentate then
		return if self.pentate > number.pentate then 1 else -1
	elseif self.tetrate ~= number.tetrate then
		return if self.tetrate > number.tetrate then 1 else -1
	elseif self.exponent ~= number.exponent then
		return if self.exponent > number.exponent then 1 else -1
	elseif self.multiplicand ~= number.multiplicand then
		return if self.multiplicand > number.multiplicand then 1 else -1
	else
		return 0
	end
end

--- Compares two numbers.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns 1 | -1 | 0
local function compare(self: AlyaNum, number: AlyaNum): number
	local selfSign = self.sign
	local numSign = number.sign
	if selfSign ~= numSign then
		return if selfSign > numSign then 1 else -1
	end
	if selfSign == 0 then
		return 0
	end

	local cmp: number
	if self.heptate ~= number.heptate then
		cmp = if self.heptate > number.heptate then 1 else -1
	elseif self.hexate ~= number.hexate then
		cmp = if self.hexate > number.hexate then 1 else -1
	elseif self.pentate ~= number.pentate then
		cmp = if self.pentate > number.pentate then 1 else -1
	elseif self.tetrate ~= number.tetrate then
		cmp = if self.tetrate > number.tetrate then 1 else -1
	else
		local se = self.exponent
		local ne = number.exponent
		if se ~= ne then
			cmp = if se > ne then 1 else -1
		else
			local sm = self.multiplicand
			local nm = number.multiplicand
			if sm ~= nm then
				cmp = if sm > nm then 1 else -1
			else
				return 0
			end
		end
	end
	return if selfSign == -1 then -cmp else cmp
end

local function compareWithNumber(self: AlyaNum, value: number): number
	if not (value > -HUGE and value < HUGE) then
		newNumber(value)
	end
	local valSign = if value > 0 then 1 elseif value < 0 then -1 else 0
	local selfSign = self.sign
	if selfSign ~= valSign then
		return if selfSign > valSign then 1 else -1
	end
	if selfSign == 0 then
		return 0
	end
	if self.heptate > 0 or self.hexate > 0 or self.pentate > 0 or self.tetrate > 0 or self.exponent > 1 then
		return selfSign
	end

	local absVal = if value > 0 then value else -value
	local valExp = 0
	local valMult = absVal
	if absVal >= FLOAT64_SAFE_LIMIT then
		valExp = 1
		valMult = math.log10(absVal)
	end

	local selfExp = self.exponent
	local cmp: number
	if selfExp ~= valExp then
		cmp = if selfExp > valExp then 1 else -1
	elseif self.multiplicand ~= valMult then
		cmp = if self.multiplicand > valMult then 1 else -1
	else
		return 0
	end
	return if selfSign == -1 then -cmp else cmp
end

local function equals(self: AlyaNum, number: AlyaNum): boolean
	return self.sign == number.sign
		and self.multiplicand == number.multiplicand
		and self.exponent == number.exponent
		and self.tetrate == number.tetrate
		and self.pentate == number.pentate
		and self.hexate == number.hexate
		and self.heptate == number.heptate
end

local function equalsWithNumber(self: AlyaNum, value: number): boolean
	if not (value > -HUGE and value < HUGE) then
		newNumber(value)
	end
	if value == 0 then
		return self.sign == 0
	end
	local valSign = if value > 0 then 1 else -1
	if self.sign ~= valSign or self.tetrate ~= 0 or self.pentate ~= 0 or self.hexate ~= 0 or self.heptate ~= 0 then
		return false
	end
	local absVal = if value > 0 then value else -value
	if absVal >= FLOAT64_SAFE_LIMIT then
		return self.exponent == 1 and self.multiplicand == math.log10(absVal)
	end
	return self.exponent == 0 and self.multiplicand == absVal
end

local function moreThan(self: AlyaNum, number: AlyaNum): boolean
	return compare(self, number) == 1
end

local function lessThan(self: AlyaNum, number: AlyaNum): boolean
	return compare(self, number) == -1
end

local function moreEquals(self: AlyaNum, number: AlyaNum): boolean
	return compare(self, number) >= 0
end

local function lessEquals(self: AlyaNum, number: AlyaNum): boolean
	return compare(self, number) <= 0
end

local function absLessThan(self: AlyaNum, number: AlyaNum): boolean
	return absCompare(self, number) == -1
end

local function equalsOne(self: AlyaNum): boolean
	return self.sign == 1
		and self.multiplicand == 1
		and self.exponent == 0
		and self.tetrate == 0
		and self.pentate == 0
		and self.hexate == 0
		and self.heptate == 0
end

local function max(self: AlyaNum, number: AlyaNum): AlyaNum
	if compare(self, number) == 1 then
		return ensureAlyaNum(self)
	else
		return ensureAlyaNum(number)
	end
end

local function min(self: AlyaNum, number: AlyaNum): AlyaNum
	if compare(self, number) == 1 then
		return ensureAlyaNum(number)
	else
		return ensureAlyaNum(self)
	end
end

local function minmax(self: AlyaNum, number: AlyaNum): (AlyaNum, AlyaNum)
	if compare(self, number) == -1 then
		return ensureAlyaNum(self), ensureAlyaNum(number)
	else
		return ensureAlyaNum(number), ensureAlyaNum(self)
	end
end

local function absMax(self: AlyaNum, number: AlyaNum): AlyaNum
	if absCompare(self, number) == 1 then
		return self
	else
		return number
	end
end

local function absMinmax(self: AlyaNum, number: AlyaNum): (AlyaNum, AlyaNum)
	if absCompare(self, number) == -1 then
		return self, number
	else
		return number, self
	end
end

-- Rounding, reciprocal, and base-10 logarithm helpers

--- Rounds down the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
--- @returns AlyaNum
local function floor(self: AlyaNum): AlyaNum
	if
		self.exponent > 0
		or self.tetrate > 0
		or self.pentate > 0
		or self.hexate > 0
		or self.heptate > 0
		or self.multiplicand > FLOAT64_SAFE_LIMIT
	then
		return ensureAlyaNum(self)
	end
	return fromFiniteNumber(math.floor(self.sign * self.multiplicand))
end

--- Rounds the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
--- @returns AlyaNum
local function round(self: AlyaNum): AlyaNum
	if
		self.exponent > 0
		or self.tetrate > 0
		or self.pentate > 0
		or self.hexate > 0
		or self.heptate > 0
		or self.multiplicand > FLOAT64_SAFE_LIMIT
	then
		return ensureAlyaNum(self)
	end
	return fromFiniteNumber(math.floor(self.sign * self.multiplicand + 0.5))
end

--- Rounds up the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
--- @returns AlyaNum
local function ceil(self: AlyaNum): AlyaNum
	if
		self.exponent > 0
		or self.tetrate > 0
		or self.pentate > 0
		or self.hexate > 0
		or self.heptate > 0
		or self.multiplicand > FLOAT64_SAFE_LIMIT
	then
		return ensureAlyaNum(self)
	end
	return fromFiniteNumber(math.ceil(self.sign * self.multiplicand))
end

--- Truncates the AlyaNum toward zero, dropping any fractional part.
--- This operation is unsafe for numbers beyond 2^1024.
--- @returns AlyaNum
local function trunc(self: AlyaNum): AlyaNum
	if
		self.exponent > 0
		or self.tetrate > 0
		or self.pentate > 0
		or self.hexate > 0
		or self.heptate > 0
		or self.multiplicand > FLOAT64_SAFE_LIMIT
	then
		return ensureAlyaNum(self)
	end
	local truncated = math.floor(self.multiplicand)
	if truncated == 0 then
		return ZERO
	end
	return makeAlya(self.sign, truncated, 0)
end

--- Returns if the AlyaNum is an integer.
--- This operation is unsafe for numbers beyond 2^1024.
--- @returns boolean
local function isInteger(self: AlyaNum): boolean
	if
		self.exponent > 0
		or self.tetrate > 0
		or self.pentate > 0
		or self.hexate > 0
		or self.heptate > 0
		or self.multiplicand > FLOAT64_SAFE_LIMIT
	then
		return true
	end
	return math.fmod(self.multiplicand, 1) == 0
end

--- Returns 1/AlyaNum.
--- @returns AlyaNum
local function reciprocal(self: AlyaNum): AlyaNum
	if self.sign == 0 then
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			local q = 1 / self.multiplicand
			if q < FLOAT64_SAFE_LIMIT then
				return makeAlya(self.sign, q, 0)
			end
			if q < FLOAT64_LIMIT then
				return makeAlya(self.sign, math.log10(q), 1)
			end
			return fromExp1(self.sign, -math.log10(self.multiplicand))
		elseif exp == 1 then
			if self.multiplicand > LOG10_FLOAT64_LIMIT then
				return ZERO
			end
			return fromExp1(self.sign, -self.multiplicand)
		end
		return ZERO
	end
	return ZERO
end

local function log10Abs(self: AlyaNum): AlyaNum
	if self.exponent == 0 then
		if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
			if self.multiplicand == 1 then
				return ZERO
			end
			local v = math.log10(self.multiplicand)
			if v > 0 then
				return makeAlya(1, v, 0)
			end
			return makeAlya(-1, -v, 0)
		end
		return setmetatable({
			sign = 1,
			multiplicand = math.log10(self.multiplicand),
			exponent = 0,
			tetrate = self.tetrate,
			pentate = self.pentate,
			hexate = self.hexate,
			heptate = self.heptate,
		}, AlyaNum)
	end
	return setmetatable({
		sign = 1,
		multiplicand = self.multiplicand,
		exponent = self.exponent - 1,
		tetrate = self.tetrate,
		pentate = self.pentate,
		hexate = self.hexate,
		heptate = self.heptate,
	}, AlyaNum)
end

local function log10(self: AlyaNum): AlyaNum
	if self.sign <= 0 then
		return ZERO
	end
	local exp = self.exponent
	if exp == 0 then
		if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
			local m = self.multiplicand
			if m == 1 then
				return ZERO
			end
			local v = math.log10(m)
			if v > 0 then
				return setmetatable({
					sign = 1,
					multiplicand = v,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = -1,
				multiplicand = -v,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		return setmetatable({
			sign = 1,
			multiplicand = math.log10(self.multiplicand),
			exponent = 0,
			tetrate = self.tetrate,
			pentate = self.pentate,
			hexate = self.hexate,
			heptate = self.heptate,
		}, AlyaNum)
	end
	return setmetatable({
		sign = 1,
		multiplicand = self.multiplicand,
		exponent = exp - 1, -- literally the only thing this module is good at
		tetrate = self.tetrate,
		pentate = self.pentate,
		hexate = self.hexate,
		heptate = self.heptate,
	}, AlyaNum)
end

-- Arithmetic operations

local function addSigned(self: AlyaNum, number: AlyaNum, numSign: number): AlyaNum
	local selfSign = self.sign
	if selfSign == 0 then
		if numSign == 0 then
			return ZERO
		end
		if numSign == number.sign then
			return ensureAlyaNum(number)
		end
		return unary(number)
	elseif numSign == 0 then
		return ensureAlyaNum(self)
	end

	if
		self.tetrate
			+ self.pentate
			+ self.hexate
			+ self.heptate
			+ number.tetrate
			+ number.pentate
			+ number.hexate
			+ number.heptate
		== 0
	then
		local selfExp = self.exponent
		local numExp = number.exponent
		if selfExp == 0 and numExp == 0 then
			-- both exponents are 0
			-- no need for fancy calculations just add them lol
			local sum = selfSign * self.multiplicand + numSign * number.multiplicand
			if sum == 0 then
				return ZERO
			end
			local s = if sum > 0 then 1 else -1
			local m = if sum > 0 then sum else -sum
			if m >= FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = s,
					multiplicand = math.log10(m),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = s,
				multiplicand = m,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 and numExp == 1 then
			-- both exponents are 1
			local a = self.multiplicand
			local b = number.multiplicand
			if a == b then
				if selfSign == numSign then
					local m = a + LOG10_2
					if m >= FLOAT64_SAFE_LIMIT then
						return setmetatable({
							sign = selfSign,
							multiplicand = math.log10(m),
							exponent = 2,
							tetrate = 0,
							pentate = 0,
							hexate = 0,
							heptate = 0,
						}, AlyaNum)
					end
					return setmetatable({
						sign = selfSign,
						multiplicand = m,
						exponent = 1,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
				return ZERO -- x + -x = 0
			end
			local maxM: number
			local minM: number
			local maxSign: number
			if a > b then
				maxM = a
				minM = b
				maxSign = selfSign
			else
				maxM = b
				minM = a
				maxSign = numSign
			end
			local diff = maxM - minM
			if diff >= 17 then
				return setmetatable({
					sign = maxSign,
					multiplicand = maxM,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			-- Handles negatives and addition logic
			if selfSign == numSign then
				-- 10^(x+log(10^(y-x)+1)) = 10^x+10^y
				local m = maxM + math.log10(1 + math.pow(10, -diff))
				if m >= FLOAT64_SAFE_LIMIT then
					return setmetatable({
						sign = maxSign,
						multiplicand = math.log10(m),
						exponent = 2,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
				return setmetatable({
					sign = maxSign,
					multiplicand = m,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			-- maxM will always be higher than minM, so the resulting number is signed in maxSign
			-- 10^(x+log(10^(y-x)-1)) = 10^x-10^y
			local delta = diff * LN10
			local factor = if delta < 1e-6
				then delta * (1 + delta * 0.5 + delta * delta / 6)
				else math.pow(10, diff) - 1
			if factor <= 0 then
				return ZERO
			end
			return fromExp1(maxSign, minM + math.log10(factor))
		elseif selfExp == 1 and numExp == 0 then
			local a = self.multiplicand
			if a >= 33 then
				return setmetatable({
					sign = selfSign,
					multiplicand = a,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			local sum = selfSign * math.pow(10, a) + numSign * number.multiplicand
			if sum == 0 then
				return ZERO
			end
			local s = if sum > 0 then 1 else -1
			local m = if sum > 0 then sum else -sum
			if m >= FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = s,
					multiplicand = math.log10(m),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = s,
				multiplicand = m,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 0 and numExp == 1 then
			local b = number.multiplicand
			if b >= 33 then
				return setmetatable({
					sign = numSign,
					multiplicand = b,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			local sum = selfSign * self.multiplicand + numSign * math.pow(10, b)
			if sum == 0 then
				return ZERO
			end
			local s = if sum > 0 then 1 else -1
			local m = if sum > 0 then sum else -sum
			if m >= FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = s,
					multiplicand = math.log10(m),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = s,
				multiplicand = m,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end

		-- number too big to matter
		if selfExp == numExp and self.multiplicand == number.multiplicand then
			if selfSign ~= numSign then
				return ZERO
			end
			return ensureAlyaNum(self)
		end
		if selfExp > numExp or (selfExp == numExp and self.multiplicand > number.multiplicand) then
			return ensureAlyaNum(self)
		end
		return if numSign == number.sign then ensureAlyaNum(number) else unary(number)
	end

	-- number too big to matter
	local cmp = absCompare(self, number)
	if cmp == 0 and selfSign ~= numSign then
		return ZERO
	end
	if cmp >= 0 then
		return ensureAlyaNum(self)
	end
	return if numSign == number.sign then ensureAlyaNum(number) else unary(number)
end

--- Add two AlyaNum objects. Macro for AlyaNum + AlyaNum.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function add(self: AlyaNum, number: AlyaNum): AlyaNum
	return addSigned(self, number, number.sign)
end

local function subtract(self: AlyaNum, number: AlyaNum): AlyaNum
	return addSigned(self, number, -number.sign)
end

local function addNumber(self: AlyaNum, value: number): AlyaNum
	if not (value > -HUGE and value < HUGE) then
		newNumber(value)
	end
	if value == 0 then
		return ensureAlyaNum(self)
	end
	local selfSign = self.sign
	if selfSign == 0 then
		return fromFiniteNumber(value)
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local selfExp = self.exponent
		if selfExp == 0 then
			local absVal = if value > 0 then value else -value
			if absVal < FLOAT64_SAFE_LIMIT then
				return fromFiniteNumber(selfSign * self.multiplicand + value)
			end
		elseif selfExp == 1 then
			local absVal = if value > 0 then value else -value
			if absVal < FLOAT64_SAFE_LIMIT then
				local a = self.multiplicand
				if a >= 33 then
					return makeAlya(selfSign, a, 1)
				end
				return fromFiniteNumber(selfSign * math.pow(10, a) + value)
			end
		end
	end
	return addSigned(self, fromFiniteNumber(value), if value > 0 then 1 else -1)
end

--- Multiply two AlyaNum objects. Macro for AlyaNum * AlyaNum.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function mul(self: AlyaNum, number: AlyaNum): AlyaNum
	local selfSign = self.sign
	local numSign = number.sign
	if selfSign == 0 or numSign == 0 then
		return ZERO
	end

	local resSign = selfSign * numSign
	if
		self.tetrate
			+ self.pentate
			+ self.hexate
			+ self.heptate
			+ number.tetrate
			+ number.pentate
			+ number.hexate
			+ number.heptate
		== 0
	then
		local selfExp = self.exponent
		local numExp = number.exponent
		if selfExp == 0 and numExp == 0 then
			local p = self.multiplicand * number.multiplicand
			if p == 0 then
				return ZERO
			end
			if p < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = p,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = resSign,
				multiplicand = math.log10(p),
				exponent = 1,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 and numExp == 1 then
			local m = self.multiplicand + number.multiplicand
			if m < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = m,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = resSign,
				multiplicand = math.log10(m),
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 and numExp == 0 then
			local rightM = number.multiplicand
			if rightM == 1 then
				return setmetatable({
					sign = resSign,
					multiplicand = self.multiplicand,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			local m = self.multiplicand + math.log10(rightM)
			if m >= LOG10_FLOAT64_SAFE_LIMIT and m < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = m,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return fromExp1(resSign, m)
		elseif selfExp == 0 and numExp == 1 then
			local leftM = self.multiplicand
			if leftM == 1 then
				return setmetatable({
					sign = resSign,
					multiplicand = number.multiplicand,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			local m = number.multiplicand + math.log10(leftM)
			if m >= LOG10_FLOAT64_SAFE_LIMIT and m < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = m,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return fromExp1(resSign, m)
		end

		if
			selfExp > 2
			or numExp > 2
			or (selfExp == 2 and self.multiplicand > FLOAT64_SAFE_LIMIT)
			or (numExp == 2 and number.multiplicand > FLOAT64_SAFE_LIMIT)
		then
			local maxNum = absMax(self, number)
			return if resSign == maxNum.sign then ensureAlyaNum(maxNum) else unary(maxNum) -- just dont bother
		end

		local result = mutablePow10(add(log10Abs(self), log10Abs(number))) -- 10^(log(x)+log(y)) = x*y
		result.sign *= resSign
		return result
	end

	local maxNum = absMax(self, number)
	return if resSign == maxNum.sign then ensureAlyaNum(maxNum) else unary(maxNum) -- just dont bother
end

local function mulNumber(self: AlyaNum, value: number): AlyaNum
	if not (value > -HUGE and value < HUGE) then
		newNumber(value)
	end
	if self.sign == 0 or value == 0 then
		return ZERO
	end
	if value == 1 then
		return ensureAlyaNum(self)
	end
	if value == -1 then
		return unary(self)
	end
	local valSign = if value > 0 then 1 else -1
	local absVal = if value > 0 then value else -value
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local resSign = self.sign * valSign
		local selfExp = self.exponent
		if selfExp == 0 then
			if absVal < FLOAT64_SAFE_LIMIT then
				local p = self.multiplicand * absVal
				if p == 0 then
					return ZERO
				end
				if p < FLOAT64_SAFE_LIMIT then
					return makeAlya(resSign, p, 0)
				end
				return makeAlya(resSign, math.log10(p), 1)
			end
			return fromExp1(resSign, math.log10(self.multiplicand) + math.log10(absVal))
		elseif selfExp == 1 then
			return fromExp1(resSign, self.multiplicand + math.log10(absVal))
		end
	end
	return mul(self, fromFiniteNumber(value))
end

--- Divide two AlyaNum objects. Macro for AlyaNum / AlyaNum.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function div(self: AlyaNum, number: AlyaNum): AlyaNum
	local selfSign = self.sign
	local numSign = number.sign
	if selfSign == 0 or numSign == 0 then
		return ZERO
	end

	local resSign = selfSign * numSign
	if
		self.tetrate
			+ self.pentate
			+ self.hexate
			+ self.heptate
			+ number.tetrate
			+ number.pentate
			+ number.hexate
			+ number.heptate
		== 0
	then
		local selfExp = self.exponent
		local numExp = number.exponent
		if selfExp == 0 and numExp == 0 then
			local q = self.multiplicand / number.multiplicand
			if q == 0 then
				return ZERO
			end
			if q < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = q,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			if q < FLOAT64_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = math.log10(q),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return fromExp1(resSign, math.log10(self.multiplicand) - math.log10(number.multiplicand))
		elseif selfExp == 1 and numExp == 1 then
			local m = self.multiplicand - number.multiplicand
			if m == 0 then
				return setmetatable({
					sign = resSign,
					multiplicand = 1,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			if m >= LOG10_FLOAT64_SAFE_LIMIT and m < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = m,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return fromExp1(resSign, m)
		elseif selfExp == 1 and numExp == 0 then
			local rightM = number.multiplicand
			if rightM == 1 then
				return setmetatable({
					sign = resSign,
					multiplicand = self.multiplicand,
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			if self.multiplicand < 32 then
				local q = math.pow(10, self.multiplicand) / rightM
				if q < FLOAT64_SAFE_LIMIT then
					return setmetatable({
						sign = resSign,
						multiplicand = q,
						exponent = 0,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
				if q < FLOAT64_LIMIT then
					return setmetatable({
						sign = resSign,
						multiplicand = math.log10(q),
						exponent = 1,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
			end
			return fromExp1(resSign, self.multiplicand - math.log10(rightM))
		elseif selfExp == 0 and numExp == 1 then
			return fromExp1(resSign, math.log10(self.multiplicand) - number.multiplicand)
		end

		if selfExp == numExp and self.multiplicand == number.multiplicand then
			return makeAlya(resSign, 1, 0)
		end
		if
			selfExp > 2
			or numExp > 2
			or (selfExp == 2 and self.multiplicand > FLOAT64_SAFE_LIMIT)
			or (numExp == 2 and number.multiplicand > FLOAT64_SAFE_LIMIT)
		then
			if absCompare(number, self) == 1 then
				return ZERO
			end
			return if resSign == selfSign then ensureAlyaNum(self) else unary(self) -- just dont bother
		end

		local result = mutablePow10(add(log10Abs(self), mutableUnary(log10Abs(number)))) -- 10^(log(x)-log(y)) = x/y
		result.sign *= resSign
		return result
	end

	local cmp = absCompare(self, number)
	if cmp == 0 then
		return makeAlya(resSign, 1, 0)
	elseif cmp == -1 then
		return ZERO
	end
	return if resSign == selfSign then ensureAlyaNum(self) else unary(self) -- just dont bother
end

local function divNumber(self: AlyaNum, value: number): AlyaNum
	if not (value > -HUGE and value < HUGE) then
		newNumber(value)
	end
	if self.sign == 0 or value == 0 then
		return ZERO
	end
	if value == 1 then
		return ensureAlyaNum(self)
	end
	if value == -1 then
		return unary(self)
	end
	local valSign = if value > 0 then 1 else -1
	local absVal = if value > 0 then value else -value
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local resSign = self.sign * valSign
		local selfExp = self.exponent
		if selfExp == 0 then
			local q = self.multiplicand / absVal
			if q == 0 then
				return ZERO
			end
			if q < FLOAT64_SAFE_LIMIT then
				return makeAlya(resSign, q, 0)
			end
			if q < FLOAT64_LIMIT then
				return makeAlya(resSign, math.log10(q), 1)
			end
			return fromExp1(resSign, math.log10(self.multiplicand) - math.log10(absVal))
		elseif selfExp == 1 then
			if self.multiplicand < 32 and absVal < FLOAT64_SAFE_LIMIT then
				local q = math.pow(10, self.multiplicand) / absVal
				if q < FLOAT64_SAFE_LIMIT then
					return makeAlya(resSign, q, 0)
				end
				if q < FLOAT64_LIMIT then
					return makeAlya(resSign, math.log10(q), 1)
				end
			end
			return fromExp1(resSign, self.multiplicand - math.log10(absVal))
		end
	end
	return div(self, fromFiniteNumber(value))
end

local function ln(self: AlyaNum): AlyaNum
	if self.sign <= 0 then
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			if self.multiplicand == 1 then
				return ZERO
			end
			return fromFiniteNumber(math.log(self.multiplicand))
		elseif exp == 1 then
			local v = self.multiplicand * LN10
			if v < FLOAT64_LIMIT then
				return fromFiniteNumber(v)
			end
			return fromExp1(1, math.log10(self.multiplicand) + LOG10_LN10_NUM)
		end
	end
	return mulNumber(log10(self), LN10)
end

local function log2(self: AlyaNum): AlyaNum
	if self.sign <= 0 then
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			if self.multiplicand == 1 then
				return ZERO
			end
			return fromFiniteNumber(math.log(self.multiplicand, 2))
		elseif exp == 1 then
			local v = self.multiplicand * LOG2_10
			if v < FLOAT64_LIMIT then
				return fromFiniteNumber(v)
			end
			return fromExp1(1, math.log10(self.multiplicand) + LOG10_LOG2_10_NUM)
		end
	end
	return mulNumber(log10(self), LOG2_10)
end

local function sqrt(self: AlyaNum): AlyaNum
	if self.sign <= 0 then
		return ZERO
	end
	if equalsOne(self) then
		return ONE
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			return makeAlya(1, math.sqrt(self.multiplicand), 0)
		elseif exp == 1 then
			return fromExp1(1, self.multiplicand * 0.5)
		elseif exp >= FLOAT64_SAFE_LIMIT then
			return ensureAlyaNum(self)
		end
		return mutablePow10(divNumber(log10Abs(self), 2))
	end
	return ensureAlyaNum(self)
end

local function cbrtFloat(x: number): number
	local r = math.pow(x, 1 / 3)
	-- One Newton step removes the 1-ULP error from pow(x, 1/3) on exact cubes
	if r > 0 then
		r = (2 * r + x / (r * r)) / 3
	end
	return r
end

local function cbrt(self: AlyaNum): AlyaNum
	local sign = self.sign
	if sign == 0 then
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			local m = self.multiplicand
			if m == 1 then
				return makeAlya(sign, 1, 0)
			end
			return makeAlya(sign, cbrtFloat(m), 0)
		elseif exp == 1 then
			return fromExp1(sign, self.multiplicand / 3)
		elseif exp >= FLOAT64_SAFE_LIMIT then
			return ensureAlyaNum(self)
		end
		local result = mutablePow10(divNumber(log10Abs(self), 3))
		result.sign = sign
		return result
	end
	return ensureAlyaNum(self)
end

local function exp(self: AlyaNum): AlyaNum
	local sign = self.sign
	if sign == 0 then
		return ONE
	end
	if sign == -1 then
		if
			self.exponent == 0
			and self.tetrate == 0
			and self.pentate == 0
			and self.hexate == 0
			and self.heptate == 0
			and self.multiplicand <= 746
		then
			return fromFiniteNumber(math.exp(-self.multiplicand))
		end
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local expLevel = self.exponent
		if expLevel == 0 then
			local m = self.multiplicand
			if m <= 709 then
				local v = math.exp(m)
				if v < FLOAT64_LIMIT then
					return fromFiniteNumber(v)
				end
			end
			return fromExp1(1, m * LOG10_E_NUM)
		elseif expLevel == 1 then
			local m = self.multiplicand
			if m < 16.5 then
				return fromExp1(1, math.pow(10, m) * LOG10_E_NUM)
			end
			return fix({
				sign = 1,
				multiplicand = m + LOG10_LOG10_E_NUM,
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
		end
	end
	return pow10(mulNumber(self, LOG10_E_NUM))
end

local function clamp(self: AlyaNum, lower: AlyaNum, upper: AlyaNum): AlyaNum
	if compare(lower, upper) == 1 then
		error("clamp minimum must be less than or equal to maximum")
	end
	if compare(self, lower) == -1 then
		return ensureAlyaNum(lower)
	elseif compare(self, upper) == 1 then
		return ensureAlyaNum(upper)
	end
	return ensureAlyaNum(self)
end

local function lerp(self: AlyaNum, target: AlyaNum, alpha: AlyaNum): AlyaNum
	if alpha.sign == 0 or equals(self, target) then
		return ensureAlyaNum(self)
	elseif equalsOne(alpha) then
		return ensureAlyaNum(target)
	end
	if
		self.exponent == 0
		and target.exponent == 0
		and alpha.exponent == 0
		and self.tetrate == 0
		and target.tetrate == 0
		and alpha.tetrate == 0
		and self.pentate == 0
		and target.pentate == 0
		and alpha.pentate == 0
		and self.hexate == 0
		and target.hexate == 0
		and alpha.hexate == 0
		and self.heptate == 0
		and target.heptate == 0
		and alpha.heptate == 0
	then
		local a = self.sign * self.multiplicand
		local b = target.sign * target.multiplicand
		local t = alpha.sign * alpha.multiplicand
		local v = (1 - t) * a + t * b
		if v > -FLOAT64_LIMIT and v < FLOAT64_LIMIT then
			return fromFiniteNumber(v)
		end
	end
	return add(mul(subtract(ONE, alpha), self), mul(alpha, target))
end

local function logNumber(self: AlyaNum, base: number): AlyaNum
	if not (base > -HUGE and base < HUGE) then
		newNumber(base)
	end
	if base == 10 then
		return log10(self)
	end
	if self.sign <= 0 or base <= 0 or base == 1 then
		return ZERO
	end
	if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			if self.multiplicand == 1 then
				return ZERO
			end
			local v = math.log(self.multiplicand) / math.log(base)
			if v > -FLOAT64_LIMIT and v < FLOAT64_LIMIT then
				return fromFiniteNumber(v)
			end
		elseif exp == 1 then
			local v = self.multiplicand / math.log10(base)
			if v > -FLOAT64_LIMIT and v < FLOAT64_LIMIT then
				return fromFiniteNumber(v)
			end
		end
	end
	return div(log10(self), log10(fromFiniteNumber(base)))
end

--- Get the logarithm of the AlyaNum object with the specified number base.
--- @param self AlyaNum
--- @param number Base of the logarithm (AlyaNum)
--- @returns AlyaNum | nil
local function log(self: AlyaNum, number: AlyaNum): AlyaNum
	if
		number.exponent == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
	then
		return logNumber(self, number.sign * number.multiplicand)
	end
	return div(log10(self), log10(number))
end

--- Returns the remainder of AlyaNum divided by another. Macro for AlyaNum % AlyaNum.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function mod(self: AlyaNum, number: AlyaNum): AlyaNum
	if self.sign == 0 then
		return ZERO
	end
	if number.sign == 0 then
		return ensureAlyaNum(self)
	end
	if
		self.tetrate == 0
		and self.pentate == 0
		and self.hexate == 0
		and self.heptate == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
		and self.exponent < 2
		and number.exponent < 2
		and (self.exponent == 0 or self.multiplicand <= LOG10_FLOAT64_LIMIT)
		and (number.exponent == 0 or number.multiplicand <= LOG10_FLOAT64_LIMIT)
	then
		local left = if self.exponent == 1 then math.pow(10, self.multiplicand) else self.multiplicand
		local right = if number.exponent == 1 then math.pow(10, number.multiplicand) else number.multiplicand
		return fromFiniteNumber(self.sign * math.fmod(left, right))
	end
	local absoluteNumber = if number.sign == 1 then number else abs(number)
	if self.sign == -1 then
		return unary(mod(abs(self), absoluteNumber))
	end
	return subtract(self, mul(floor(div(self, absoluteNumber)), absoluteNumber))
end

local function modNumber(self: AlyaNum, divisor: number): AlyaNum
	if not (divisor > -HUGE and divisor < HUGE) then
		newNumber(divisor)
	end
	local selfSign = self.sign
	if selfSign == 0 then
		return ZERO
	end
	if divisor == 0 then
		return ensureAlyaNum(self)
	end
	local right = if divisor > 0 then divisor else -divisor
	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local selfExp = self.exponent
		if selfExp == 0 then
			local rem = math.fmod(self.multiplicand, right)
			if rem == 0 then
				return ZERO
			end
			return setmetatable({
				sign = selfSign,
				multiplicand = rem,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 and self.multiplicand <= LOG10_FLOAT64_LIMIT then
			local rem = math.fmod(math.pow(10, self.multiplicand), right)
			if rem == 0 then
				return ZERO
			end
			if rem >= FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = selfSign,
					multiplicand = math.log10(rem),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = selfSign,
				multiplicand = rem,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
	end
	return mod(self, fromFiniteNumber(divisor))
end

local function powNumber(self: AlyaNum, exp: number): AlyaNum
	if not (exp > -HUGE and exp < HUGE) then
		newNumber(exp)
	end
	if exp == 0 then
		return ONE
	elseif exp == 1 then
		return ensureAlyaNum(self)
	elseif exp < 0 then
		return reciprocal(powNumber(self, -exp))
	end

	local selfSign = self.sign
	if selfSign == 0 then
		return ZERO
	end

	local resSign = 1
	if selfSign == -1 then
		if math.fmod(exp, 1) ~= 0 then
			return ZERO
		end
		if exp < FLOAT64_SAFE_LIMIT and math.fmod(exp, 2) == 1 then
			resSign = -1
		end
	end

	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local selfExp = self.exponent
		if selfExp == 0 then
			local m = self.multiplicand
			if m == 1 and selfSign == 1 then
				return ONE
			end
			local r = math.pow(m, exp)
			if r < FLOAT64_LIMIT then
				if r == 0 then
					return ZERO
				end
				if r < FLOAT64_SAFE_LIMIT then
					return setmetatable({
						sign = resSign,
						multiplicand = r,
						exponent = 0,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
				return setmetatable({
					sign = resSign,
					multiplicand = math.log10(r),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			local logR = math.log10(m) * exp
			if logR < FLOAT64_LIMIT then
				return fromExp1(resSign, logR)
			end
			return setmetatable({
				sign = resSign,
				multiplicand = math.log10(math.log10(m)) + math.log10(exp),
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 then
			local m = self.multiplicand * exp
			if m < FLOAT64_LIMIT then
				return fromExp1(resSign, m)
			end
			return setmetatable({
				sign = resSign,
				multiplicand = math.log10(self.multiplicand) + math.log10(exp),
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp >= FLOAT64_SAFE_LIMIT then
			return if resSign == selfSign then ensureAlyaNum(self) else unary(self)
		end

		local result = mutablePow10(mulNumber(log10Abs(self), exp))
		result.sign *= resSign
		return result
	end

	return if resSign == selfSign then ensureAlyaNum(self) else unary(self)
end

--- Raise a AlyaNum to the power of another AlyaNum. Macro for AlyaNum ^ AlyaNum.
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function pow(self: AlyaNum, number: AlyaNum): AlyaNum
	if number.sign == 0 or equalsOne(self) then
		return ONE
	elseif equalsOne(number) then
		return ensureAlyaNum(self)
	elseif
		number.exponent == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
	then
		return powNumber(self, number.sign * number.multiplicand)
	elseif number.sign == -1 then
		return reciprocal(pow(self, unary(number)))
	elseif self.sign == -1 then
		if isInteger(number) then
			if lessThan(mod(number, TWO), ONE) then
				return pow(abs(self), number)
			end
			return unary(pow(abs(self), number))
		end
		return ZERO
	elseif self.sign <= 0 then -- produces imaginary numbers, not supported
		return ZERO
	end

	local maxNum = max(self, number)
	if moreEquals(maxNum, MAX_POW) then
		return maxNum
	elseif
		self.sign == 1
		and self.multiplicand == 10
		and self.exponent == 0
		and self.tetrate == 0
		and self.pentate == 0
		and self.hexate == 0
		and self.heptate == 0
	then
		return pow10(number)
	end
	return pow10(mul(log10(self), number)) -- 10^(log(x)*y) = x^y
end

local function rootNumber(self: AlyaNum, degree: number): AlyaNum
	if not (degree > -HUGE and degree < HUGE) then
		newNumber(degree)
	end
	if degree == 1 then
		return ensureAlyaNum(self)
	elseif degree < 0 then
		return reciprocal(rootNumber(self, -degree))
	end

	local selfSign = self.sign
	if selfSign == 0 then
		return ZERO
	end

	local resSign = 1
	if selfSign == -1 then
		if degree < FLOAT64_SAFE_LIMIT and math.fmod(degree, 2) == 1 then
			resSign = -1
		else
			return ZERO
		end
	end

	if degree == 0 then
		return ONE
	elseif degree < 1 then
		local inv = 1 / degree
		if inv < FLOAT64_LIMIT then
			return powNumber(self, inv)
		end
		return pow(self, reciprocal(fromFiniteNumber(degree)))
	end

	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local selfExp = self.exponent
		if selfExp == 0 then
			local m = self.multiplicand
			if m == 1 and resSign == 1 then
				return ONE
			end
			local r = math.pow(m, 1 / degree)
			if r < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = resSign,
					multiplicand = r,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = resSign,
				multiplicand = math.log10(r),
				exponent = 1,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif selfExp == 1 then
			return fromExp1(resSign, self.multiplicand / degree)
		elseif selfExp >= FLOAT64_SAFE_LIMIT then
			return if resSign == selfSign then ensureAlyaNum(self) else unary(self)
		end
		local result = mutablePow10(divNumber(log10Abs(self), degree))
		result.sign *= resSign
		return result
	end

	return if resSign == selfSign then ensureAlyaNum(self) else unary(self)
end

--- Returns the n-th root of the AlyaNum. Macro for AlyaNum ^ (1/AlyaNum).
--- @param self AlyaNum
--- @param number AlyaNum
--- @returns AlyaNum
local function root(self: AlyaNum, number: AlyaNum): AlyaNum
	if
		number.exponent == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
	then
		return rootNumber(self, number.sign * number.multiplicand)
	end
	if equalsOne(number) then
		return ensureAlyaNum(self)
	elseif number.sign == -1 then
		return reciprocal(root(self, unary(number)))
	elseif self.sign == -1 then
		if isInteger(number) and equals(mod(number, TWO), ONE) then
			return unary(root(abs(self), number))
		end
		return ZERO
	elseif lessThan(number, ONE) then
		return pow(self, reciprocal(number))
	elseif equalsOne(self) then
		return ONE
	elseif self.sign == 0 then
		return ZERO
	elseif moreThan(max(self, number), MAX_POW) then
		if moreThan(self, number) then
			return ensureAlyaNum(self)
		else
			return ZERO
		end
	end
	return pow10(div(log10(self), number)) -- 10^(log(x)/y) = x^(1/y)
end

-- Special functions and hyperoperations

--- Returns the factorial of a non-negative integer AlyaNum.
--- Uses exact multiplication through 170!, then evaluates Stirling's expansion in log10 space.
--- @returns AlyaNum
local function factorial(self: AlyaNum): AlyaNum
	if self.sign == -1 then
		error("factorial is undefined for negative numbers")
	elseif not isInteger(self) then
		error("factorial requires a non-negative integer")
	elseif self.sign == 0 or equalsOne(self) then
		return ONE
	end

	if self.exponent == 0 and self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
		local n = self.multiplicand
		if n <= 170 then
			local acc = 1
			for i = 2, n do
				acc *= i
			end
			return fromFiniteNumber(acc)
		elseif n <= 1000000 then
			local logN = math.log10(n)
			local invN = 1 / n
			local invN2 = invN * invN
			local invN3 = invN2 * invN
			local invN5 = invN3 * invN2
			local logFact = n * (logN - LOG10_E_NUM)
				+ 0.5 * logN
				+ LOG10_SQRT_TWO_PI_NUM
				+ invN * STIRLING_C1_NUM
				- invN3 * STIRLING_C3_NUM
				+ invN5 * STIRLING_C5_NUM
			return fromExp1(1, logFact)
		end
	end

	local logN = log10(self)
	local logFactorial = mul(self, subtract(logN, LOG10_E))
	logFactorial = add(logFactorial, mul(HALF, logN))
	logFactorial = add(logFactorial, LOG10_SQRT_TWO_PI)
	return pow10(logFactorial)
end

local function f_lambertw(z: number): number
	if z < NEG_INV_E then
		return 0
	elseif z > 1.79e308 then
		return z
	elseif z == 0 then
		return 0
	elseif z == 1 then
		return 0.56714329040978387299997
	elseif z <= NEG_INV_E + 1e-15 then
		return -1
	end

	local w: number
	if z < 0 then
		if z < -0.35 then
			local p = math.sqrt(2 * (E_NUM * z + 1))
			w = -1 + p - p * p / 3
		else
			w = z * (1 - z)
		end
	elseif z < 3 then
		w = math.log(1 + z)
	else
		local lnz = math.log(z)
		local lnlnz = math.log(lnz)
		w = lnz - lnlnz + (lnlnz / lnz) * (1 + (lnlnz - 2) / (2 * lnz))
	end

	-- Halley's method with cubic convergence in overflow-safe form
	for _ = 1, 20 do
		local w1 = w + 1
		if w1 == 0 then
			return -1
		end
		local r = w - z * math.exp(-w)
		local denom = w1 - (w + 2) * r / (2 * w1)
		local delta = r / denom
		w -= delta
		if math.abs(delta) <= LAMBERTW_TOL * math.abs(w) then
			return w
		end
	end
	return w
end

local function Hlambertw(self: AlyaNum): AlyaNum
	local lnSelf = logNumber(self, E_NUM)
	local lnLnSelf = logNumber(lnSelf, E_NUM)
	return add(subtract(lnSelf, lnLnSelf), div(lnLnSelf, lnSelf))
end

--- Returns the value of the AlyaNum after going through the Lambert W function.
--- This is a fairly expensive operation.
--- @see https://en.wikipedia.org/wiki/Lambert_W_function
--- @returns AlyaNum
local function lambertw(self: AlyaNum): AlyaNum
	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			local w = f_lambertw(self.sign * self.multiplicand)
			if w == 0 then
				return ZERO
			end
			local s = if w > 0 then 1 else -1
			return setmetatable({
				sign = s,
				multiplicand = if w > 0 then w else -w,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif exp == 1 and (self.sign == -1 or self.multiplicand <= 308) then
			local val = if self.sign == -1 then -math.pow(10, self.multiplicand) else math.pow(10, self.multiplicand)
			local w = f_lambertw(val)
			if w == 0 then
				return ZERO
			end
			local s = if w > 0 then 1 else -1
			return setmetatable({
				sign = s,
				multiplicand = if w > 0 then w else -w,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
	end
	if lessEquals(self, E308) then
		return fromFiniteNumber(f_lambertw(toNumber(self)))
	elseif moreThan(self, MAX_POW) then
		return ensureAlyaNum(self)
	elseif moreThan(self, MAX_MUL) then
		return log10(self)
	end
	return Hlambertw(self)
end

local function slogCore(self: AlyaNum, base: AlyaNum): AlyaNum?
	if self.sign == -1 then
		return NEG_ONE
	elseif equalsOne(self) then
		return ZERO
	elseif equals(self, base) then
		return ONE
	elseif lessThan(base, ERECIPE) then
		return fix(clone(self))
	elseif moreThan(max(self, base), MAX_TETRATE) then
		if moreThan(self, base) then
			return fix(clone(self))
		end
		return ZERO
	elseif moreThan(max(self, base), MAX_POW) then
		if moreThan(self, base) then
			local copy = clone(self)
			copy.tetrate -= 1
			return fix(addNumber(copy, -copy.exponent))
		end
		return ZERO
	end

	local current = clone(self)
	local q = 0
	local t = (current.exponent or 0) - (base.exponent or 0)
	if t > 3 then
		local p = t - 3
		q += p
		current.exponent -= p
	end
	for _ = 1, 99 do
		if current.sign == -1 then
			current = pow(base, current)
			q -= 1
		else
			if lessEquals(current, ONE) then
				return fromFiniteNumber(q + toNumber(current) - 1)
			else
				q += 1
				current = log(current, base)
			end
		end
	end
	if moreThan(current, TEN) then
		return fromFiniteNumber(q)
	end
	return nil
end

local function slogNumber(self: AlyaNum, baseVal: number): AlyaNum?
	if not (baseVal > -HUGE and baseVal < HUGE) then
		newNumber(baseVal)
	end
	local selfSign = self.sign
	if selfSign == -1 then
		return NEG_ONE
	end

	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local selfExp = self.exponent
		if selfExp == 0 then
			if selfSign == 1 then
				local m = self.multiplicand
				if m == 1 then
					return ZERO
				elseif m == baseVal then
					return ONE
				end
			end
		elseif
			baseVal >= FLOAT64_SAFE_LIMIT
			and selfExp == 1
			and selfSign == 1
			and self.multiplicand == math.log10(baseVal)
		then
			return ONE
		end
		if baseVal < ERECIPE_NUM then
			return fix(clone(self))
		end

		if baseVal == 10 and selfExp < FLOAT64_SAFE_LIMIT then
			local q = selfExp
			local val = if selfSign == 0 then 0 else self.multiplicand
			while val > 1 do
				val = math.log10(val)
				q += 1
			end
			local res = q + val - 1
			if res == 0 then
				return ZERO
			end
			local s = if res > 0 then 1 else -1
			local m = if res > 0 then res else -res
			if m < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = s,
					multiplicand = m,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return setmetatable({
				sign = s,
				multiplicand = math.log10(m),
				exponent = 1,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		elseif baseVal < FLOAT64_SAFE_LIMIT and selfExp <= 1 then
			local invLnB = 1 / math.log(baseVal)
			local q = 0
			local val: number
			if selfSign == 0 then
				val = 0
			elseif selfExp == 0 then
				val = self.multiplicand
			else
				val = self.multiplicand * LN10 * invLnB
				q = 1
			end
			for _ = 1, 99 do
				if val < 0 then
					val = math.pow(baseVal, val)
					q -= 1
				elseif val <= 1 then
					return fromFiniteNumber(q + val - 1)
				else
					val = math.log(val) * invLnB
					q += 1
				end
			end
			if val > 10 then
				return fromFiniteNumber(q)
			end
			return nil
		end
	end

	return slogCore(self, fromFiniteNumber(baseVal))
end

--- Returns the super-logarithm of the AlyaNum with the specified base.
--- @param self AlyaNum
--- @param base Base of the logarithm (AlyaNum)
--- @returns AlyaNum | nil
--- @see https://en.wikipedia.org/wiki/Iterated_logarithm
local function slog(self: AlyaNum, base: AlyaNum): AlyaNum?
	if base.exponent == 0 and base.tetrate == 0 and base.pentate == 0 and base.hexate == 0 and base.heptate == 0 then
		local baseVal = base.sign * base.multiplicand
		if self.tetrate == 0 and self.pentate == 0 and self.hexate == 0 and self.heptate == 0 then
			if baseVal == 10 and self.exponent < FLOAT64_SAFE_LIMIT then
				return slogNumber(self, 10)
			elseif self.exponent <= 1 then
				return slogNumber(self, baseVal)
			end
		end
	end
	return slogCore(self, base)
end

local function tetrateCore(self: AlyaNum, number: AlyaNum): AlyaNum
	if lessThan(number, NEG_TWO) or equals(number, NEG_ONE) then -- negative tetrational values dont really exist so just return 0
		return ZERO
	elseif self.sign == 0 then
		if number.sign == 0 or equals(mod(number, TWO), ZERO) then -- 0^^0 = 0, 0^^any even number = 0
			return ZERO
		end
		return ONE -- 0^^any odd number = 1
	elseif equalsOne(self) or number.sign == 0 then -- 1^^y = 1 || x^^0 = 1
		return ONE
	elseif equalsOne(number) then -- x^^1 = x
		return ensureAlyaNum(self)
	elseif equals(number, TWO) then -- x^^2 = x^x
		return pow(self, self)
	end

	local maxNum = max(self, number)
	if moreThan(maxNum, MAX_TETRATE) then -- number is too big for tetration to matter
		return maxNum
	elseif moreThan(self, MAX_POW) or moreThan(number, MAX_SAFE) then -- use lambertw for approximation
		if lessThan(self, ERECIPE) then
			local nel = unary(logNumber(self, E_NUM))
			return div(lambertw(nel), nel)
		end
		local slogSelf = slogNumber(self, 10)
		if slogSelf == nil then
			error("slog failed to compute for tetrate")
		end
		local q = clone(add(slogSelf, number))
		q.tetrate += 1
		return fix(q)
	end
	local revertedTetrate = toNumber(number)
	local floored = math.floor(revertedTetrate)
	local result = powNumber(self, revertedTetrate - floored)
	local check = ZERO
	local count = 0
	for _ = 1, 100 do -- maximum times to perform algorithm is 100, should be enough for any number
		if not (floored ~= 0 and lessThan(result, MAX_ADD)) then
			break
		end
		count += 1
		if floored > 0 then
			result = pow(self, result)
			if equals(check, result) then -- nothing happens so just break
				floored = 0
				break
			end
			check = result
			floored -= 1
		else
			result = log(result, self) -- log since its negative now
			if equals(check, result) then
				floored = 0
				break
			end
			check = result
			floored += 1
		end
	end
	if count == 100 or lessThan(self, ERECIPE) then
		floored = 0
	end
	local finalResult = clone(result)
	finalResult.exponent += floored
	return fix(finalResult)
end

local function tetrateNumber(self: AlyaNum, height: number): AlyaNum
	if not (height > -HUGE and height < HUGE) then
		newNumber(height)
	end
	if height < -2 or height == -1 then
		return ZERO
	end
	local selfSign = self.sign
	if selfSign == 0 then
		if height == 0 or math.fmod(height, 2) == 0 then
			return ZERO
		end
		return ONE
	elseif height == 0 then
		return ONE
	elseif height == 1 then
		return ensureAlyaNum(self)
	end

	if selfSign == 1 and self.tetrate + self.pentate + self.hexate + self.heptate == 0 and self.exponent == 0 then
		local baseVal = self.multiplicand
		if baseVal == 1 then
			return ONE
		elseif height == 2 then
			local r = math.pow(baseVal, baseVal)
			if r < FLOAT64_SAFE_LIMIT then
				return setmetatable({
					sign = 1,
					multiplicand = r,
					exponent = 0,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			elseif r < FLOAT64_LIMIT then
				return setmetatable({
					sign = 1,
					multiplicand = math.log10(r),
					exponent = 1,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				}, AlyaNum)
			end
			return fromExp1(1, math.log10(baseVal) * baseVal)
		elseif height <= FLOAT64_SAFE_LIMIT then
			local floored = math.floor(height)
			local frac = height - floored
			local resVal = if frac == 0 then 1 else math.pow(baseVal, frac)
			local count = 0
			local result: AlyaNum? = nil

			while floored ~= 0 and count < 100 do
				count += 1
				if floored > 0 then
					local nextVal = math.pow(baseVal, resVal)
					if nextVal < FLOAT64_LIMIT then
						if nextVal == resVal then
							floored = 0
							break
						end
						resVal = nextVal
						floored -= 1
					else
						result = fromExp1(1, resVal * math.log10(baseVal))
						floored -= 1
						break
					end
				else
					if resVal <= 0 then
						result = ZERO
						floored += 1
						break
					end
					local nextVal = math.log(resVal) / math.log(baseVal)
					if nextVal == resVal then
						floored = 0
						break
					end
					resVal = nextVal
					floored += 1
				end
			end

			if result == nil then
				if count == 100 or baseVal < ERECIPE_NUM then
					floored = 0
				end
				if floored == 0 then
					if resVal == 0 then
						return ZERO
					end
					local s = if resVal > 0 then 1 else -1
					local m = if resVal > 0 then resVal else -resVal
					if m < FLOAT64_SAFE_LIMIT then
						return setmetatable({
							sign = s,
							multiplicand = m,
							exponent = 0,
							tetrate = 0,
							pentate = 0,
							hexate = 0,
							heptate = 0,
						}, AlyaNum)
					end
					return setmetatable({
						sign = s,
						multiplicand = math.log10(m),
						exponent = 1,
						tetrate = 0,
						pentate = 0,
						hexate = 0,
						heptate = 0,
					}, AlyaNum)
				end
				local finalResult = fromFiniteNumber(resVal)
				finalResult.exponent += floored
				return fix(finalResult)
			end

			local check = ZERO
			local current = result
			while count < 100 and floored ~= 0 and lessThan(current, MAX_ADD) do
				count += 1
				if floored > 0 then
					current = pow(self, current)
					if equals(check, current) then
						floored = 0
						break
					end
					check = current
					floored -= 1
				else
					current = logNumber(current, baseVal)
					if equals(check, current) then
						floored = 0
						break
					end
					check = current
					floored += 1
				end
			end
			if count == 100 or baseVal < ERECIPE_NUM then
				floored = 0
			end
			local finalResult = clone(current)
			finalResult.exponent += floored
			return fix(finalResult)
		end
	elseif height == 2 then
		return pow(self, self)
	end

	return tetrateCore(self, fromFiniteNumber(height))
end

--- Returns x^^y, where ^^ = tetration, and tetration is repeated exponentiation.
--- This is an expensive operation, performing generally ~8-80x worse than mul depending on different values and whether the height is an integer or not.
--- Do try to minimize calls of this function.
--- @param self AlyaNum
--- @param number Height of the power tower. If the height is not an integer, lambertw is used to approximate the final result.
--- @returns AlyaNum
--- @see https://en.wikipedia.org/wiki/Tetration
local function tetrate(self: AlyaNum, number: AlyaNum): AlyaNum
	if
		number.exponent == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
		and self.sign == 1
		and self.exponent == 0
		and self.tetrate == 0
		and self.pentate == 0
		and self.hexate == 0
		and self.heptate == 0
	then
		return tetrateNumber(self, number.sign * number.multiplicand)
	end
	return tetrateCore(self, number)
end

local function pentlog(self: AlyaNum, base: AlyaNum): AlyaNum?
	if self.sign == -1 then
		return NEG_ONE
	elseif equalsOne(self) then
		return ZERO
	elseif equals(self, base) then
		return ONE
	elseif lessThan(base, ERECIPE) then
		return clone(self)
	elseif moreThan(max(self, base), MAX_PENTATE) then
		if moreThan(self, base) then
			return fix(clone(self))
		end
		return ZERO
	elseif moreThan(max(self, base), MAX_TETRATE) then
		if moreThan(self, base) then
			local copy = clone(self)
			copy.pentate -= 1
			return fix(addNumber(copy, -copy.tetrate))
		end
		return ZERO
	end

	local current = clone(self)
	local q = 0
	local t = (current.tetrate or 0) - (base.tetrate or 0)
	if t > 3 then
		local p = t - 3
		q += p
		current.tetrate -= p
	end
	for _ = 1, 99 do
		if current.sign == -1 then
			current = tetrate(base, current)
			q -= 1
		else
			if lessEquals(current, ONE) then
				return fromFiniteNumber(q + toNumber(current) - 1)
			else
				q += 1
				local nextValue = slog(current, base)
				if nextValue == nil then
					return nil
				end
				current = nextValue
			end
		end
	end
	if moreThan(current, TEN) then
		return fromFiniteNumber(q)
	end
	return nil
end

--- Returns x^^^y, where ^^^ = pentation, and pentation is repeated tetration.
--- This is an expensive operation, performing generally ~8-80x worse than mul depending on different values and whether the height is an integer or not.
--- Do try to minimize calls of this function.
--- @param self AlyaNum
--- @param number Height of the tetration tower. If the height is not an integer, lambertw is used to approximate the final result.
--- @returns AlyaNum
--- @see https://en.wikipedia.org/wiki/Pentation
local function pentate(self: AlyaNum, number: AlyaNum): AlyaNum
	if lessThan(number, NEG_TWO) or equals(number, NEG_ONE) then
		return ZERO
	elseif self.sign == 0 then
		if number.sign == 0 or equals(mod(number, TWO), ZERO) then
			return ZERO
		end
		return ONE
	elseif equalsOne(self) or number.sign == 0 then
		return ONE
	elseif equalsOne(number) then
		return ensureAlyaNum(self)
	elseif equals(number, TWO) then
		return tetrate(self, self)
	elseif equals(self, TWO) then
		if equals(number, THREE) then
			return makeAlya(1, 65536, 0) -- dumb edge case
		end
	end

	local maxNum = max(self, number)
	if moreThan(maxNum, MAX_PENTATE) then
		return maxNum
	elseif moreThan(self, MAX_POW) or moreThan(number, MAX_SAFE) then
		if lessThan(self, ERECIPE) then
			local nel = unary(logNumber(self, E_NUM))
			return div(lambertw(nel), nel)
		end
		local slogSelf = slogNumber(self, 10)
		if slogSelf == nil then
			error("slog failed to compute for tetrate")
		end
		local q = clone(add(slogSelf, number))
		q.tetrate = number.tetrate
		q.pentate = number.pentate + 1
		return fix(q)
	end
	local revertedPentate = toNumber(number)
	local floored = math.floor(revertedPentate)
	local result = powNumber(self, revertedPentate - floored)
	local check = ZERO
	local count = 0
	for _ = 1, 100 do
		if not (floored ~= 0 and lessThan(result, MAX_ADD)) then
			break
		end
		count += 1
		if floored > 0 then
			result = tetrate(self, result)
			if equals(check, result) then
				floored = 0
				break
			end
			check = result
			floored -= 1
		else
			local nextResult = slog(result, self)
			if nextResult == nil then
				error("slog failed to compute for pentate")
			end
			result = nextResult
			if equals(check, result) then
				floored = 0
				break
			end
			check = result
			floored += 1
		end
	end
	if count == 100 or lessThan(self, ERECIPE) then
		floored = 0
	end
	local finalResult = clone(result)
	finalResult.tetrate += floored
	return fix(finalResult)
end

local function pentateNumber(self: AlyaNum, height: number): AlyaNum
	if not (height > -HUGE and height < HUGE) then
		newNumber(height)
	end
	if height < -2 or height == -1 then
		return ZERO
	end
	local selfSign = self.sign
	if selfSign == 0 then
		if height == 0 or math.fmod(height, 2) == 0 then
			return ZERO
		end
		return ONE
	elseif height == 0 then
		return ONE
	elseif height == 1 then
		return ensureAlyaNum(self)
	elseif height == 2 then
		if selfSign == 1 and self.tetrate + self.pentate + self.hexate + self.heptate == 0 and self.exponent == 0 then
			return tetrateNumber(self, self.multiplicand)
		end
		return tetrate(self, self)
	elseif equalsOne(self) then
		return ONE
	elseif
		height == 3
		and selfSign == 1
		and self.multiplicand == 2
		and self.exponent == 0
		and self.tetrate + self.pentate + self.hexate + self.heptate == 0
	then
		return setmetatable({
			sign = 1,
			multiplicand = 65536,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	return pentate(self, fromFiniteNumber(height))
end

local function hextlog(self: AlyaNum, base: AlyaNum): AlyaNum?
	if self.sign == -1 then
		return NEG_ONE
	elseif equalsOne(self) then
		return ZERO
	elseif equals(self, base) then
		return ONE
	elseif lessThan(base, ERECIPE) then
		return clone(self)
	elseif moreThan(max(self, base), MAX_HEXATE) then
		if moreThan(self, base) then
			return fix(clone(self))
		end
		return ZERO
	elseif moreThan(max(self, base), MAX_PENTATE) then
		if moreThan(self, base) then
			local copy = clone(self)
			copy.hexate -= 1
			return fix(addNumber(copy, -copy.pentate))
		end
		return ZERO
	end

	local current = clone(self)
	local q = 0
	local t = (current.pentate or 0) - (base.pentate or 0)
	if t > 3 then
		local p = t - 3
		q += p
		current.pentate -= p
	end
	for _ = 1, 99 do
		if current.sign == -1 then
			current = pentate(base, current)
			q -= 1
		else
			if lessEquals(current, ONE) then
				return fromFiniteNumber(q + toNumber(current) - 1)
			else
				q += 1
				local nextValue = pentlog(current, base)
				if nextValue == nil then
					return nil
				end
				current = nextValue
			end
		end
	end
	if moreThan(current, TEN) then
		return fromFiniteNumber(q)
	end
	return nil
end

--- Returns x^^^^y, where ^^^^ = hexation, and hexation is repeated pentation.
--- This is an expensive operation, performing generally ~8-80x worse than mul depending on different values and whether the height is an integer or not.
--- Do try to minimize calls of this function.
--- @param self AlyaNum
--- @param number Height of the pentation tower. If the height is not an integer, lambertw is used to approximate the final result.
--- @returns AlyaNum
--- @see https://en.wikipedia.org/wiki/Hexation
local function hexate(self: AlyaNum, number: AlyaNum): AlyaNum
	if lessThan(number, NEG_TWO) or equals(number, NEG_ONE) then
		return ZERO
	elseif self.sign == 0 then
		if number.sign == 0 or equals(mod(number, TWO), ZERO) then
			return ZERO
		end
		return ONE
	elseif equalsOne(self) or number.sign == 0 then
		return ONE
	elseif equalsOne(number) then
		return ensureAlyaNum(self)
	elseif equals(number, TWO) then
		return pentate(self, self)
	end

	local maxNum = max(self, number)
	if moreThan(maxNum, MAX_HEXATE) then
		return maxNum
	elseif moreThan(self, MAX_POW) or moreThan(number, MAX_SAFE) then
		if lessThan(self, ERECIPE) then
			local nel = unary(logNumber(self, E_NUM))
			return div(lambertw(nel), nel)
		end
		local slogSelf = slogNumber(self, 10)
		if slogSelf == nil then
			error("slog failed to compute for hexate")
		end
		local q = clone(add(slogSelf, number))
		q.tetrate = number.tetrate
		q.pentate = number.pentate
		q.hexate = number.hexate + 1
		return fix(q)
	end
	local revertedHexate = toNumber(number)
	local floored = math.floor(revertedHexate)
	local result = powNumber(self, revertedHexate - floored)
	local check = ZERO
	local count = 0
	for _ = 1, 100 do
		if not (floored ~= 0 and lessThan(result, MAX_ADD)) then
			break
		end
		count += 1
		if floored > 0 then
			result = pentate(self, result)
			if equals(check, result) then
				floored = 0
				break
			end
			check = result
			floored -= 1
		else
			local nextResult = pentlog(result, self)
			if nextResult == nil then
				error("pentlog failed to compute for hexate")
			end
			result = nextResult
			if equals(check, result) then
				floored = 0
				break
			end
			check = result
			floored += 1
		end
	end
	if count == 100 or lessThan(self, ERECIPE) then
		floored = 0
	end
	local finalResult = clone(result)
	finalResult.pentate += floored
	return fix(finalResult)
end

local function scaleByFraction(number: AlyaNum, fraction: number): AlyaNum
	if number.sign == 0 or fraction == 0 then
		return ZERO
	elseif fraction == 1 then
		return ensureAlyaNum(number)
	elseif
		number.exponent == 0
		and number.tetrate == 0
		and number.pentate == 0
		and number.hexate == 0
		and number.heptate == 0
	then
		return fromFiniteNumber(number.sign * number.multiplicand * fraction)
	end

	local logarithm = addNumber(log10Abs(number), math.log10(fraction))
	local result = pow10(logarithm)
	result.sign = number.sign
	return result
end

--- Returns a uniformly distributed random AlyaNum in the range [min, max).
--- With one argument, returns a value in the range [0, max). With no arguments,
--- returns a value in the range [0, 1).
--- @param minimum Inclusive lower bound, or the exclusive upper bound when maximum is omitted.
--- @param maximum Exclusive upper bound.
--- @returns AlyaNum
local function random(minimum: Number?, maximum: Number?): AlyaNum
	local lower: AlyaNum
	local upper: AlyaNum
	if maximum == nil then
		lower = ZERO
		upper = AlyaNum.new(minimum or ONE)
	else
		lower = AlyaNum.new(minimum or ZERO)
		upper = AlyaNum.new(maximum)
	end

	if moreThan(lower, upper) then
		lower, upper = upper, lower
	elseif equals(lower, upper) then
		return lower
	end

	local span = subtract(upper, lower)
	return add(lower, scaleByFraction(span, math.random()))
end

--- Checks if this AlyaNum is approximately equal to the specified number.
--- Relative tolerance is used for nonzero values, while absolute tolerance is
--- also checked to support values near zero and values with opposite signs.
--- @param self AlyaNum
--- @param number AlyaNum
--- @param relativeTolerance Maximum relative difference. Defaults to 1e-9.
--- @param absoluteTolerance Maximum absolute difference. Defaults to 0.
--- @returns boolean
local function isCloseTo(
	self: AlyaNum,
	number: AlyaNum,
	relativeTolerance: number?,
	absoluteTolerance: Number?
): boolean
	local relativeLimit = relativeTolerance or DEFAULT_RELATIVE_TOLERANCE
	if relativeLimit < 0 or relativeLimit >= HUGE or relativeLimit ~= relativeLimit then
		error("relative tolerance must be a finite non-negative number")
	end

	local hasAbsLimit = absoluteTolerance ~= nil and absoluteTolerance ~= 0
	local absoluteLimit: AlyaNum? = nil
	if hasAbsLimit then
		local parsed = AlyaNum.new(absoluteTolerance :: Number)
		if parsed.sign == -1 then
			error("absolute tolerance must be non-negative")
		end
		if parsed.sign ~= 0 then
			absoluteLimit = parsed
		end
	end

	if equals(self, number) then
		return true
	end

	if absoluteLimit ~= nil then
		local difference = abs(subtract(self, number))
		if lessEquals(difference, absoluteLimit) then
			return true
		end
	end

	if self.sign == 0 or number.sign == 0 or self.sign ~= number.sign then
		return false
	end

	local selfMagnitude = abs(self)
	local numberMagnitude = abs(number)
	local maxMagnitude = absMax(selfMagnitude, numberMagnitude)

	if
		maxMagnitude.exponent <= 1
		and maxMagnitude.tetrate == 0
		and maxMagnitude.pentate == 0
		and maxMagnitude.hexate == 0
		and maxMagnitude.heptate == 0
	then
		local difference = abs(subtract(self, number))
		return lessEquals(difference, mulNumber(maxMagnitude, relativeLimit))
	end

	local minMagnitude = absMinmax(selfMagnitude, numberMagnitude)
	local logarithmicDifference = abs(subtract(log10(maxMagnitude), log10(minMagnitude)))
	return compareWithNumber(logarithmicDifference, math.log10(1 + relativeLimit)) <= 0
end

-- number type conversion utils
function AlyaNum.fromOnoe(onoeNum: any): AlyaNum
	local number: BaseAlyaNum
	if onoeNum.sign ~= nil then -- is an onoenum
		number = {
			sign = onoeNum.sign,
			multiplicand = onoeNum.multiplicand,
			exponent = onoeNum.exponent,
			tetrate = onoeNum.tetrate,
			pentate = onoeNum.pentate,
			hexate = onoeNum.hexate,
			heptate = onoeNum.heptate,
		}
	else -- probably already converted
		if onoeNum.mantissa == 0 then
			return ZERO
		end
		number = {
			sign = math.sign(onoeNum.mantissa),
			multiplicand = math.log10(math.abs(onoeNum.mantissa)) + onoeNum.exponent,
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}
	end
	return fix(number)
end

function AlyaNum.fromOmega(onum: any): AlyaNum
	local number: BaseAlyaNum
	if onum.sign ~= nil then -- probably already converted
		number = {
			sign = onum.sign,
			multiplicand = onum.multiplicand,
			exponent = onum.exponent,
			tetrate = onum.tetrate,
			pentate = onum.pentate,
			hexate = onum.hexate,
			heptate = onum.heptate,
		}
	else
		local tuple = onum[2]
		number = {
			sign = onum[1] or 0,
			multiplicand = tuple[1] or 0,
			exponent = tuple[2] or 0,
			tetrate = tuple[3] or 0,
			pentate = tuple[4] or 0,
			hexate = tuple[5] or 0,
			heptate = tuple[6] or 0,
		}
	end
	return fix(number)
end

-- Formatting helpers

local function toSerika(self: AlyaNum): (number, number)
	local sign = self.sign
	if sign == 0 then
		return 0, 0
	elseif self.heptate > 0 or self.hexate > 0 or self.pentate > 0 or self.tetrate > 0 then
		return 10, HUGE
	end
	local expLevel = self.exponent
	if expLevel == 0 then
		local logValue = math.log10(self.multiplicand)
		local exponent = math.floor(logValue)
		local power = math.pow(10, exponent)
		local mantissa: number
		if power == 0 then
			mantissa = math.pow(10, logValue - exponent) * sign
		else
			mantissa = (self.multiplicand / power) * sign
		end
		return mantissa, exponent
	elseif expLevel == 1 then
		local exponent = math.floor(self.multiplicand)
		local mantissa = math.pow(10, self.multiplicand - exponent) * sign
		return mantissa, exponent
	elseif expLevel == 2 and self.multiplicand <= 308 then
		local exp = math.pow(10, self.multiplicand)
		local flooredExp = math.floor(exp)
		local mantissa = math.pow(10, exp - flooredExp) * sign
		return mantissa, flooredExp
	else
		return 10, HUGE
	end
end

-- imported from serikanum
local function serikaNumEnforceDP(mantissa: number, exponent: number): string
	local power = math.pow(10, exponent)
	if DECIMAL_POINTS <= 0 then
		return tostring(math.round(mantissa * power))
	else
		return tostring(math.round(mantissa * power * DP_OFFSET) / DP_OFFSET)
	end
end

local function getTier1SuffixByGroup(group: number, hasBeginning: boolean): string?
	local idx = group - 1
	if idx < 0 then
		return nil
	end
	if hasBeginning and idx < 3 then
		return suffixes.beginning[idx + 1]
	end
	if idx == 0 then
		return nil
	end
	if idx < 10 then
		return suffixes.first[idx]
	end
	if idx < 100 then
		local d2 = math.floor(idx / 10)
		local d1 = idx - d2 * 10
		local second = suffixes.second[d2]
		local first = if d1 > 0 then suffixes.first[d1] else nil
		if first ~= nil then
			if second ~= nil then
				return (first :: string) .. (second :: string)
			end
			return first :: string
		end
		return second or ""
	end
	local d3 = math.floor(idx / 100)
	local third = suffixes.third[d3]
	if third == nil then
		return nil
	end
	local rem = idx - d3 * 100
	local d2 = math.floor(rem / 10)
	local d1 = rem - d2 * 10
	local second = if d2 > 0 then suffixes.second[d2] else nil
	local first = if d1 > 0 then suffixes.first[d1] else nil
	if first ~= nil then
		if second ~= nil then
			return (first :: string) .. (second :: string) .. third
		end
		return (first :: string) .. third
	elseif second ~= nil then
		return (second :: string) .. third
	else
		return third
	end
end

local function getTier2Suffix(exponent: number): string?
	if exponent == HUGE then
		return nil
	end
	local idx = math.floor(exponent / 3) - 1
	local suffix = ""
	for i = math.floor(math.log10(idx) / 3), 0, -1 do
		local powed = math.pow(10, i * 3)
		if idx >= powed then
			local part1Exponent = math.floor(idx / powed)
			if part1Exponent > 1000 then
				part1Exponent = math.fmod(part1Exponent, 1000)
			end
			local part1 = getTier1SuffixByGroup(part1Exponent + 1, false)
			if part1 ~= nil and part1 ~= "U" then
				suffix ..= part1
			end
			if i ~= 0 then
				local part2 = suffixes.mult[i]
				if part2 ~= nil then
					suffix ..= part2
				end
			end
			idx = math.fmod(idx, powed)
		end
	end
	return suffix
end

local function formatSuffixOrNil(mantissa: number, exponent: number): string?
	if exponent < 3 then
		return serikaNumEnforceDP(mantissa, exponent)
	end
	local group = math.floor(exponent / 3)
	local remainder = exponent - group * 3
	local scaled = if remainder == 0 then mantissa elseif remainder == 1 then mantissa * 10 else mantissa * 100
	local rounded = if DECIMAL_POINTS <= 0 then math.round(scaled) else math.round(scaled * DP_OFFSET) / DP_OFFSET
	if rounded >= 1000 or rounded <= -1000 then
		mantissa = if rounded > 0 then 1 else -1
		group += 1
		exponent = group * 3
		rounded = mantissa
	end
	local suffix = if group > 1000 then getTier2Suffix(exponent) else getTier1SuffixByGroup(group, true)
	if suffix == nil then
		return nil
	end
	return tostring(rounded) .. suffix
end

local function numberToSuffix(number: number): string
	if number == 0 then
		return "0"
	end
	local absNum = if number > 0 then number else -number
	if absNum < 1000 then
		if DECIMAL_POINTS <= 0 then
			return tostring(math.round(number))
		end
		return tostring(math.round(number * DP_OFFSET) / DP_OFFSET)
	end
	local exponent = math.floor(math.log10(absNum))
	local formatted = formatSuffixOrNil(number / math.pow(10, exponent), exponent)
	if formatted ~= nil then
		return formatted
	end
	return tostring(math.floor(number * DP_OFFSET) / DP_OFFSET)
end

local function serikaNumToScientific(mantissa: number, exponent: number): string
	local e = if exponent == 0 then "0" else numberToSuffix(exponent)
	return tostring(math.floor(mantissa * DP_OFFSET) / DP_OFFSET) .. "e" .. e
end

local function formatExp0Suffix(sign: number, m: number): string
	if m < 1000 then
		local v = sign * m
		if DECIMAL_POINTS <= 0 then
			return tostring(math.round(v))
		end
		return tostring(math.round(v * DP_OFFSET) / DP_OFFSET)
	end
	local exponent = math.floor(math.log10(m))
	local group = math.floor(exponent / 3)
	local scaled = sign * (m / math.pow(10, group * 3))
	local rounded = if DECIMAL_POINTS <= 0 then math.round(scaled) else math.round(scaled * DP_OFFSET) / DP_OFFSET
	if rounded >= 1000 or rounded <= -1000 then
		group += 1
		rounded = sign
	end
	local suffix = getTier1SuffixByGroup(group, true)
	if suffix == nil then
		return serikaNumToScientific(sign * (m / math.pow(10, exponent)), exponent)
	end
	return tostring(rounded) .. suffix
end

--- Converts the AlyaNum into Hyper-E notation, Ex#a#b#c#d#e.
--- a is the number of times to perform 10^x, b is the number of times to perform 10^^x, c is the number of times to perform 10^^^x and so on.
--- @see https://googology.fandom.com/wiki/Hyper-E_notation
--- @param self AlyaNum
--- @returns string
local function toHyperE(self: AlyaNum): string
	if self.sign == -1 then
		return "-" .. toHyperE(abs(self))
	end
	if lessThan(self, MAX_SAFE) then
		if self.sign == 0 then
			return "0"
		end
		return formatExp0Suffix(self.sign, self.multiplicand)
	end
	local str = "E" .. numberToSuffix(self.multiplicand)
	local highestLevel = 0
	if self.heptate > 0 then
		highestLevel = 5
	elseif self.hexate > 0 then
		highestLevel = 4
	elseif self.pentate > 0 then
		highestLevel = 3
	elseif self.tetrate > 0 then
		highestLevel = 2
	elseif self.exponent > 0 then
		highestLevel = 1
	end
	if highestLevel >= 1 then
		str ..= "#" .. numberToSuffix(self.exponent)
	end
	if highestLevel >= 2 then
		str ..= "#" .. numberToSuffix(self.tetrate + 1)
	end
	if highestLevel >= 3 then
		str ..= "#" .. numberToSuffix(self.pentate + 1)
	end
	if highestLevel >= 4 then
		str ..= "#" .. numberToSuffix(self.hexate + 1)
	end
	if highestLevel >= 5 then
		str ..= "#" .. numberToSuffix(self.heptate + 1)
	end
	return str
end

--- Converts the AlyaNum into a format E(y)x.
--- y is the number of times to perform 10^x. For example, E(3)2 = 10^(10^(10^2))
--- @see https://googology.fandom.com/wiki/Nihilustheabsolutists_E_function
--- @param self AlyaNum
--- @returns string
local function toEnt(self: AlyaNum): string
	if self.sign == 0 then
		return "0"
	elseif self.sign == -1 then
		return "-" .. toEnt(abs(self))
	end
	if self.heptate > 0 or self.hexate > 0 or self.pentate > 0 then
		return toHyperE(self)
	end

	if self.tetrate > 0 then
		if self.tetrate > 1 or self.exponent > 1 or (self.exponent == 1 and self.multiplicand > 308) then
			return toHyperE(self)
		end
		local towerHeight = if self.exponent == 1 then math.pow(10, self.multiplicand) else self.multiplicand
		local wholeHeight = math.floor(towerHeight)
		local top = math.pow(10, towerHeight - wholeHeight)
		return "E(" .. numberToSuffix(wholeHeight) .. ")" .. numberToSuffix(top)
	end
	return "E(" .. numberToSuffix(self.exponent) .. ")" .. numberToSuffix(self.multiplicand)
end

--- Converts the AlyaNum into a string in an E chain.
--- An E chain is exactly what it says. 1e(1e1M) is formatted as ee1M.
--- E chains place all Es at the start, and have a maximum chain of 10 Es.
--- @param self AlyaNum
--- @returns string
local function toEChain(self: AlyaNum): string
	if self.sign == -1 then
		return "-" .. toEChain(abs(self))
	end
	if self.heptate > 0 or self.hexate > 0 or self.pentate > 0 or self.tetrate > 0 or self.exponent > 10 then
		return toEnt(self)
	end
	return string.rep("e", self.exponent) .. tostring(math.floor(self.multiplicand * DP_OFFSET) / DP_OFFSET)
end

--- Converts the AlyaNum object into a string in scientific notation format.
--- @param self AlyaNum
--- @returns string
local function toScientific(self: AlyaNum): string
	if self.sign == 0 then
		return "0"
	elseif self.sign == -1 then
		return "-" .. toScientific(abs(self))
	elseif self.heptate > 0 or self.hexate > 0 or self.pentate > 0 or self.tetrate > 0 or self.exponent > 2 then
		return toEChain(self)
	end

	local mantissa, exponent = toSerika(self)
	return serikaNumToScientific(mantissa, exponent)
end

--- Converts the AlyaNum into a string with a number and suffix.
--- Use the AlyaNum.changeSuffixes method to edit the suffixes.
--- If a suffix for the specified AlyaNum is not found, scientific notation is used.
--- @param self AlyaNum
--- @returns string
local function toSuffix(self: AlyaNum): string
	if self.sign == 0 then
		return "0"
	end
	if self.tetrate > 0 or self.pentate > 0 or self.hexate > 0 or self.heptate > 0 or self.exponent > 1 then
		return toScientific(self)
	end
	if self.exponent == 0 then
		return formatExp0Suffix(self.sign, self.multiplicand)
	end

	local mult = self.multiplicand
	local exponent = math.floor(mult)
	local group = math.floor(exponent / 3)
	local scaled = self.sign * math.pow(10, mult - group * 3)
	local rounded = if DECIMAL_POINTS <= 0 then math.round(scaled) else math.round(scaled * DP_OFFSET) / DP_OFFSET
	if rounded >= 1000 or rounded <= -1000 then
		group += 1
		exponent = group * 3
		rounded = self.sign
	end
	local suffix = if group > 1000 then getTier2Suffix(exponent) else getTier1SuffixByGroup(group, true)
	if suffix == nil then
		return serikaNumToScientific(self.sign * math.pow(10, mult - exponent), exponent)
	end
	return tostring(rounded) .. suffix
end

local function toString(self: AlyaNum): string
	local sign = self.sign
	if sign == 0 then
		return "0"
	end
	if self.tetrate + self.pentate + self.hexate + self.heptate == 0 then
		local exp = self.exponent
		if exp == 0 then
			local m = self.multiplicand
			if m < MAX_FRACTIONAL_NUM then
				local body = "1 / " .. toSuffix(fromFiniteNumber(1 / m))
				return if sign == -1 then "-" .. body else body
			end
			if DEFAULT_ABBREVIATION == "suffix" then
				return formatExp0Suffix(sign, m)
			end
		elseif exp == 1 and DEFAULT_ABBREVIATION == "suffix" and self.multiplicand < MAX_SUFFIX_EXP then
			local mult = self.multiplicand
			local exponent = math.floor(mult)
			local group = math.floor(exponent / 3)
			local scaled = sign * math.pow(10, mult - group * 3)
			local rounded = if DECIMAL_POINTS <= 0
				then math.round(scaled)
				else math.round(scaled * DP_OFFSET) / DP_OFFSET
			if rounded >= 1000 or rounded <= -1000 then
				group += 1
				exponent = group * 3
				rounded = sign
			end
			local idx = group - 1
			local suffix: string?
			if idx < 3 then
				suffix = if idx >= 0 then suffixes.beginning[idx + 1] else nil
			elseif idx < 10 then
				suffix = suffixes.first[idx]
			elseif idx < 100 then
				local d2 = math.floor(idx / 10)
				local d1 = idx - d2 * 10
				local second = suffixes.second[d2]
				local first = if d1 > 0 then suffixes.first[d1] else nil
				if first ~= nil then
					suffix = if second ~= nil then (first :: string) .. (second :: string) else first :: string
				else
					suffix = second or ""
				end
			elseif group <= 1000 then
				suffix = getTier1SuffixByGroup(group, true)
			else
				suffix = getTier2Suffix(exponent)
			end
			if suffix ~= nil then
				return tostring(rounded) .. (suffix :: string)
			end
			return serikaNumToScientific(sign * math.pow(10, mult - exponent), exponent)
		end
	end

	if sign == -1 then
		return "-" .. toString(abs(self))
	elseif absLessThan(self, MAX_SCIENTIFIC) then
		return toScientific(self)
	elseif absLessThan(self, MAX_E_CHAIN) then
		return toEChain(self)
	elseif absLessThan(self, MAX_ENT) then
		return toEnt(self)
	else
		return toHyperE(self)
	end
end

local function getSuffixExponent(suffix: string): number?
	local exponent = 0
	local matched = false
	for i, v in suffixes.third do
		local startIndex, endIndex = string.find(suffix, v, 1, true)
		if startIndex ~= nil then
			if endIndex ~= #suffix then
				return nil
			end
			matched = true
			exponent += i * 300
			suffix = string.sub(suffix, 1, startIndex - 1)
			break
		end
	end
	for i, v in suffixes.second do
		local startIndex, endIndex = string.find(suffix, v, 1, true)
		if startIndex ~= nil then
			if endIndex ~= #suffix then
				return nil
			end
			matched = true
			exponent += i * 30
			suffix = string.sub(suffix, 1, startIndex - 1)
			break
		end
	end
	for i, v in suffixes.first do
		local startIndex, endIndex = string.find(suffix, v, 1, true)
		if startIndex ~= nil then
			if endIndex ~= #suffix then
				return nil
			end
			matched = true
			exponent += i * 3
			suffix = string.sub(suffix, 1, startIndex - 1)
			break
		end
	end
	for i, v in suffixes.beginning do
		local startIndex, endIndex = string.find(suffix, v, 1, true)
		if startIndex ~= nil then
			if endIndex ~= #suffix then
				return nil
			end
			matched = true
			exponent += i * 3 - 3
			suffix = string.sub(suffix, 1, startIndex - 1)
			break
		end
	end
	if not matched or suffix ~= "" then
		return nil
	end

	return exponent + 3
end

local function fromSuffix(str: string): AlyaNum?
	local startIndex, endIndex = string.find(str, "%a+")
	if startIndex == nil then
		return nil
	end
	local suffix = string.sub(str, startIndex, endIndex)
	local mantissa = tonumber(string.sub(str, 1, startIndex - 1))

	local exponent = getSuffixExponent(suffix)
	if mantissa ~= nil and exponent ~= nil and exponent > 0 then
		if mantissa == 0 then
			return ZERO
		end
		local sign = if mantissa > 0 then 1 else -1
		local absMantissa = if mantissa > 0 then mantissa else -mantissa
		return fromExp1(sign, math.log10(absMantissa) + exponent)
	else
		return nil
	end
end

local function parseNumberArray(value: string): { number }?
	local body = value:match("^%s*%[(.-)%]%s*$")
	if body == nil then
		return nil
	end

	local values = {}
	for _, token in string.split(body, ",") do
		local trimmed = token:match("^%s*(.-)%s*$")
		local number = tonumber(trimmed)
		if number == nil then
			return nil
		end
		values[#values + 1] = number
	end

	return values
end

function AlyaNum.fromString(str: string): AlyaNum
	local parsed = tonumber(str)
	if parsed ~= nil and parsed > -FLOAT64_LIMIT and parsed < FLOAT64_LIMIT then
		if parsed == 0 then
			return setmetatable({
				sign = 0,
				multiplicand = 0,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		local sign = if parsed > 0 then 1 else -1
		local multiplicand = if parsed > 0 then parsed else -parsed
		if multiplicand >= FLOAT64_SAFE_LIMIT then
			return setmetatable({
				sign = sign,
				multiplicand = math.log10(multiplicand),
				exponent = 1,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}, AlyaNum)
		end
		return setmetatable({
			sign = sign,
			multiplicand = multiplicand,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		}, AlyaNum)
	end
	if str == "[0]" then
		return ZERO
	end

	local eStart = string.find(str, "[eE]")
	if eStart ~= nil then
		local len = #str
		local eEnd = eStart
		while eEnd < len do
			local b = string.byte(str, eEnd + 1)
			if b == 101 or b == 69 then
				eEnd += 1
			else
				break
			end
		end
		local eCount = eEnd - eStart + 1
		local prefix = string.sub(str, 1, eStart - 1)
		local suffix = string.sub(str, eEnd + 1)

		if eCount == 1 then
			-- its scientific yk
			if string.match(prefix, "^[+-]?%d*%.?%d*$") ~= nil and string.match(suffix, "^[+-]?%d*%.?%d+$") ~= nil then
				local sign = 1
				local mantissa: number?
				if prefix == "" or prefix == "+" then
					mantissa = 1
				elseif prefix == "-" then
					sign = -1
					mantissa = 1
				else
					mantissa = tonumber(prefix)
				end
				local exponent = tonumber(suffix) or 0
				if mantissa ~= nil then
					local m: number = mantissa
					if m == 0 then
						return ZERO
					end
					if m < 0 then
						m = -m
						sign = -sign
					end
					if exponent < 0 then -- we are making a small number
						local small = m * math.pow(10, exponent)
						if small == 0 then
							return ZERO
						end
						return fromFiniteNumber(sign * small)
					end
					local first = exponent + math.log10(m)
					if first == 0 then
						return makeAlya(sign, 1, 0)
					end
					return fromExp1(sign, first)
				end
			end
		else
			-- its a e chain!
			if (prefix == "" or prefix == "+" or prefix == "-") and string.match(suffix, "^[+-]?%d*%.?%d+$") ~= nil then
				local sign = if prefix == "-" then -1 else 1
				return fix({
					sign = sign,
					multiplicand = tonumber(suffix) or 0,
					exponent = eCount,
					tetrate = 0,
					pentate = 0,
					hexate = 0,
					heptate = 0,
				})
			end
		end
	end

	local firstByte = string.byte(str, 1)
	if firstByte == 91 or firstByte == 32 or firstByte == 9 then
		local fields = parseNumberArray(str)
		if fields ~= nil then
			local sign = math.sign(fields[1] or 1)
			table.remove(fields, 1)
			return AlyaNum.fromOmega({ sign, fields })
		end
	end

	local fromSuff = fromSuffix(str)
	if fromSuff ~= nil then
		return fromSuff
	end
	return AlyaNum.new(parsed or 0)
end

--- Strips the metatable from the AlyaNum object and returns a BaseAlyaNum.
--- This is mutable, so be careful when using it.
function AlyaNum.toBaseAlya(self: AlyaNum): BaseAlyaNum
	return (setmetatable(self, nil) :: unknown) :: BaseAlyaNum
end

--- Converts AlyaNum to a single primitive number for leaderboards.
function AlyaNum.lbencode(self: AlyaNum): number
	local sign = self.sign
	if sign == 0 then
		return 0
		-- For maximum performance, you do not need to encode 0.
	end

	if self.heptate > 0 then
		-- good until 916 arrays
		local cnum = 1.2e17
		cnum += math.log10((self.heptate + (math.log10(self.hexate + 1) * 0.0625) + 1)) * 6.26775e14
		return sign * cnum
	elseif self.hexate > 0 then
		-- mode 11: I Do Not Konw
		local cnum = 1.1e17
		cnum += math.log10((self.hexate + (math.log10(self.pentate + 1) * 0.0625) + 1)) * 6.26775e14
		return sign * cnum
	elseif self.pentate > 0 then
		-- mode 10: Big Number Territory
		local cnum = 1e17
		cnum += math.log10((self.pentate + (math.log10(self.tetrate + 1) * 0.0625) + 1)) * 6.26775e14
		return sign * cnum
	elseif self.tetrate > 0 then
		if self.tetrate == 2 then
			-- mode 7: Post-EternityNum
			local cnum = 7e16
			cnum += math.log10((self.exponent + (math.log10(self.multiplicand) * 0.0625) + 1)) * 6.26775e14
			return sign * cnum
		elseif self.tetrate == 1 then
			-- mode 6: Beyond EternityNum
			local cnum = 6e16
			cnum += math.log10((self.exponent + (math.log10(self.multiplicand) * 0.0625) + 1)) * 6.26775e14
			return sign * cnum
		elseif self.tetrate < 9999 then
			-- mode 8: Pentation Empire
			local cnum = 8e16
			cnum += math.log10((self.exponent + (math.log10(self.multiplicand) * 0.0625) + 1)) * 6.26775e8
			cnum += self.tetrate * 1e10
			return sign * cnum
		end
		-- mode 9: Ultra Pentation
		local cnum = 9e16
		cnum += math.log10((self.tetrate + (math.log10(self.exponent + 1) * 0.0625) + 1)) * 6.26775e14
		return sign * cnum
	elseif self.exponent > 0 then
		if self.exponent < 4 then
			-- mode 1: Native BigNum
			-- mode 2: Native Post-BigNum
			-- mode 3: Native EternityNum
			return sign * ((math.log10((self.multiplicand + 1)) * 6.26775e14) + self.exponent * 1e16)
		elseif self.exponent <= 9999 then
			-- mode 4: Native Big EternityNum Numbers
			local cnum = 4e16
			cnum += math.log10((self.multiplicand + 1)) * 6.26775e8
			cnum += self.exponent * 1e10
			return sign * cnum
		end
		-- mode 5: Native Extreme EternityNum Numbers
		local cnum = 5e16
		cnum += math.log10((self.exponent + (math.log10(self.multiplicand) * 0.0625) + 1)) * 6.26775e14
		return sign * cnum
	elseif self.multiplicand > 0 then
		-- mode 0: Native Float
		return sign * (math.log10((self.multiplicand + 1)) * 6.26775e14)
	end

	-- Assuming the number is valid, it should never reach this point. If it does, return 0 to avoid errors.
	return 0
end

--- Converts a single primitive number back into AlyaNum.
function AlyaNum.lbdecode(int: number): AlyaNum
	if int == 0 then
		return ZERO
	end
	local sign = if int > 0 then 1 else -1
	int = if int > 0 then int else -int

	local mode = math.floor(int / 1e16)
	if mode == 0 then
		return fix({
			sign = sign,
			multiplicand = math.pow(10, int / 6.26775e14) - 1,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode < 4 then
		return fix({
			sign = sign,
			multiplicand = math.pow(10, math.fmod(int, 1e16) / 6.26775e14) - 1,
			exponent = mode,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode == 4 then
		local remainder = math.fmod(int, 1e10)
		return fix({
			sign = sign,
			multiplicand = math.pow(10, remainder / 6.26775e8) - 1,
			exponent = math.floor((int - 4e16) / 1e10),
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode == 5 then
		local remainder = math.fmod(int, 1e16)
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		local arg1 = math.pow(10, math.fmod(arrows, 1) * 16)
		return fix({
			sign = sign,
			multiplicand = arg1,
			exponent = math.floor(arrows),
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode == 6 then
		local remainder = math.fmod(int, 1e16)
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		local arg1 = math.pow(10, math.fmod(arrows, 1) * 16)
		return fix({
			sign = sign,
			multiplicand = arg1,
			exponent = math.floor(arrows),
			tetrate = 1,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode == 7 then
		local remainder = math.fmod(int, 1e16)
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		local arg1 = math.pow(10, math.fmod(arrows, 1) * 16)
		return fix({
			sign = sign,
			multiplicand = arg1,
			exponent = math.floor(arrows),
			tetrate = 2,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode == 8 then
		local arg3 = math.floor((int - 8e16) / 1e10)
		local remainder = math.fmod(int, 1e10) * 1e6
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		local arg1 = math.pow(10, math.fmod(arrows, 1) * 16)
		return fix({
			sign = sign,
			multiplicand = arg1,
			exponent = math.floor(arrows),
			tetrate = math.floor(arg3),
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
	elseif mode >= 9 and mode <= 12 then
		local remainder = math.fmod(int, 1e16)
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		if math.abs(arrows - math.round(arrows)) < 1e-12 * math.max(1, arrows) then
			arrows = math.round(arrows)
		end
		local main = math.floor(arrows)
		local sub =
			math.min(FLOAT64_SAFE_LIMIT - 1, math.max(0, math.round(math.pow(10, math.fmod(arrows, 1) * 16) - 1)))
		if mode == 9 then
			return fix({
				sign = sign,
				multiplicand = 1,
				exponent = sub,
				tetrate = main,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
		elseif mode == 10 then
			return fix({
				sign = sign,
				multiplicand = 10,
				exponent = 0,
				tetrate = sub,
				pentate = main,
				hexate = 0,
				heptate = 0,
			})
		elseif mode == 11 then
			return fix({
				sign = sign,
				multiplicand = 10,
				exponent = 0,
				tetrate = 0,
				pentate = sub,
				hexate = main,
				heptate = 0,
			})
		else
			return fix({
				sign = sign,
				multiplicand = 10,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = sub,
				heptate = main,
			})
		end
	else
		local zeros = mode - 10
		local remainder = math.fmod(int, 1e16)
		local arrows = math.pow(10, remainder / 6.26775e14) - 1
		local arg1 = math.pow(FLOAT64_SAFE_LIMIT, math.fmod(arrows, 1))
		local xd = { 10, 0 }
		for _ = 1, zeros do
			table.insert(xd, 0)
		end
		table.insert(xd, math.floor(arg1))
		table.insert(xd, math.floor(arrows))
		if xd[zeros + 4] == 0 then
			table.remove(xd)
		end
		return AlyaNum.fromOmega({ sign, xd }) -- lol
	end
end

function AlyaNum.fromScientific(str: string): AlyaNum
	local parsed = tonumber(str)
	if parsed ~= nil and parsed > -FLOAT64_LIMIT and parsed < FLOAT64_LIMIT then
		return fromFiniteNumber(parsed)
	end
	local ePos = string.find(str, "[eE]")
	if ePos == nil then
		return newNumber(tonumber(str) or 0)
	end
	local mantissa = tonumber(string.sub(str, 1, ePos - 1)) or 0
	if mantissa == 0 then
		return ZERO
	end
	local exponent = tonumber(string.sub(str, ePos + 1)) or 0
	local sign = if mantissa > 0 then 1 else -1
	local absMantissa = if mantissa > 0 then mantissa else -mantissa
	return fromExp1(sign, math.log10(absMantissa) + exponent)
end

function AlyaNum.changeSuffixes(newSuffixes: typeof(suffixes))
	suffixes = newSuffixes
end

function AlyaNum.changeDecimalPoints(decimalPoints: number)
	DECIMAL_POINTS = decimalPoints
	DP_OFFSET = math.pow(10, DECIMAL_POINTS)
end

function AlyaNum.changeDefaultAbbreviation(mode: "suffix" | "scientific")
	DEFAULT_ABBREVIATION = mode
end

-- exports

--- Fix the AlyaNum object to ensure it is a valid AlyaNum.
--- You shouldn't need to use this function.
AlyaNum.fix = fix

--- Adds the specified number to this AlyaNum and returns the result as a new AlyaNum.
--- @param number The number to add (can be AlyaNum, BaseAlyaNum, or primitive number).
AlyaNum.add = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			local sum = self + number
			if sum > -FLOAT64_LIMIT and sum < FLOAT64_LIMIT then
				return fromFiniteNumber(sum)
			end
			return add(newNumber(self), newNumber(number))
		end
		return addNumber(number :: AlyaNum, self)
	elseif type(number) == "number" then
		return addNumber(self, number)
	end
	local rhs = number :: AlyaNum
	return addSigned(self, rhs, rhs.sign)
end

--- Subtracts the specified number from this AlyaNum and returns the result as a new AlyaNum.
--- @param number The number to subtract.
AlyaNum.sub = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			local diff = self - number
			if diff > -FLOAT64_LIMIT and diff < FLOAT64_LIMIT then
				return fromFiniteNumber(diff)
			end
			return subtract(newNumber(self), newNumber(number))
		end
		return subtract(newNumber(self), number :: AlyaNum)
	elseif type(number) == "number" then
		return addNumber(self, -number)
	end
	local rhs = number :: AlyaNum
	return addSigned(self, rhs, -rhs.sign)
end

--- Multiplies this AlyaNum by the specified number and returns the result as a new AlyaNum.
--- @param number The number to multiply by.
AlyaNum.mul = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			local product = self * number
			if product > -FLOAT64_LIMIT and product < FLOAT64_LIMIT then
				return fromFiniteNumber(product)
			end
			return mul(newNumber(self), newNumber(number))
		end
		return mulNumber(number :: AlyaNum, self)
	elseif type(number) == "number" then
		return mulNumber(self, number)
	end
	return mul(self, number :: AlyaNum)
end

--- Divides this AlyaNum by the specified number and returns the result as a new AlyaNum.
--- @param number The number to divide by.
AlyaNum.div = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			if not (self > -HUGE and self < HUGE) then
				newNumber(self)
			end
			if not (number > -HUGE and number < HUGE) then
				newNumber(number)
			end
			if number == 0 then
				return ZERO
			end
			local quotient = self / number
			if quotient > -FLOAT64_LIMIT and quotient < FLOAT64_LIMIT then
				return fromFiniteNumber(quotient)
			end
			return div(fromFiniteNumber(self), fromFiniteNumber(number))
		end
		return div(newNumber(self), number :: AlyaNum)
	elseif type(number) == "number" then
		return divNumber(self, number)
	end
	return div(self, number :: AlyaNum)
end

--- Raises this AlyaNum to the power of the specified number and returns the result as a new AlyaNum.
--- @param number The exponent value.
AlyaNum.pow = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		return pow(newNumber(self), if type(number) == "number" then newNumber(number) else number :: AlyaNum)
	elseif type(number) == "number" then
		return powNumber(self, number)
	end
	return pow(self, number :: AlyaNum)
end

--- Returns the remainder after dividing this AlyaNum by the specified number.
--- @param number The divisor.
AlyaNum.mod = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		return mod(newNumber(self), if type(number) == "number" then newNumber(number) else number :: AlyaNum)
	elseif type(number) == "number" then
		return modNumber(self, number)
	end
	return mod(self, number :: AlyaNum)
end

--- Calculates the nth root of this AlyaNum, where n is the specified number.
--- @param number The degree of the root.
AlyaNum.root = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		return root(newNumber(self), if type(number) == "number" then newNumber(number) else number :: AlyaNum)
	elseif type(number) == "number" then
		return rootNumber(self, number)
	end
	return root(self, number :: AlyaNum)
end

--- Calculates the square root of this AlyaNum.
AlyaNum.sqrt = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		if self <= 0 then
			return ZERO
		end
		return fromFiniteNumber(math.sqrt(self))
	end
	return sqrt(self :: AlyaNum)
end

--- Calculates the cube root of this AlyaNum.
AlyaNum.cbrt = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		if self == 0 then
			return ZERO
		end
		local sign = if self > 0 then 1 else -1
		local absVal = if self > 0 then self else -self
		return fromFiniteNumber(sign * cbrtFloat(absVal))
	end
	return cbrt(self :: AlyaNum)
end

--- Returns e raised to the power of this AlyaNum.
AlyaNum.exp = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		if self == 0 then
			return ONE
		elseif self < 0 then
			if self < -746 then
				return ZERO
			end
			return fromFiniteNumber(math.exp(self))
		elseif self <= 709 then
			local v = math.exp(self)
			if v < FLOAT64_LIMIT then
				return fromFiniteNumber(v)
			end
		end
		if self < FLOAT64_SAFE_LIMIT then
			return fromExp1(1, self * LOG10_E_NUM)
		end
		return exp(fromFiniteNumber(self))
	end
	return exp(self :: AlyaNum)
end

--- Checks if this AlyaNum is exactly equal to the specified number.
--- @param number The number to compare against.
AlyaNum.equals = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return self == number
		end
		return equalsWithNumber(number :: AlyaNum, self)
	elseif type(number) == "number" then
		return equalsWithNumber(self, number)
	end
	return equals(self, number :: AlyaNum)
end

--- Checks if this AlyaNum is approximately equal to the specified number.
--- @param number The number to compare against.
--- @param relativeTolerance Maximum relative difference. Defaults to 1e-9.
--- @param absoluteTolerance Maximum absolute difference. Defaults to 0.
AlyaNum.isCloseTo = function(self: AlyaNum, number: Number, relativeTolerance: number?, absoluteTolerance: Number?)
	local left = if type(self) == "number" then newNumber(self) else self
	local right = if type(number) == "number" then newNumber(number) else number :: AlyaNum
	return isCloseTo(left, right, relativeTolerance, absoluteTolerance)
end

--- Checks if this AlyaNum is less than the specified number.
--- @param number The number to compare against.
AlyaNum.lessThan = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return self < number
		end
		return compareWithNumber(number :: AlyaNum, self) == 1
	elseif type(number) == "number" then
		return compareWithNumber(self, number) == -1
	end
	return compare(self, number :: AlyaNum) == -1
end

--- Checks if this AlyaNum is less than or equal to the specified number.
--- @param number The number to compare against.
AlyaNum.lessEquals = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return self <= number
		end
		return compareWithNumber(number :: AlyaNum, self) >= 0
	elseif type(number) == "number" then
		return compareWithNumber(self, number) <= 0
	end
	return compare(self, number :: AlyaNum) <= 0
end

--- Checks if this AlyaNum is greater than the specified number.
--- @param number The number to compare against.
AlyaNum.moreThan = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return self > number
		end
		return compareWithNumber(number :: AlyaNum, self) == -1
	elseif type(number) == "number" then
		return compareWithNumber(self, number) == 1
	end
	return compare(self, number :: AlyaNum) == 1
end

--- Checks if this AlyaNum is greater than or equal to the specified number.
--- @param number The number to compare against.
AlyaNum.moreEquals = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return self >= number
		end
		return compareWithNumber(number :: AlyaNum, self) <= 0
	elseif type(number) == "number" then
		return compareWithNumber(self, number) >= 0
	end
	return compare(self, number :: AlyaNum) >= 0
end

--- Compares two numbers.
--- @param number The number to compare against.
AlyaNum.compare = function(self: AlyaNum, number: Number)
	if type(self) == "number" then
		if type(number) == "number" then
			return if self > number then 1 elseif self < number then -1 else 0
		end
		return -compareWithNumber(number :: AlyaNum, self)
	elseif type(number) == "number" then
		return compareWithNumber(self, number)
	end
	return compare(self, number :: AlyaNum)
end

--- Get the absolute value of the AlyaNum.
AlyaNum.abs = function(self: AlyaNum)
	if type(self) == "number" then
		return newNumber(math.abs(self))
	end
	return abs(self)
end

--- Get the logarithm of the AlyaNum object with a base of 10.
AlyaNum.log10 = function(self: AlyaNum)
	if type(self) == "number" then
		return log10(newNumber(self))
	end
	return log10(self)
end

--- Get the natural logarithm (base e) of the AlyaNum object.
AlyaNum.ln = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		if self <= 0 or self == 1 then
			return ZERO
		end
		return fromFiniteNumber(math.log(self))
	end
	return ln(self :: AlyaNum)
end

--- Get the logarithm of the AlyaNum object with a base of 2.
AlyaNum.log2 = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		if self <= 0 or self == 1 then
			return ZERO
		end
		return fromFiniteNumber(math.log(self, 2))
	end
	return log2(self :: AlyaNum)
end

--- Get the logarithm of the AlyaNum object with the specified number base.
--- @param number Base of the logarithm
AlyaNum.log = function(self: Number, number: Number)
	if type(self) == "number" then
		local left = newNumber(self)
		if type(number) == "number" then
			return logNumber(left, number)
		end
		return log(left, number :: AlyaNum)
	elseif type(number) == "number" then
		if number == 10 then
			return log10(self :: AlyaNum)
		end
		return logNumber(self :: AlyaNum, number)
	end
	return log(self :: AlyaNum, number :: AlyaNum)
end

--- Rounds down the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
AlyaNum.floor = function(self: AlyaNum)
	if type(self) == "number" then
		return newNumber(math.floor(self))
	end
	return floor(self)
end

--- Rounds the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
AlyaNum.round = function(self: AlyaNum)
	if type(self) == "number" then
		return newNumber(math.floor(self + 0.5))
	end
	return round(self)
end

--- Rounds up the AlyaNum to the nearest integer.
--- This operation is unsafe for numbers beyond 2^1024.
AlyaNum.ceil = function(self: AlyaNum)
	if type(self) == "number" then
		return newNumber(math.ceil(self))
	end
	return ceil(self)
end

--- Truncates the AlyaNum toward zero, dropping any fractional part.
--- This operation is unsafe for numbers beyond 2^1024.
AlyaNum.trunc = function(self: Number)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		local t = if self >= 0 then math.floor(self) else math.ceil(self)
		if t == 0 then
			return ZERO
		end
		return fromFiniteNumber(t)
	end
	return trunc(self :: AlyaNum)
end

--- Clamps this AlyaNum to the inclusive range [min, max].
AlyaNum.clamp = function(self: Number, lower: Number, upper: Number)
	return clamp(AlyaNum.new(self), AlyaNum.new(lower), AlyaNum.new(upper))
end

--- Linearly interpolates from this AlyaNum to target by alpha.
AlyaNum.lerp = function(self: Number, target: Number, alpha: Number)
	return lerp(AlyaNum.new(self), AlyaNum.new(target), AlyaNum.new(alpha))
end

--- Returns a uniformly distributed random AlyaNum in the range [min, max).
--- With one argument, returns a value in the range [0, max). With no arguments,
--- returns a value in the range [0, 1).
AlyaNum.random = function(minimum: Number?, maximum: Number?)
	return random(minimum, maximum)
end

--- Returns if the AlyaNum is an integer.
--- This operation is unsafe for numbers beyond 2^1024.
AlyaNum.isInteger = function(self: AlyaNum)
	if type(self) == "number" then
		return math.fmod(self, 1) == 0
	end
	return isInteger(self)
end

--- Returns the factorial of a non-negative integer AlyaNum.
AlyaNum.factorial = function(self: AlyaNum)
	if type(self) == "number" then
		return factorial(newNumber(self))
	end
	return factorial(self)
end

--- Returns 1/AlyaNum.
AlyaNum.reciprocal = function(self: AlyaNum)
	if type(self) == "number" then
		return reciprocal(newNumber(self))
	end
	return reciprocal(self)
end

--- Returns the value of the AlyaNum after going through the Lambert W function.
--- This is a fairly expensive operation.
AlyaNum.lambertw = function(self: AlyaNum)
	if type(self) == "number" then
		if not (self > -HUGE and self < HUGE) then
			newNumber(self)
		end
		return fromFiniteNumber(f_lambertw(self))
	end
	return lambertw(self)
end

--- Returns the super-logarithm of the AlyaNum with the specified base.
--- @param number Base of the logarithm
AlyaNum.slog = function(self: AlyaNum, number: Number)
	local left = if type(self) == "number" then newNumber(self) else self
	if type(number) == "number" then
		return slogNumber(left, number)
	end
	return slog(left, number :: AlyaNum)
end

--- Returns x^^^y, where ^^^ = pentation, and pentation is repeated tetration.
--- @param number Height of the tetration tower.
AlyaNum.pentlog = function(self: AlyaNum, number: Number)
	return pentlog(AlyaNum.new(self), AlyaNum.new(number))
end

--- Returns x^^^^y, where ^^^^ = hexation, and hexation is repeated pentation.
--- @param number Height of the pentation tower.
AlyaNum.hextlog = function(self: AlyaNum, number: Number)
	return hextlog(AlyaNum.new(self), AlyaNum.new(number))
end

--- Returns x^^y, where ^^ = tetration, and tetration is repeated exponentiation.
--- @param number Height of the power tower.
AlyaNum.tet = function(self: AlyaNum, number: Number)
	local left = if type(self) == "number" then newNumber(self) else self
	if type(number) == "number" then
		return tetrateNumber(left, number)
	end
	return tetrate(left, number :: AlyaNum)
end

--- Returns x^^^y, where ^^^ = pentation, and pentation is repeated tetration.
--- @param number Height of the tetration tower.
AlyaNum.pent = function(self: AlyaNum, number: Number)
	local left = if type(self) == "number" then newNumber(self) else self
	if type(number) == "number" then
		return pentateNumber(left, number)
	end
	return pentate(left, number :: AlyaNum)
end

--- Returns x^^^^y, where ^^^^ = hexation, and hexation is repeated pentation.
--- @param number Height of the pentation tower.
AlyaNum.hext = function(self: AlyaNum, number: Number)
	return hexate(AlyaNum.new(self), AlyaNum.new(number))
end

--- Flips the sign of the AlyaNum object. Equivalent to multiplying by -1.
AlyaNum.unary = function(self: AlyaNum)
	if type(self) == "number" then
		return newNumber(-self)
	end
	return unary(self)
end

--- Returns the minimum value of two AlyaNum objects.
--- @param number The number to compare against.
AlyaNum.min = function(self: Number, number: Number)
	return min(AlyaNum.new(self), AlyaNum.new(number))
end

--- Returns the maximum value of two AlyaNum objects.
--- @param number The number to compare against.
AlyaNum.max = function(self: Number, number: Number)
	return max(AlyaNum.new(self), AlyaNum.new(number))
end

--- Returns the minimum and maximum value of two AlyaNum objects.
--- @param number The number to compare against.
AlyaNum.minmax = function(self: Number, number: Number)
	return minmax(AlyaNum.new(self), AlyaNum.new(number))
end

--- Converts the AlyaNum object into a displayable string.
AlyaNum.toString = function(self: Number)
	if type(self) == "number" then
		return toString(newNumber(self))
	end
	return toString(self :: AlyaNum)
end

--- Converts the AlyaNum into a string with a number and suffix.
AlyaNum.toSerika = function(self: Number)
	if type(self) == "number" then
		return toSerika(newNumber(self))
	end
	return toSerika(self :: AlyaNum)
end

--- Reverts the AlyaNum back to a primitive number.
--- For numbers beyond 2^1024, this will return math.huge.
AlyaNum.toNumber = function(self: Number)
	if type(self) == "number" then
		return self
	end
	return toNumber(self :: AlyaNum)
end

--- Converts the AlyaNum into a string with a number and suffix.
AlyaNum.toSuffix = function(self: Number)
	if type(self) == "number" then
		return toSuffix(newNumber(self))
	end
	return toSuffix(self :: AlyaNum)
end

--- Converts the AlyaNum object into a string in scientific notation format.
AlyaNum.toScientific = function(self: Number)
	if type(self) == "number" then
		return toScientific(newNumber(self))
	end
	return toScientific(self :: AlyaNum)
end

--- Converts the AlyaNum into a string in an E chain.
AlyaNum.toEChain = function(self: Number)
	if type(self) == "number" then
		return toEChain(newNumber(self))
	end
	return toEChain(self :: AlyaNum)
end

--- Converts the AlyaNum into a `format E(y)x`.
AlyaNum.toEnt = function(self: Number)
	if type(self) == "number" then
		return toEnt(newNumber(self))
	end
	return toEnt(self :: AlyaNum)
end

--- Converts the AlyaNum into Hyper-E notation, `Ex#a#b#c#d#e`.
AlyaNum.toHyperE = function(self: Number)
	if type(self) == "number" then
		return toHyperE(newNumber(self))
	end
	return toHyperE(self :: AlyaNum)
end

local function addMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return addNumber(number, self)
	elseif type(number) == "number" then
		return addNumber(self, number)
	end
	return addSigned(self, number, number.sign)
end

local function subMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return subtract(newNumber(self), number)
	elseif type(number) == "number" then
		return addNumber(self, -number)
	end
	return addSigned(self, number, -number.sign)
end

local function mulMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return mulNumber(number, self)
	elseif type(number) == "number" then
		return mulNumber(self, number)
	end
	return mul(self, number)
end

local function divMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return div(newNumber(self), number)
	elseif type(number) == "number" then
		return divNumber(self, number)
	end
	return div(self, number)
end

local function powMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return pow(newNumber(self), number)
	elseif type(number) == "number" then
		return powNumber(self, number)
	end
	return pow(self, number)
end

local function modMetamethod(self: any, number: any): AlyaNum
	if type(self) == "number" then
		return mod(newNumber(self), number)
	elseif type(number) == "number" then
		return modNumber(self, number)
	end
	return mod(self, number)
end

local function lessThanMetamethod(self: any, number: any): boolean
	if type(self) == "number" then
		return compareWithNumber(number, self) == 1
	elseif type(number) == "number" then
		return compareWithNumber(self, number) == -1
	end
	local selfSign = self.sign
	local numSign = number.sign
	if selfSign ~= numSign then
		return selfSign < numSign
	end
	if selfSign == 0 then
		return false
	end
	if self.heptate ~= number.heptate then
		return if selfSign == 1 then self.heptate < number.heptate else self.heptate > number.heptate
	elseif self.hexate ~= number.hexate then
		return if selfSign == 1 then self.hexate < number.hexate else self.hexate > number.hexate
	elseif self.pentate ~= number.pentate then
		return if selfSign == 1 then self.pentate < number.pentate else self.pentate > number.pentate
	elseif self.tetrate ~= number.tetrate then
		return if selfSign == 1 then self.tetrate < number.tetrate else self.tetrate > number.tetrate
	end
	local se = self.exponent
	local ne = number.exponent
	if se ~= ne then
		return if selfSign == 1 then se < ne else se > ne
	end
	local sm = self.multiplicand
	local nm = number.multiplicand
	if sm ~= nm then
		return if selfSign == 1 then sm < nm else sm > nm
	end
	return false
end

local function lessEqualsMetamethod(self: any, number: any): boolean
	if type(self) == "number" then
		return compareWithNumber(number, self) >= 0
	elseif type(number) == "number" then
		return compareWithNumber(self, number) <= 0
	end
	local selfSign = self.sign
	local numSign = number.sign
	if selfSign ~= numSign then
		return selfSign < numSign
	end
	if selfSign == 0 then
		return true
	end
	if self.heptate ~= number.heptate then
		return if selfSign == 1 then self.heptate < number.heptate else self.heptate > number.heptate
	elseif self.hexate ~= number.hexate then
		return if selfSign == 1 then self.hexate < number.hexate else self.hexate > number.hexate
	elseif self.pentate ~= number.pentate then
		return if selfSign == 1 then self.pentate < number.pentate else self.pentate > number.pentate
	elseif self.tetrate ~= number.tetrate then
		return if selfSign == 1 then self.tetrate < number.tetrate else self.tetrate > number.tetrate
	end
	local se = self.exponent
	local ne = number.exponent
	if se ~= ne then
		return if selfSign == 1 then se < ne else se > ne
	end
	local sm = self.multiplicand
	local nm = number.multiplicand
	if sm ~= nm then
		return if selfSign == 1 then sm < nm else sm > nm
	end
	return true
end

--- Alias for AlyaNum.equals. Checks if two AlyaNum objects are equal.
AlyaNum.eq = AlyaNum.equals

--- Alias for AlyaNum.lessThan. Checks if this AlyaNum is less than another.
AlyaNum.lt = AlyaNum.lessThan

--- Alias for AlyaNum.lessEquals. Checks if this AlyaNum is less than or equal to another.
AlyaNum.le = AlyaNum.lessEquals

--- Alias for AlyaNum.moreThan. Checks if this AlyaNum is greater than another.
AlyaNum.mt = AlyaNum.moreThan

--- Alias for AlyaNum.moreEquals. Checks if this AlyaNum is greater than or equal to another.
AlyaNum.me = AlyaNum.moreEquals

--- Alias for AlyaNum.unary. Flips the sign of the AlyaNum object.
AlyaNum.unm = AlyaNum.unary

--- Alias for AlyaNum.reciprocal. Returns 1/AlyaNum.
AlyaNum.recip = AlyaNum.reciprocal

--- Alias for AlyaNum.toNumber. Reverts the AlyaNum back to a primitive number.
AlyaNum.revert = AlyaNum.toNumber

--- Alias for AlyaNum.lbencode. Converts AlyaNum to a single primitive number for leaderboards.
AlyaNum.toSingle = AlyaNum.lbencode

--- Alias for AlyaNum.lbdecode. Converts a single primitive number back into AlyaNum.
AlyaNum.fromSingle = AlyaNum.lbdecode

--- Metamethod for addition.
AlyaNum.__add = addMetamethod

--- Metamethod for subtraction.
AlyaNum.__sub = subMetamethod

--- Metamethod for multiplication.
AlyaNum.__mul = mulMetamethod

--- Metamethod for division.
AlyaNum.__div = divMetamethod

--- Metamethod for exponentiation.
AlyaNum.__pow = powMetamethod

--- Metamethod for modulo.
AlyaNum.__mod = modMetamethod

--- Metamethod for equality.
AlyaNum.__eq = equals

--- Metamethod for less than.
AlyaNum.__lt = lessThanMetamethod

--- Metamethod for less than or equal.
AlyaNum.__le = lessEqualsMetamethod

--- Metamethod for unary minus.
AlyaNum.__unm = unary

--- Metamethod for converting AlyaNum to string.
AlyaNum.__tostring = toString

--- Metamethod for concatenating AlyaNum with another value.
AlyaNum.__concat = function(self: any, value: any): string
	local left = if type(self) == "table" then toString(self) else tostring(self)
	local right = if type(value) == "table" then toString(value) else tostring(value)
	return left .. right
end

-- fun little things

--- A googol, 10^100.
AlyaNum.GOOGOL = AlyaNum.new(1e100)

--- A googolplex, 10^(10^100).
AlyaNum.GOOGOLPLEX = AlyaNum.new(10):pow(AlyaNum.GOOGOL)

--- A googolplexplex, 10^(10^(10^100)).
AlyaNum.GOOGOLPLEXPLEX = AlyaNum.new(10):pow(AlyaNum.GOOGOLPLEX)

--- Tritri, 3^^^3.
AlyaNum.TRITRI = AlyaNum.new({
	sign = 1,
	multiplicand = 3638334640023.778,
	exponent = 7625597484984,
	tetrate = 0,
	pentate = 0,
	hexate = 0,
	heptate = 0,
})

--- Tritet, 4^^^^4.
AlyaNum.TRITET = AlyaNum.new({
	sign = 1,
	multiplicand = 153.906997547968,
	exponent = 2,
	tetrate = 2,
	pentate = 2,
	hexate = 0,
	heptate = 0,
})

--- The first term of Graham's number, 3^^^^3.
AlyaNum.GRAHAM1 = AlyaNum.new({
	sign = 1,
	multiplicand = 3638334640023.778,
	exponent = 7625597484984,
	tetrate = 0,
	pentate = 1,
	hexate = 0,
	heptate = 0,
})

export type AlyaNum = setmetatable<BaseAlyaNum, typeof(AlyaNum)>

return AlyaNum
