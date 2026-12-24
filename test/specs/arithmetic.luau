local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectClose = helpers.expectClose
local expectExact = helpers.expectExact

describe("Arithmetic", function()
	describe("Addition", function()
		test("add: simple addition", function()
			local a = AlyaNum.new(2)
			local b = AlyaNum.new(3)
			expect((a + b):toNumber()):toBe(5)
		end)

		test("addition: handles two negative operands", function()
			expect(AlyaNum.new(-12):add(-8):toNumber()):toBe(-20)
			expect((AlyaNum.new(-12) + AlyaNum.new(-8)):toNumber()):toBe(-20)
		end)

		test("commutativity: large numbers", function()
			local a = AlyaNum.new(1e100)
			local b = AlyaNum.new(1e150)
			expect(a:add(b)):toEqual(b:add(a), "large a + b should equal b + a")
			expect(a:mul(b)):toEqual(b:mul(a), "large a * b should equal b * a")
		end)

		test("addition has a right identity", function()
			expectExact(AlyaNum.new(17):add(0), 17)
		end)

		test("addition has a left identity", function()
			expectExact(AlyaNum.new(0):add(17), 17)
		end)

		test("addition is commutative for positive values", function()
			expect(AlyaNum.new(14):add(29)):toEqual(AlyaNum.new(29):add(14))
		end)

		test("addition is commutative for mixed signs", function()
			expect(AlyaNum.new(-14):add(29)):toEqual(AlyaNum.new(29):add(-14))
		end)

		test("addition is associative for positive values", function()
			expect(AlyaNum.new(2):add(3):add(5)):toEqual(AlyaNum.new(2):add(AlyaNum.new(3):add(5)))
		end)

		test("addition is associative for mixed signs", function()
			expect(AlyaNum.new(-8):add(13):add(-4)):toEqual(AlyaNum.new(-8):add(AlyaNum.new(13):add(-4)))
		end)

		test("adding an additive inverse gives zero", function()
			expectExact(AlyaNum.new(31):add(-31), 0)
		end)

		test("edge: 1e6 + 50k", function()
			local a = AlyaNum.new(1000000)
			local b = AlyaNum.new(5000)
			local c = a
			for i = 1, 10 do
				c = c:add(b)
			end
			expect(c:toNumber()):toBe(1050000)
		end)
	end)

	describe("Subtraction", function()
		test("sub: simple subtraction", function()
			local a = AlyaNum.new(10)
			local b = AlyaNum.new(4)
			expect((a - b):toNumber()):toBe(6)
		end)

		test("subtraction: handles negative operands", function()
			expect(AlyaNum.new(-12):sub(-8):toNumber()):toBe(-4)
			expect(AlyaNum.new(12):sub(-8):toNumber()):toBe(20)
		end)

		test("subtraction has a right zero", function()
			expectExact(AlyaNum.new(-31):sub(0), -31)
		end)

		test("subtracting a number from itself gives zero", function()
			expectExact(AlyaNum.new(31):sub(31), 0)
		end)

		test("addition followed by subtraction cancels", function()
			expect(AlyaNum.new(19):add(8):sub(8)):toEqual(AlyaNum.new(19))
		end)

		test("subtraction followed by addition cancels", function()
			expect(AlyaNum.new(19):sub(8):add(8)):toEqual(AlyaNum.new(19))
		end)
	end)

	describe("Multiplication", function()
		test("mul: simple multiplication", function()
			local a = AlyaNum.new(7)
			local b = AlyaNum.new(6)
			expect((a * b):toNumber()):toBe(42)
		end)

		test("multiplication: covers both sign combinations", function()
			expect(AlyaNum.new(-12):mul(-8):toNumber()):toBe(96)
			expect(AlyaNum.new(-12):mul(8):toNumber()):toBe(-96)
			expect((AlyaNum.new(-12) * AlyaNum.new(-8)):toNumber()):toBe(96)
		end)

		test("multiplication has a right identity", function()
			expectExact(AlyaNum.new(-23):mul(1), -23)
		end)

		test("multiplication has a left identity", function()
			expectExact(AlyaNum.new(1):mul(-23), -23)
		end)

		test("multiplication is commutative", function()
			expect(AlyaNum.new(-7):mul(12)):toEqual(AlyaNum.new(12):mul(-7))
		end)

		test("multiplication is associative", function()
			expect(AlyaNum.new(2):mul(3):mul(7)):toEqual(AlyaNum.new(2):mul(AlyaNum.new(3):mul(7)))
		end)

		test("zero annihilates multiplication on the left", function()
			expectExact(AlyaNum.new(0):mul(-123), 0)
		end)

		test("zero annihilates multiplication on the right", function()
			expectExact(AlyaNum.new(-123):mul(0), 0)
		end)

		test("multiplication distributes over addition", function()
			expect(AlyaNum.new(7):mul(AlyaNum.new(3):add(5))):toEqual(AlyaNum.new(7):mul(3):add(AlyaNum.new(7):mul(5)))
		end)

		test("multiplication distributes over subtraction", function()
			expect(AlyaNum.new(7):mul(AlyaNum.new(13):sub(5))):toEqual(
				AlyaNum.new(7):mul(13):sub(AlyaNum.new(7):mul(5))
			)
		end)
	end)

	describe("Division", function()
		test("div: simple division", function()
			local a = AlyaNum.new(20)
			local b = AlyaNum.new(5)
			expect((a / b):toNumber()):toBe(4)
		end)

		test("division: covers both sign combinations", function()
			expect(AlyaNum.new(-12):div(-4):toNumber()):toBe(3)
			expect(AlyaNum.new(-12):div(4):toNumber()):toBe(-3)
			expect((AlyaNum.new(-12) / AlyaNum.new(-4)):toNumber()):toBe(3)
		end)

		test("division has a right identity", function()
			expectExact(AlyaNum.new(-44):div(1), -44)
		end)

		test("a nonzero number divided by itself is one", function()
			expectExact(AlyaNum.new(-44):div(-44), 1)
		end)

		test("multiplication followed by division cancels", function()
			-- The product exceeds 308, so this also covers dividing plain values above the exponent limit.
			expect(AlyaNum.new(84):mul(7):div(7)):toEqual(AlyaNum.new(84))
		end)

		test("division followed by multiplication cancels for exact quotients", function()
			expect(AlyaNum.new(84):div(7):mul(7)):toEqual(AlyaNum.new(84))
		end)
	end)

	describe("Modulo", function()
		test("mod: simple modulo", function()
			local a = AlyaNum.new(17)
			local b = AlyaNum.new(5)
			expect((a % b):toNumber()):toBe(2)
		end)

		test("modulo: preserves the dividend sign", function()
			expect(AlyaNum.new(-17):mod(5):toNumber()):toBe(-2)
			expect(AlyaNum.new(17):mod(-5):toNumber()):toBe(2)
			expect((AlyaNum.new(-17) % AlyaNum.new(-5)):toNumber()):toBe(-2)
		end)

		test("modulo by itself is zero", function()
			expectExact(AlyaNum.new(-44):mod(-44), 0)
		end)

		test("positive modulo is bounded by its divisor", function()
			local remainder = AlyaNum.new(29):mod(7)
			expect(remainder):toBeGreaterThanOrEqual(AlyaNum.new(0))
			expect(remainder):toBeLessThan(AlyaNum.new(7))
		end)

		test("modulo reconstructs a positive dividend", function()
			local value = AlyaNum.new(29)
			local divisor = AlyaNum.new(7)
			local quotient = value:div(divisor):floor()
			expect(quotient:mul(divisor):add(value:mod(divisor))):toEqual(value)
		end)
	end)

	describe("Negation and absolute value", function()
		test("unary and reciprocal: flip and retain negative signs", function()
			expect(AlyaNum.new(-9):unary():toNumber()):toBe(9)
			expect((-AlyaNum.new(-9)):toNumber()):toBe(9)
			expect(AlyaNum.new(-4):reciprocal():toNumber()):toBeCloseTo(-0.25, 9)
		end)

		test("absolute value is idempotent", function()
			local value = AlyaNum.new(-37)
			expect(value:abs():abs()):toEqual(value:abs())
		end)

		test("unary negation is an involution", function()
			local value = AlyaNum.new(-37)
			expect(value:unary():unary()):toEqual(value)
		end)

		test("absolute value preserves multiplication magnitude", function()
			local productMagnitude = AlyaNum.new(-6):mul(7):abs()
			local absoluteProduct = AlyaNum.new(-6):abs():mul(AlyaNum.new(7):abs())
			expect(productMagnitude):toEqual(absoluteProduct)
		end)
	end)

	describe("Reciprocal", function()
		test("reciprocal", function()
			local a = AlyaNum.new(4)
			expect(a:reciprocal():toNumber()):toBeCloseTo(0.25, 9)
		end)

		test("reciprocal is a multiplicative inverse", function()
			expectClose(AlyaNum.new(8):mul(AlyaNum.new(8):reciprocal()), 1)
		end)

		test("reciprocal is an involution for positive values", function()
			expectClose(AlyaNum.new(8):reciprocal():reciprocal(), 8)
		end)

		test("reciprocal is an involution for negative values", function()
			expectClose(AlyaNum.new(-8):reciprocal():reciprocal(), -8)
		end)

		test("reciprocal distributes over products", function()
			local left = AlyaNum.new(6):mul(5):reciprocal()
			local right = AlyaNum.new(6):reciprocal():mul(AlyaNum.new(5):reciprocal())
			expectClose(left, right:toNumber())
		end)
	end)

	describe("Metamethods", function()
		test("aliases and metamethods: remain negative-aware", function()
			local negative = AlyaNum.new(-7)

			expect(negative:unm():toNumber()):toBe(7)
			expect(negative:recip():toNumber()):toBeCloseTo(-1 / 7, 9)
			expect(negative:revert()):toBe(-7)
			expect((negative .. "x")):toBe("-7x")
		end)

		test("metamethods: support primitive-left operations", function()
			local addOk, added = pcall(function()
				return 3 + AlyaNum.new(2)
			end)
			expect(addOk):toBe(true)
			if addOk then
				expect(added:toNumber()):toBe(5)
			end

			local divideOk, divided = pcall(function()
				return 6 / AlyaNum.new(2)
			end)
			expect(divideOk):toBe(true)
			if divideOk then
				expect(divided:toNumber()):toBe(3)
			end

			local concatOk, concatenated = pcall(function()
				return "x" .. AlyaNum.new(3)
			end)
			expect(concatOk):toBe(true)
			if concatOk then
				expect(concatenated):toBe("x3")
			end

			expect(AlyaNum.new(3):lessThan(4)):toBe(true)
			expect(AlyaNum.new(4):lessEquals(4)):toBe(true)
		end)
	end)

	describe("Boundary values", function()
		test("edge: zero in various operations", function()
			local zero = AlyaNum.new(0)
			local nonzero = AlyaNum.new(42)

			-- Test zero behavior
			expect(zero:mul(nonzero)):toEqual(zero, "0 * a should equal 0")
			expect(zero:pow(nonzero)):toEqual(zero, "0^a should equal 0 (for positive a)")
			expect(nonzero:pow(zero)):toEqual(AlyaNum.new(1), "a^0 should equal 1")
		end)

		test("edge: negative numbers", function()
			local neg = AlyaNum.new(-5)
			local pos = AlyaNum.new(3)

			-- Test negative number operations
			local sum = neg:add(pos)
			expect(sum:toNumber()):toBe(-2)

			local product = neg:mul(pos)
			expect(product:toNumber()):toBe(-15)

			-- Test absolute value
			expect(neg:abs()):toEqual(AlyaNum.new(5), "abs(-5) should equal 5")
		end)

		test("edge: very small numbers", function()
			local tiny = AlyaNum.new(1e-100)
			local small = AlyaNum.new(1e-50)

			-- Test operations with very small numbers
			local sum = tiny:add(small)
			expect(sum):toBeGreaterThanOrEqual(small, "Sum should be dominated by larger number")

			local product = tiny:mul(small)
			expect(product):toBeLessThan(tiny, "Product should be smaller")
		end)
	end)
end)
