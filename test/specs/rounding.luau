local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectExact = helpers.expectExact

describe("Rounding", function()
	describe("Floor and ceil", function()
		test("floor is a lower bound", function()
			local value = AlyaNum.new(7.25)
			expect(value:floor()):toBeLessThanOrEqual(value)
		end)

		test("ceil is an upper bound", function()
			local value = AlyaNum.new(7.25)
			expect(value:ceil()):toBeGreaterThanOrEqual(value)
		end)

		test("ceil returns an integer", function()
			expect(AlyaNum.new(7.25):ceil():isInteger()):toBe(true)
		end)

		test("integers are fixed by floor", function()
			local value = AlyaNum.new(-18)
			expect(value:floor()):toEqual(value)
		end)

		test("integers are fixed by ceil", function()
			local value = AlyaNum.new(18)
			expect(value:ceil()):toEqual(value)
		end)

		test("floor negation matches negated ceil", function()
			local value = AlyaNum.new(7.25)
			expect(value:unary():floor()):toEqual(value:ceil():unary())
		end)

		test("ceil negation matches negated floor", function()
			local value = AlyaNum.new(7.25)
			expect(value:unary():ceil()):toEqual(value:floor():unary())
		end)

		test("floor commutes with integer translation", function()
			local value = AlyaNum.new(7.25)
			expect(value:add(3):floor()):toEqual(value:floor():add(3))
		end)

		test("ceil commutes with integer translation", function()
			local value = AlyaNum.new(-7.25)
			expect(value:add(3):ceil()):toEqual(value:ceil():add(3))
		end)

		test("floor and ceil differ by one for nonintegers", function()
			local value = AlyaNum.new(-7.25)
			expect(value:floor():add(1)):toEqual(value:ceil())
		end)
	end)

	describe("Round", function()
		test("rounding and integer checks: handle negative fractions", function()
			expect(AlyaNum.new(-3.7):floor():toNumber()):toBe(-4)
			expect(AlyaNum.new(-3.7):round():toNumber()):toBe(-4)
			expect(AlyaNum.new(-3.7):ceil():toNumber()):toBe(-3)
			expect(AlyaNum.new(-4):isInteger()):toBe(true)
			expect(AlyaNum.new(-3.7):isInteger()):toBe(false)
		end)

		test("round chooses the nearest integer below one half", function()
			expectExact(AlyaNum.new(7.49):round(), 7)
		end)

		test("round chooses the nearest integer above one half", function()
			expectExact(AlyaNum.new(7.5):round(), 8)
		end)

		test("rounding is odd away from half boundaries", function()
			local value = AlyaNum.new(7.25)
			expect(value:unary():round()):toEqual(value:round():unary())
		end)

		test("round lies between floor and ceil", function()
			local value = AlyaNum.new(7.75)
			expect(value:round()):toBeGreaterThanOrEqual(value:floor())
			expect(value:round()):toBeLessThanOrEqual(value:ceil())
		end)
	end)

	describe("Integer checks", function()
		test("isInteger: integer", function()
			local a = AlyaNum.new(10)
			expect(a:isInteger()):toBe(true)
		end)

		test("isInteger: not integer", function()
			local a = AlyaNum.new(3.14)
			expect(a:isInteger()):toBe(false)
		end)

		test("integer status agrees with equal floor and ceil", function()
			local value = AlyaNum.new(-18)
			expect(value:isInteger()):toBe(value:floor():equals(value:ceil()))
		end)

		test("fractional status disagrees with equal floor and ceil", function()
			local value = AlyaNum.new(-18.25)
			expect(value:isInteger()):toBe(value:floor():equals(value:ceil()))
		end)
	end)
end)
