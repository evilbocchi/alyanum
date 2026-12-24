local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Formatting", function()
	describe("toString", function()
		test("string conversion: keeps negative signs in every notation", function()
			expect(AlyaNum.new(-0.25):toString()):toBe("-0.25")
			expect(AlyaNum.new(-1e6):toSuffix()):toBe("-1M")
			expect(AlyaNum.new(-1e12):toScientific()):toBe("-1e12")
			expect(AlyaNum.new(-1e100):toEChain()):toBe("-e100")
		end)

		test("toString: small number", function()
			local a = AlyaNum.new(42)
			expect(a:toString()):toBe("42")
		end)

		test("toString: negative number", function()
			local a = AlyaNum.new(-123)
			expect(a:toString()):toBe("-123")
		end)
	end)

	describe("toSuffix", function()
		test("toSuffix formats one thousand canonically", function()
			expect(AlyaNum.new(1000):toSuffix()):toBe("1K")
		end)

		test("toSuffix formats one million canonically", function()
			expect(AlyaNum.new(1000000):toSuffix()):toBe("1M")
		end)
	end)

	describe("toScientific", function()
		test("scientific formatting parses back to the same number", function()
			local value = AlyaNum.new(123000)
			expect(AlyaNum.fromScientific(value:toScientific())):toEqual(value)
		end)

		test("formatting: negative scientific output mirrors absolute output", function()
			local value = AlyaNum.new(-1234.567)
			expect(value:toScientific()):toBe("-" .. value:abs():toScientific())
		end)
	end)

	describe("toEChain", function()
		test("toEChain: very large number", function()
			local a = AlyaNum.fromScientific("1e100")
			local b = AlyaNum.fromScientific("1e100")
			local c = a ^ b
			expect(c:toEChain():sub(1, 2)):toBe("ee")
		end)

		test("E-chain formatting round trips a two-level value", function()
			local value = AlyaNum.fromString("ee2")
			expect(AlyaNum.fromString(value:toEChain())):toEqual(value)
		end)
	end)

	describe("toEnt and toHyperE", function()
		test("formatting: exposes direct E notations", function()
			local eValue = AlyaNum.new({
				sign = 1,
				multiplicand = 2,
				exponent = 0,
				tetrate = 1,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			local hyperValue = AlyaNum.new({
				sign = 1,
				multiplicand = 2,
				exponent = 0,
				tetrate = 0,
				pentate = 1,
				hexate = 0,
				heptate = 0,
			})
			expect(eValue:toEnt()):toBe("E(2)1")
			expect(hyperValue:toHyperE()):toBe("E2#0#1#2")
		end)
	end)

	describe("Global settings", function()
		test("format: changeDecimalPoints updates precision", function()
			local value = AlyaNum.new(1009000)
			AlyaNum.changeDecimalPoints(3)
			expect(value:toSuffix()):toBe("1.009M")
			AlyaNum.changeDecimalPoints(2)
			expect(value:toSuffix()):toBe("1.01M")
		end)

		test("formatting: switches default abbreviation modes", function()
			local value = AlyaNum.new(1e6)
			AlyaNum.changeDefaultAbbreviation("scientific")
			expect(value:toString()):toBe("1e6")
			AlyaNum.changeDefaultAbbreviation("suffix")
			expect(value:toString()):toBe("1M")
		end)

		test("formatting: supports zero decimal points", function()
			local value = AlyaNum.new(1234567)
			AlyaNum.changeDecimalPoints(0)
			expect(value:toSuffix()):toBe("1M")
			expect(value:toScientific()):toBe("1e6")
			AlyaNum.changeDecimalPoints(2)
		end)
	end)
end)
