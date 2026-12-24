local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("regressions", function()
	test("pow and root of -1 do not mutate cached ONE", function()
		expect(AlyaNum.new(-1):pow(3)):toEqual(AlyaNum.new(-1))
		expect(AlyaNum.new(5):pow(0)):toEqual(AlyaNum.new(1))
		expect(AlyaNum.new(0):factorial()):toEqual(AlyaNum.new(1))

		expect(AlyaNum.new(-1):root(3)):toEqual(AlyaNum.new(-1))
		expect(AlyaNum.new(5):pow(0)):toEqual(AlyaNum.new(1))
		expect(AlyaNum.new(2):reciprocal():toNumber()):toBeCloseTo(0.5, 9)
	end)

	test("mod on large values does not mutate self or double negate", function()
		local huge = AlyaNum.fromScientific("1e400")
		local remainder = huge:mod(1)
		expect(remainder):toEqual(AlyaNum.new(0))
		expect(huge.sign):toBe(1)
		expect(huge):toEqual(AlyaNum.fromScientific("1e400"))

		local tower = AlyaNum.fromString("eee100")
		expect(tower:mod(2)):toEqual(AlyaNum.new(0))
		expect(tower.sign):toBe(1)
	end)

	test("hyperoperations do not mutate large base or height operands", function()
		local largeBase = AlyaNum.new({
			sign = 1,
			multiplicand = 16,
			exponent = 2,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		local tetResult = largeBase:tet(5)
		expect(largeBase.exponent):toBe(2)
		expect(tetResult.exponent):toBeGreaterThan(2)

		local hugeHeight = AlyaNum.new(1e20)
		local highTet = AlyaNum.new(10):tet(hugeHeight)
		expect(hugeHeight.tetrate):toBe(0)
		expect(highTet.tetrate):toBe(1)

		local pentBase = AlyaNum.new({
			sign = 1,
			multiplicand = 16,
			exponent = 2,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		pentBase:pent(3)
		expect(pentBase.tetrate):toBe(0)
		expect(pentBase.exponent):toBe(2)

		local hextHeight = AlyaNum.new(1e20)
		local highHext = AlyaNum.new(10):hext(hextHeight)
		expect(hextHeight.hexate):toBe(0)
		expect(highHext.hexate):toBe(1)
	end)

	test("abs and unary preserve normalized zero", function()
		local zero = AlyaNum.new(0)
		local absZero = zero:abs()
		local negZero = zero:unary()

		expect(absZero.sign):toBe(0)
		expect(absZero):toEqual(zero)
		expect(absZero:moreThan(zero)):toBe(false)
		expect(absZero:toString()):toBe("0")

		expect(negZero.sign):toBe(0)
		expect(negZero):toEqual(zero)
	end)

	test("log10 normalizes values between zero and one", function()
		local value = AlyaNum.new(0.1):log10()
		expect(value.sign):toBe(-1)
		expect(value.multiplicand):toBeCloseTo(1, 9)
		expect(value:lt(0)):toBe(true)
		expect(value:toString()):toBe("-1")

		local huge = AlyaNum.fromString("ee20")
		local tiny = AlyaNum.new(1e-300)
		local product = huge:mul(tiny)
		local quotient = huge:div(tiny)
		expect(product.multiplicand == product.multiplicand):toBe(true)
		expect(quotient.multiplicand == quotient.multiplicand):toBe(true)
	end)

	test("fromOnoe and fix handle negative exponents without flipping sign", function()
		expect(AlyaNum.fromOnoe({ mantissa = 5, exponent = -3 }):toNumber()):toBeCloseTo(0.005, 9)
		expect(AlyaNum.fromOnoe({ mantissa = -5, exponent = -3 }):toNumber()):toBeCloseTo(-0.005, 9)
		expect(AlyaNum.fromOnoe({ mantissa = 1, exponent = -400 })):toEqual(AlyaNum.new(0))
	end)

	test("fromString handles small scientific mantissas and double-e suffixes", function()
		expect(AlyaNum.fromString("0.5e0"):toNumber()):toBeCloseTo(0.5, 9)
		expect(AlyaNum.fromString("-0.5e0"):toNumber()):toBeCloseTo(-0.5, 9)
		expect(AlyaNum.fromString("0.001e2"):toNumber()):toBeCloseTo(0.1, 9)

		local deCe = AlyaNum.fromString("1DeCe")
		expect(deCe.sign):toBe(1)
		expect(deCe.exponent):toBe(1)
		expect(deCe.multiplicand):toBeCloseTo(333, 9)

		local deDce = AlyaNum.fromString("2.5DeDce")
		expect(deDce.sign):toBe(1)
		expect(deDce.exponent):toBe(1)
		expect(deDce.multiplicand):toBeCloseTo(633 + math.log10(2.5), 9)
	end)

	test("div handles huge divisors and quotients spanning float64 limits", function()
		local massive = AlyaNum.fromString("eee100")
		expect(AlyaNum.new(1):div(massive)):toEqual(AlyaNum.new(0))
		expect(AlyaNum.fromString("eee50"):div(massive)):toEqual(AlyaNum.new(0))

		local quotient = AlyaNum.fromScientific("1e200"):div(AlyaNum.fromScientific("1e400"))
		expect(quotient:toNumber() / 1e-200):toBeCloseTo(1, 9)
	end)

	test("add preserves precision when subtracting close large exponents", function()
		local a = AlyaNum.new({
			sign = 1,
			multiplicand = 400,
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		local b = AlyaNum.new({
			sign = -1,
			multiplicand = 400 - 1e-10,
			exponent = 1,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		local diff = a:add(b)
		local exactDiff = a.multiplicand - b.multiplicand
		local delta = exactDiff * math.log(10)
		local expectedLog = b.multiplicand + math.log10(delta * (1 + delta / 2))
		expect(diff.sign):toBe(1)
		expect(diff.exponent):toBe(1)
		expect(diff.multiplicand):toBeCloseTo(expectedLog, 12)
	end)

	test("lambertw handles values beyond float64 and out-of-domain negatives", function()
		local w = AlyaNum.fromScientific("1e400"):lambertw()
		local ln400 = 400 * math.log(10)
		local expected = ln400 - math.log(ln400) + math.log(ln400) / ln400
		expect(w:toNumber()):toBeCloseTo(expected, 4)

		local outOfDomain = AlyaNum.new(-1):lambertw()
		expect(outOfDomain):toEqual(AlyaNum.new(0))
	end)

	test("new rejects NaN", function()
		local ok = pcall(AlyaNum.new, 0 / 0)
		expect(ok):toBe(false)
	end)

	test("toSerika handles subnormal numbers without producing infinity", function()
		local mantissa, exponent = AlyaNum.new(5e-324):toSerika()
		expect(mantissa < math.huge and mantissa > 0):toBe(true)
		expect(exponent):toBe(-324)
	end)

	test("toSuffix rolls over rounded 1000 values to the next suffix", function()
		expect(AlyaNum.new(999999):toSuffix()):toBe("1M")
		expect(AlyaNum.new(-999999):toSuffix()):toBe("-1M")
		expect(AlyaNum.new(999999999):toSuffix()):toBe("1B")
	end)

	test("lbdecode preserves hexate and heptate modes and coordinates", function()
		local hexOnly = AlyaNum.new({
			sign = 1,
			multiplicand = 10,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 5,
			heptate = 0,
		})
		local hexDecoded = AlyaNum.lbdecode(hexOnly:lbencode())
		expect(hexDecoded.hexate):toBe(5)
		expect(hexDecoded.pentate):toBe(0)
		expect(hexDecoded.heptate):toBe(0)

		local hexWithPent = AlyaNum.new({
			sign = 1,
			multiplicand = 10,
			exponent = 0,
			tetrate = 0,
			pentate = 100,
			hexate = 5,
			heptate = 0,
		})
		local hexPentDecoded = AlyaNum.lbdecode(hexWithPent:lbencode())
		expect(hexPentDecoded.hexate):toBe(5)
		expect(hexPentDecoded.pentate):toBe(100)

		local heptWithHex = AlyaNum.new({
			sign = 1,
			multiplicand = 10,
			exponent = 0,
			tetrate = 0,
			pentate = 0,
			hexate = 10,
			heptate = 5,
		})
		local heptDecoded = AlyaNum.lbdecode(heptWithHex:lbencode())
		expect(heptDecoded.heptate):toBe(5)
		expect(heptDecoded.hexate):toBe(10)
	end)

	test("static helpers coerce primitive self arguments", function()
		expect(AlyaNum.log(100, 10)):toEqual(AlyaNum.new(2))
		expect(AlyaNum.min(3, 5)):toEqual(AlyaNum.new(3))
		expect(AlyaNum.max(3, 5)):toEqual(AlyaNum.new(5))
		local low, high = AlyaNum.minmax(5, 3)
		expect(low):toEqual(AlyaNum.new(3))
		expect(high):toEqual(AlyaNum.new(5))
		expect(AlyaNum.revert(5)):toBe(5)
	end)

	test("toEnt and toHyperE preserve tower heights and hyperoperation slots", function()
		local tower = AlyaNum.new({
			sign = 1,
			multiplicand = 2,
			exponent = 3,
			tetrate = 0,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		expect(tower:toEnt()):toBe("E(3)2")
		expect(tower:unary():toEnt()):toBe("-E(3)2")
		expect(AlyaNum.new(0):toEnt()):toBe("0")

		local promotedTower = AlyaNum.new({
			sign = 1,
			multiplicand = 16,
			exponent = 1,
			tetrate = 1,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		expect(promotedTower:toEnt()):toBe("E(10Qd)1")

		local fractionalTower = AlyaNum.new({
			sign = 1,
			multiplicand = 2.5,
			exponent = 0,
			tetrate = 1,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		expect(fractionalTower:toEnt()):toBe("E(2)3.16")

		local tooBigForEnt = AlyaNum.new({
			sign = 1,
			multiplicand = 309,
			exponent = 1,
			tetrate = 1,
			pentate = 0,
			hexate = 0,
			heptate = 0,
		})
		expect(tooBigForEnt:toEnt()):toBe("E309#1#2")

		expect(AlyaNum.TRITRI:toEnt()):toBe("E(7.63T)3.64T")
		expect(AlyaNum.TRITRI:toHyperE()):toBe("E3.64T#7.63T")
		expect(AlyaNum.GRAHAM1:toHyperE()):toBe("E3.64T#7.63T#1#2")
		expect(AlyaNum.GRAHAM1:unary():toHyperE()):toBe("-E3.64T#7.63T#1#2")
		expect(AlyaNum.TRITET:toHyperE()):toBe("E153.91#2#3#3")
	end)

	test("static primitive arithmetic handles float64 overflow and rejects non-finite inputs", function()
		local sum = AlyaNum.add(1e308 :: any, 1e308)
		expect(sum.sign):toBe(1)
		expect(sum.exponent):toBe(1)
		expect(sum.multiplicand):toBeCloseTo(308 + math.log10(2), 9)

		local diff = AlyaNum.sub(1e308 :: any, -1e308)
		expect(diff.sign):toBe(1)
		expect(diff.exponent):toBe(1)
		expect(diff.multiplicand):toBeCloseTo(308 + math.log10(2), 9)

		local product = AlyaNum.mul(1e200 :: any, 1e200)
		expect(product.sign):toBe(1)
		expect(product.exponent):toBe(1)
		expect(product.multiplicand):toBeCloseTo(400, 9)

		local quotient = AlyaNum.div(1e308 :: any, 1e-308)
		expect(quotient.sign):toBe(1)
		expect(quotient.exponent):toBe(1)
		expect(quotient.multiplicand):toBeCloseTo(616, 9)

		local hugePow = AlyaNum.new(100):pow(1e308)
		expect(hugePow.sign):toBe(1)
		expect(hugePow.exponent):toBe(2)
		expect(hugePow.multiplicand):toBeCloseTo(308 + math.log10(2), 9)

		local tinyRoot = AlyaNum.new(10):root(1e-320)
		expect(tinyRoot.sign):toBe(1)
		expect(tinyRoot.exponent):toBe(2)
		expect(tinyRoot.multiplicand):toBeCloseTo(-math.log10(1e-320), 9)

		expect(pcall(AlyaNum.add, math.huge :: any, 1)):toBe(false)
		expect(pcall(AlyaNum.sub, 0 / 0 :: any, 1)):toBe(false)
		expect(pcall(AlyaNum.mul, 0 :: any, math.huge)):toBe(false)
		expect(pcall(AlyaNum.div, 5 :: any, math.huge)):toBe(false)
		expect(pcall(AlyaNum.div, math.huge :: any, 0)):toBe(false)
		expect(pcall(AlyaNum.lambertw, math.huge :: any)):toBe(false)
		expect(pcall(AlyaNum.lambertw, 0 / 0 :: any)):toBe(false)
	end)
end)
