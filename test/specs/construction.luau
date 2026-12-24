local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectClose = helpers.expectClose

describe("Construction", function()
	describe("Numbers", function()
		test("fromNumber: creates from number", function()
			local num = AlyaNum.new(5)
			expect(num:toNumber()):toBe(5)
		end)

		test("fromNumber: creates from negative number", function()
			local num = AlyaNum.new(-10)
			expect(num:toNumber()):toBe(-10)
		end)

		test("construction: preserves negative signs across representations", function()
			expect(AlyaNum.new(-42):toNumber()):toBe(-42)
			expect(AlyaNum.fromString("-42.5"):toNumber()):toBeCloseTo(-42.5, 9)
			expect(AlyaNum.fromScientific("-1.25e3"):toNumber()):toBeCloseTo(-1250, 9)
			expect(AlyaNum.fromOnoe({ mantissa = -2.5, exponent = 3 }):toNumber()):toBeCloseTo(-2500, 9)
			expect(AlyaNum.fromOmega({ -1, { 42, 0, 0, 0, 0, 0 } }):toNumber()):toBe(-42)
		end)

		test("number construction preserves ordinary values", function()
			local value = -123.456
			expectClose(AlyaNum.new(value), value)
		end)

		test("construction: rejects both infinity signs", function()
			local positiveOk = pcall(AlyaNum.new, math.huge)
			local negativeOk = pcall(AlyaNum.new, -math.huge)
			expect(positiveOk):toBe(false)
			expect(negativeOk):toBe(false)
		end)
	end)

	describe("Strings", function()
		test("fromString: creates from string", function()
			local num = AlyaNum.fromString("12345")
			expect(num:toNumber()):toBe(12345)
		end)

		test("fromString: handles negative strings", function()
			local num = AlyaNum.fromString("-67890")
			expect(num:toNumber()):toBe(-67890)
		end)

		test("fromString: handles zero string", function()
			local num = AlyaNum.fromString("0")
			expect(num:toNumber()):toBe(0)
		end)

		test("edge: string parsing edge cases", function()
			-- Test various string formats
			local cases = {
				"0",
				"1",
				"-1",
				"123.456",
				"-123.456",
				"1e5",
				"-1e5",
				"1.5e10",
				"-2.3e-5",
			}

			for _, case in ipairs(cases) do
				local num = AlyaNum.fromString(case)
				expect(num):toBeDefined("Should parse string: " .. case)
				local expected = tonumber(case)
				if expected and math.abs(expected) < 1e308 then
					expect(num:toNumber()):toBeCloseTo(expected, 5, "Parsed value should match for: " .. case)
				end
			end
		end)

		test("fromString: parses full array notation", function()
			local number = AlyaNum.fromString("[1, 20, 3, 4, 5, 6, 7]")
			expect(number):toEqual(AlyaNum.fromOmega({ 1, { 20, 3, 4, 5, 6, 7 } }))
			expect(AlyaNum.fromString("[0, 9, 9, 9]"):toNumber()):toBe(0)
		end)
	end)

	describe("Scientific notation", function()
		test("scientificNotation: parses scientific notation", function()
			local num = AlyaNum.fromScientific("1.23e5")
			expect(num:toNumber()):toBeCloseTo(123000, 9)
		end)

		test("scientificNotation: handles negative signs in strings", function()
			local num = AlyaNum.fromScientific("-5.678")
			expect(num:toNumber()):toBeCloseTo(-5.678, 9)
		end)

		test("scientificNotation: handles scientific notation in various formats", function()
			local cases = {
				{ input = "1.23e+45", expected = 1.23e45 },
				{ input = "1.23e-5", expected = 1.23e-5 },
				{ input = "1e10", expected = 1e10 },
			}
			for _, case in ipairs(cases) do
				local num = AlyaNum.fromScientific(case.input)
				expect(num:toNumber() / case.expected):toBeCloseTo(1, 9)
			end
		end)

		test("scientificNotation: accepts uppercase E", function()
			expect(AlyaNum.fromScientific("1.25E3"):toNumber()):toBeCloseTo(1250, 9)
			expect(AlyaNum.fromString("-2.5E-2"):toNumber()):toBeCloseTo(-0.025, 9)
		end)

		test("edge: 0e0", function()
			local a = AlyaNum.fromString("0e0")
			expect(a:toNumber()):toBe(0)

			local b = AlyaNum.toSuffix(a)
			expect("0"):toBe(b)
		end)

		test("fromScientific: parses uppercase large exponents", function()
			local ok, uppercase = pcall(AlyaNum.fromScientific, "1E1000")
			expect(ok):toBe(true)
			if ok then
				expect(uppercase):toEqual(AlyaNum.fromScientific("1e1000"))
			end
		end)
	end)

	describe("Suffixes", function()
		test("construction: parses negative suffixes", function()
			expect(AlyaNum.fromString("-2.5K"):toNumber()):toBeCloseTo(-2500, 9)
			expect(AlyaNum.fromString("-1.2M"):toNumber()):toBeCloseTo(-1200000, 9)
		end)

		test("fromString: suffix", function()
			local num = AlyaNum.fromString("1M")
			expect(num:toNumber()):toBe(1e6)
		end)

		test("fromString: rejects unknown suffixes", function()
			expect(AlyaNum.fromString("1XYZ"):toNumber()):toBe(0)
			expect(AlyaNum.fromString("1Mfoo"):toNumber()):toBe(0)
		end)

		test("fromString: parses recognized suffix tiers", function()
			local cases = {
				{ suffix = "K", value = 1e3 },
				{ suffix = "M", value = 1e6 },
				{ suffix = "B", value = 1e9 },
				{ suffix = "U", value = 1e6 },
				{ suffix = "De", value = 1e33 },
				{ suffix = "Ce", value = 1e303 },
			}
			for _, case in ipairs(cases) do
				expect(AlyaNum.fromString("1" .. case.suffix):toNumber() / case.value):toBeCloseTo(1, 9)
			end
		end)
	end)

	describe("External formats", function()
		test("fromOmega: preserves every array field", function()
			local number = AlyaNum.fromOmega({ 1, { 20, 3, 4, 5, 6, 7 } })
			expect(number.sign):toBe(1)
			expect(number.multiplicand):toBe(20)
			expect(number.exponent):toBe(3)
			expect(number.tetrate):toBe(4)
			expect(number.pentate):toBe(5)
			expect(number.hexate):toBe(6)
			expect(number.heptate):toBe(7)
		end)

		test("external conversions: accept base-form objects", function()
			local onoe = AlyaNum.fromOnoe({
				sign = -1,
				multiplicand = 20,
				exponent = 3,
				tetrate = 4,
				pentate = 5,
				hexate = 6,
				heptate = 7,
			})
			local omega = AlyaNum.fromOmega({
				sign = -1,
				multiplicand = 20,
				exponent = 3,
				tetrate = 4,
				pentate = 5,
				hexate = 6,
				heptate = 7,
			})
			expect(onoe):toEqual(omega)
			expect(onoe.sign):toBe(-1)
			expect(onoe.multiplicand):toBe(20)
		end)

		test("fromOnoe reconstructs a positive mantissa and exponent", function()
			expectClose(AlyaNum.fromOnoe({ mantissa = 2.5, exponent = 3 }), 2500)
		end)

		test("fromOnoe preserves raw high-level fields", function()
			local value = AlyaNum.fromOnoe({
				sign = 1,
				multiplicand = 8,
				exponent = 0,
				tetrate = 1,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			expect(value.sign):toBe(1)
			expect(value.multiplicand):toBe(8)
			expect(value.exponent):toBe(0)
			expect(value.tetrate):toBe(1)
		end)

		test("fromOmega defaults omitted lower fields", function()
			local value = AlyaNum.fromOmega({ 1, { 5 } })
			expect(value):toEqual(AlyaNum.new(5))
		end)
	end)

	describe("Normalization", function()
		test("fix canonicalizes every zero field", function()
			local value = AlyaNum.fix({
				sign = 0,
				multiplicand = 4,
				exponent = 2,
				tetrate = 3,
				pentate = 4,
				hexate = 5,
				heptate = 6,
			})
			expect(value):toEqual(AlyaNum.new(0))
		end)

		test("fix moves a negative multiplicand into the sign", function()
			local value = AlyaNum.fix({
				sign = 1,
				multiplicand = -4,
				exponent = 0,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			expect(value.sign):toBe(-1)
			expect(value.multiplicand):toBe(4)
		end)
	end)
end)
