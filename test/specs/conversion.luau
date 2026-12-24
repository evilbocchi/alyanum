local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Conversion", function()
	describe("toNumber", function()
		test("toNumber preserves a positive decimal", function()
			expect(AlyaNum.new(123.75):toNumber()):toBe(123.75)
		end)

		test("toNumber preserves a negative decimal", function()
			expect(AlyaNum.new(-123.75):toNumber()):toBe(-123.75)
		end)

		test("toNumber preserves a very small value", function()
			expect(AlyaNum.new(1e-200):toNumber()):toBeCloseTo(1e-200, 9)
		end)

		test("toNumber reports negative overflow", function()
			expect(AlyaNum.fromScientific("-1e1000"):toNumber()):toBe(-math.huge)
		end)
	end)

	describe("toSerika", function()
		test("toSerika: returns mantissa and exponent pairs", function()
			local mantissa, exponent = AlyaNum.new(1234.5):toSerika()
			expect(mantissa):toBeCloseTo(1.2345, 9)
			expect(exponent):toBe(3)

			local zeroMantissa, zeroExponent = AlyaNum.new(0):toSerika()
			expect(zeroMantissa):toBe(0)
			expect(zeroExponent):toBe(0)

			local hugeMantissa, hugeExponent = AlyaNum.fromScientific("1e1000"):toSerika()
			expect(hugeMantissa):toBe(1)
			expect(hugeExponent):toBe(1000)
		end)

		test("toSerika reconstructs its source value", function()
			local value = AlyaNum.new(98765)
			local mantissa, exponent = value:toSerika()
			expect(mantissa * 10 ^ exponent):toBeCloseTo(value:toNumber(), 9)
		end)
	end)

	describe("Serialization", function()
		test("serialization: preserves negative signs", function()
			local negative = AlyaNum.new(-20)
			local mantissa, exponent = negative:toSerika()
			local single = negative:toSingle()
			local base = AlyaNum.new(-20):toBaseAlya()

			expect(mantissa):toBe(-2)
			expect(exponent):toBe(1)
			expect(base.sign):toBe(-1)
			expect(AlyaNum.fromSingle(single)):toEqual(negative)
		end)

		test("base serialization is an exact round trip", function()
			local value = AlyaNum.new(-987654)
			expect(AlyaNum.new(value:toBaseAlya())):toEqual(value)
		end)

		test("Omega serialization is an exact round trip", function()
			local value = AlyaNum.new(987654)
			local restored = AlyaNum.fromOmega({
				value.sign,
				{ value.multiplicand, value.exponent, value.tetrate, value.pentate, value.hexate, value.heptate },
			})
			expect(restored):toEqual(value)
		end)

		test("serialization: fixes and restores base values", function()
			local raw = {
				sign = 1,
				multiplicand = -2,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			}
			expect(AlyaNum.fix(raw):toNumber()):toBe(-2)

			local number = AlyaNum.new(42)
			local base = number:toBaseAlya()
			expect(getmetatable(base)):toBe(nil)
			expect(AlyaNum.new(base)):toEqual(AlyaNum.new(42))
		end)
	end)
end)
