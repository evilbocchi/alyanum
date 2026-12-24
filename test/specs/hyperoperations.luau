local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Hyperoperations", function()
	describe("Shared behavior", function()
		test("hyperoperations: retain negative bases at height one", function()
			local negativeTwo = AlyaNum.new(-2)

			expect(negativeTwo:tet(1)):toEqual(negativeTwo)
			expect(negativeTwo:pent(1)):toEqual(negativeTwo)
			expect(negativeTwo:hext(1)):toEqual(negativeTwo)
		end)

		test("hyperoperations: handle negative heights", function()
			local two = AlyaNum.new(2)

			expect(two:tet(-1)):toEqual(AlyaNum.new(0))
			expect(two:pent(-1)):toEqual(AlyaNum.new(0))
			expect(two:hext(-1)):toEqual(AlyaNum.new(0))
		end)

		test("one is fixed by every tested hyperoperation", function()
			local one = AlyaNum.new(1)
			expect(one:tet(4)):toEqual(one)
			expect(one:pent(4)):toEqual(one)
			expect(one:hext(4)):toEqual(one)
		end)

		test("hyperoperations: satisfy exact small identities", function()
			expect(AlyaNum.new(3):tet(2)):toEqual(AlyaNum.new(27))
			expect(AlyaNum.new(3):pent(2)):toEqual(AlyaNum.new(3):tet(3))
			expect(AlyaNum.new(2):hext(2)):toEqual(AlyaNum.new(2):pent(2))

			local zero = AlyaNum.new(0)
			expect(zero:tet(1)):toEqual(AlyaNum.new(1))
			expect(zero:tet(2)):toEqual(zero)
			expect(zero:tet(3)):toEqual(AlyaNum.new(1))
			expect(zero:pent(1)):toEqual(AlyaNum.new(1))
			expect(zero:pent(2)):toEqual(zero)
			expect(zero:hext(1)):toEqual(AlyaNum.new(1))
			expect(zero:hext(2)):toEqual(zero)
		end)
	end)

	describe("Tetration", function()
		test("tetration has a height-one identity", function()
			expect(AlyaNum.new(3):tet(1)):toEqual(AlyaNum.new(3))
		end)

		test("large: tetration basic", function()
			local two = AlyaNum.new(2)
			local three = AlyaNum.new(3)
			local four = AlyaNum.new(4)

			-- 2^^3 = 2^(2^2) = 2^4 = 16
			local tet_result = two:tet(three)
			local expected = AlyaNum.new(16)
			expect(tet_result):toEqual(expected, "2^^3 should equal 16")

			-- 2^^4 = 2^(2^(2^2)) = 2^16 = 65536
			local tet4_result = two:tet(four)
			local expected4 = AlyaNum.new(65536)
			expect(tet4_result):toEqual(expected4, "2^^4 should equal 65536")
		end)

		test("large: tetration with moderate values", function()
			-- Test tetration with values that stay within reasonable bounds
			local base = AlyaNum.new(3)
			local height = AlyaNum.new(3)

			-- 3^^3 = 3^(3^3) = 3^27 = 7625597484987
			local result = base:tet(height)
			expect(result):toBeGreaterThan(AlyaNum.new(1e12), "3^^3 should be very large")
		end)

		test("tetration has a zero-height identity", function()
			expect(AlyaNum.new(7):tet(0)):toEqual(AlyaNum.new(1))
		end)
	end)

	describe("Pentation", function()
		test("pentation has a height-one identity", function()
			expect(AlyaNum.new(3):pent(1)):toEqual(AlyaNum.new(3))
		end)

		test("large: pentation basic", function()
			local two = AlyaNum.new(2)
			local three = AlyaNum.new(3)

			-- 2^^^3 = 2^^(2^^2) = 2^^4 = 65536
			local pent_result = two:pent(three)
			local expected = AlyaNum.new(65536)
			expect(pent_result):toEqual(expected, "2^^^3 should equal 65536")
		end)

		test("pentation has a zero-height identity", function()
			expect(AlyaNum.new(7):pent(0)):toEqual(AlyaNum.new(1))
		end)
	end)

	describe("Hexation", function()
		test("hexation has a height-one identity", function()
			expect(AlyaNum.new(3):hext(1)):toEqual(AlyaNum.new(3))
		end)

		test("large: hexation basic", function()
			local two = AlyaNum.new(2)
			local three = AlyaNum.new(3)

			-- 2^^^^3 = 2^^^(2^^^2) = 2^^^4, which should be a very large number
			local hex_result = two:hext(three)
			expect(hex_result):toBeGreaterThan(AlyaNum.new(65536), "2^^^^3 should be larger than 65536")
		end)

		test("hexation has a zero-height identity", function()
			expect(AlyaNum.new(7):hext(0)):toEqual(AlyaNum.new(1))
		end)
	end)
end)
