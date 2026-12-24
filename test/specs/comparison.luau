local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Comparison", function()
	describe("Equality and ordering", function()
		test("comparison: orders negative, zero, and positive values", function()
			local negativeFive = AlyaNum.new(-5)
			local negativeThree = AlyaNum.new(-3)
			local zero = AlyaNum.new(0)

			expect(negativeFive:eq(-5)):toBe(true)
			expect(negativeFive:compare(negativeThree)):toBe(-1)
			expect(negativeThree:compare(negativeFive)):toBe(1)
			expect(negativeFive:lt(negativeThree)):toBe(true)
			expect(negativeFive:le(negativeThree)):toBe(true)
			expect(negativeThree:mt(negativeFive)):toBe(true)
			expect(negativeThree:me(negativeFive)):toBe(true)
			expect(negativeFive:lt(zero)):toBe(true)
			expect(zero:mt(negativeFive)):toBe(true)
		end)

		test("compare is reflexive", function()
			expect(AlyaNum.new(37):compare(37)):toBe(0)
		end)

		test("compare is antisymmetric", function()
			expect(AlyaNum.new(-4):compare(12)):toBe(-1)
			expect(AlyaNum.new(12):compare(-4)):toBe(1)
		end)

		test("comparison has a trichotomy for less values", function()
			local value = AlyaNum.new(4)
			expect(value:lt(9)):toBe(true)
			expect(value:equals(9)):toBe(false)
			expect(value:mt(9)):toBe(false)
		end)

		test("comparison has a trichotomy for equal values", function()
			local value = AlyaNum.new(9)
			expect(value:lt(9)):toBe(false)
			expect(value:equals(9)):toBe(true)
			expect(value:mt(9)):toBe(false)
		end)

		test("comparison has a trichotomy for greater values", function()
			local value = AlyaNum.new(12)
			expect(value:lt(9)):toBe(false)
			expect(value:equals(9)):toBe(false)
			expect(value:mt(9)):toBe(true)
		end)

		test("less-than is transitive", function()
			local a, b, c = AlyaNum.new(2), AlyaNum.new(5), AlyaNum.new(9)
			expect(a:lt(b) and b:lt(c) and a:lt(c)):toBe(true)
		end)

		test("less-than-or-equal is transitive", function()
			local a, b, c = AlyaNum.new(2), AlyaNum.new(5), AlyaNum.new(9)
			expect(a:le(b) and b:le(c) and a:le(c)):toBe(true)
		end)

		test("absolute comparison orders by magnitude", function()
			expect(AlyaNum.new(-12):abs():moreThan(9)):toBe(true)
		end)

		test("zero precedes positive values", function()
			expect(AlyaNum.new(0):lt(1)):toBe(true)
		end)

		test("edge: comparison edge cases", function()
			local a = AlyaNum.new(1)
			local b = AlyaNum.new(1)
			local c = AlyaNum.new(2)

			-- Test equality and comparison
			expect(a):toEqual(b, "Equal numbers should be equal")
			expect(a:equals(c)):toBe(false, "Different numbers should not be equal")
			expect(a):toBeLessThan(c, "1 should be less than 2")
			expect(c):toBeGreaterThan(a, "2 should be greater than 1")
			expect(a):toBeLessThanOrEqual(b, "Equal numbers satisfy <=")
			expect(a):toBeGreaterThanOrEqual(b, "Equal numbers satisfy >=")
		end)
	end)

	describe("Closeness", function()
		test("isCloseTo: compares relative difference", function()
			local a = AlyaNum.new(1000)
			local b = AlyaNum.new(1000.0005)

			expect(a:isCloseTo(b, 1e-6)):toBe(true)
			expect(a:isCloseTo(b, 1e-7)):toBe(false)
		end)

		test("isCloseTo: compares values beyond float64 range", function()
			local a = AlyaNum.new({
				sign = 1,
				multiplicand = 100,
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			local b = AlyaNum.new({
				sign = 1,
				multiplicand = 101,
				exponent = 2,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})

			expect(a:isCloseTo(a)):toBe(true)
			expect(a:isCloseTo(b)):toBe(false)
		end)

		test("isCloseTo: supports absolute tolerance near zero", function()
			local a = AlyaNum.new(0)

			expect(a:isCloseTo(1e-6, 0, 1e-5)):toBe(true)
			expect(a:isCloseTo(1e-6, 0, 1e-7)):toBe(false)
		end)

		test("isCloseTo: does not treat opposite signs as relatively close", function()
			expect(AlyaNum.new(-5):isCloseTo(-5.000001, 1e-6)):toBe(true)
			expect(AlyaNum.new(-5):isCloseTo(5, 100)):toBe(false)
		end)

		test("closeness is symmetric", function()
			local left = AlyaNum.new(100)
			local right = AlyaNum.new(100.001)
			expect(left:isCloseTo(right, 1e-4)):toBe(true)
			expect(right:isCloseTo(left, 1e-4)):toBe(true)
		end)

		test("zero tolerance still accepts exact values", function()
			expect(AlyaNum.new(42):isCloseTo(42, 0)):toBe(true)
		end)

		test("absolute tolerance accepts its upper boundary", function()
			expect(AlyaNum.new(10):isCloseTo(10.25, 0, 0.25)):toBe(true)
		end)

		test("negative relative tolerance is invalid", function()
			local ok = pcall(function()
				return AlyaNum.new(1):isCloseTo(1, -1)
			end)
			expect(ok):toBe(false)
		end)

		test("negative absolute tolerance is invalid", function()
			local ok = pcall(function()
				return AlyaNum.new(1):isCloseTo(1, 0, -1)
			end)
			expect(ok):toBe(false)
		end)

		test("infinite relative tolerance is invalid", function()
			local ok = pcall(function()
				return AlyaNum.new(1):isCloseTo(1, math.huge)
			end)
			expect(ok):toBe(false)
		end)
	end)

	describe("Minimum and maximum", function()
		test("absolute value and extrema: use magnitudes correctly", function()
			local negativeFive = AlyaNum.new(-5)
			local negativeThree = AlyaNum.new(-3)

			expect(negativeFive:abs()):toEqual(AlyaNum.new(5))
			expect(negativeFive:min(negativeThree)):toEqual(negativeFive)
			expect(negativeFive:max(negativeThree)):toEqual(negativeThree)
			local minValue, maxValue = negativeFive:minmax(negativeThree)
			expect(minValue):toEqual(negativeFive)
			expect(maxValue):toEqual(negativeThree)
		end)

		test("min selects the smaller value", function()
			expect(AlyaNum.new(12):min(-4)):toEqual(AlyaNum.new(-4))
		end)

		test("max selects the larger value", function()
			expect(AlyaNum.new(12):max(-4)):toEqual(AlyaNum.new(12))
		end)

		test("minmax returns values in ascending order", function()
			local minimum, maximum = AlyaNum.new(12):minmax(-4)
			expect(minimum):toEqual(AlyaNum.new(-4))
			expect(maximum):toEqual(AlyaNum.new(12))
		end)
	end)
end)
