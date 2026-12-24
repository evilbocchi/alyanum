local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectClose = helpers.expectClose
local expectExact = helpers.expectExact

describe("Powers and roots", function()
	describe("Powers", function()
		test("pow: simple power", function()
			local a = AlyaNum.new(2)
			local b = AlyaNum.new(8)
			expect((a ^ b):toNumber()):toBe(256)
		end)

		test("power: preserves parity for negative bases", function()
			expect(AlyaNum.new(-2):pow(3):toNumber()):toBeCloseTo(-8, 12)
			expect((AlyaNum.new(-2) ^ AlyaNum.new(4)):toNumber()):toBeCloseTo(16, 12)
			expect(AlyaNum.new(-2):pow(-3):toNumber()):toBeCloseTo(-0.125, 9)
		end)

		test("pow: negative exponent", function()
			local a = AlyaNum.new(2)
			local b = AlyaNum.new(-3)
			expect((a ^ b):toNumber()):toBeCloseTo(0.125, 9)
		end)

		test("power has a zero exponent identity", function()
			expect(AlyaNum.new(26):pow(0)):toEqual(AlyaNum.new(1))
		end)

		test("power has a unit exponent identity", function()
			expect(AlyaNum.new(-26):pow(1)):toEqual(AlyaNum.new(-26))
		end)

		test("powers of a positive base add exponents", function()
			local base = AlyaNum.new(3)
			expect(base:pow(4):mul(base:pow(2))):toEqual(base:pow(6))
		end)

		test("powers of a positive base multiply exponents", function()
			local base = AlyaNum.new(2)
			expect(base:pow(3):pow(2)):toEqual(base:pow(6))
		end)

		test("an even power removes a negative base sign", function()
			expectExact(AlyaNum.new(-3):pow(4), 81)
		end)

		test("an odd power preserves a negative base sign", function()
			expectExact(AlyaNum.new(-3):pow(3), -27)
		end)
	end)

	describe("Roots", function()
		test("root: supports odd roots of negative values", function()
			expect(AlyaNum.new(-8):root(3):toNumber()):toBeCloseTo(-2, 9)
			expect(AlyaNum.new(-32):root(5):toNumber()):toBeCloseTo(-2, 9)
		end)

		test("root: square root", function()
			local a = AlyaNum.new(16)
			local b = AlyaNum.new(2)
			expect(a:root(b):toNumber()):toBeCloseTo(4, 9)
		end)

		test("inverse: power and root", function()
			local a = AlyaNum.new(8)
			local b = AlyaNum.new(3)
			local result = a:pow(b):root(b)
			expect(result:toNumber()):toBeCloseTo(a:toNumber(), 10, "a^b root b should equal a")
		end)

		test("positive roots invert perfect powers", function()
			expectClose(AlyaNum.new(81):root(4), 3)
		end)

		test("raising a perfect root restores the radicand", function()
			expectClose(AlyaNum.new(81):root(4):pow(4), 81)
		end)

		test("square roots compose", function()
			expectClose(AlyaNum.new(256):root(2):root(2), 4)
		end)

		test("roots distribute over reciprocals", function()
			local left = AlyaNum.new(81):reciprocal():root(4)
			local right = AlyaNum.new(81):root(4):reciprocal()
			expectClose(left, right:toNumber())
		end)

		test("roots distribute over products of perfect powers", function()
			local left = AlyaNum.new(16):mul(81):root(2)
			local right = AlyaNum.new(16):root(2):mul(AlyaNum.new(81):root(2))
			expectClose(left, right:toNumber())
		end)

		test("root preserves order for positive radicands", function()
			expect(AlyaNum.new(16):root(2)):toBeLessThan(AlyaNum.new(81):root(2))
		end)
	end)
end)
