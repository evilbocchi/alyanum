local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectClose = helpers.expectClose

describe("Special functions", function()
	describe("Factorial", function()
		test("factorial: handles exact small values and aliases", function()
			expect(AlyaNum.new(0):factorial()):toEqual(AlyaNum.new(1))
			expect(AlyaNum.new(5):factorial()):toEqual(AlyaNum.new(120))
		end)

		test("factorial: uses Stirling approximation beyond float64 factorials", function()
			local mantissa, exponent = AlyaNum.new(1000):factorial():toSerika()

			expect(mantissa):toBeCloseTo(4.0238726, 6)
			expect(exponent):toBe(2567)
		end)

		test("factorial: supports very large integer inputs", function()
			local result = AlyaNum.fromScientific("1e1000"):factorial()

			expect(result.sign):toBe(1)
			expect(result.exponent):toBe(2)
			expect(result.multiplicand):toBeGreaterThan(1000)
		end)

		test("factorial: rejects negative and fractional values", function()
			local negativeOk = pcall(function()
				return AlyaNum.new(-1):factorial()
			end)
			local fractionalOk = pcall(function()
				return AlyaNum.new(3.5):factorial()
			end)

			expect(negativeOk):toBe(false)
			expect(fractionalOk):toBe(false)
		end)

		test("factorial maps one to one", function()
			expect(AlyaNum.new(1):factorial()):toEqual(AlyaNum.new(1))
		end)

		test("factorial satisfies its recurrence", function()
			local value = AlyaNum.new(6)
			expect(value:factorial()):toEqual(value:mul(value:sub(1):factorial()))
		end)

		test("factorial is strictly increasing after one", function()
			expect(AlyaNum.new(7):factorial()):toBeGreaterThan(AlyaNum.new(6):factorial())
		end)

		test("factorial quotients recover their integer", function()
			expect(AlyaNum.new(10):factorial():div(AlyaNum.new(9):factorial())):toEqual(AlyaNum.new(10))
		end)

		test("factorial remains integral at ten", function()
			expect(AlyaNum.new(10):factorial():isInteger()):toBe(true)
		end)
	end)

	describe("Lambert W", function()
		test("lambertw: computes a valid negative-domain value", function()
			expect(AlyaNum.new(-0.1):lambertw():toNumber()):toBeCloseTo(-0.111832559, 8)
		end)

		test("Lambert W maps zero to zero", function()
			expect(AlyaNum.new(0):lambertw()):toEqual(AlyaNum.new(0))
		end)

		test("Lambert W at one has its principal value", function()
			expectClose(AlyaNum.new(1):lambertw(), 0.5671432904, 8)
		end)

		test("Lambert W satisfies its defining equation at ten", function()
			local value = AlyaNum.new(10)
			local result = value:lambertw()
			expectClose(result:mul(math.exp(result:toNumber())), 10, 8)
		end)

		test("Lambert W is increasing on positive inputs", function()
			expect(AlyaNum.new(1):lambertw()):toBeLessThan(AlyaNum.new(10):lambertw())
		end)
	end)
end)
