local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Logarithms", function()
	describe("Shared behavior", function()
		test("logarithms: use the negative-domain sentinels", function()
			expect(AlyaNum.new(-100):log10()):toEqual(AlyaNum.new(0))
			expect(AlyaNum.new(-100):log(10)):toEqual(AlyaNum.new(0))
			expect(AlyaNum.new(-100):slog(10)):toEqual(AlyaNum.new(-1))
			expect(AlyaNum.new(-100):pentlog(10)):toEqual(AlyaNum.new(-1))
			expect(AlyaNum.new(-100):hextlog(10)):toEqual(AlyaNum.new(-1))
		end)

		test("logarithms: satisfy positive-domain identities", function()
			expect(AlyaNum.new(100):log10()):toEqual(AlyaNum.new(2))
			expect(AlyaNum.new(100):log(10)):toEqual(AlyaNum.new(2))
			expect(AlyaNum.new(8):log(2)):toEqual(AlyaNum.new(3))
			expect(AlyaNum.new(1):slog(10)):toEqual(AlyaNum.new(0))
			expect(AlyaNum.new(10):slog(10)):toEqual(AlyaNum.new(1))
			expect(AlyaNum.new(10):pentlog(10)):toEqual(AlyaNum.new(1))
			expect(AlyaNum.new(10):hextlog(10)):toEqual(AlyaNum.new(1))
		end)

		test("logarithms: do not mutate high-level fields", function()
			local slogValue = AlyaNum.new({
				sign = 1,
				multiplicand = 20,
				exponent = 10,
				tetrate = 0,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			local pentlogValue = AlyaNum.new({
				sign = 1,
				multiplicand = 20,
				exponent = 0,
				tetrate = 10,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			local hextlogValue = AlyaNum.new({
				sign = 1,
				multiplicand = 20,
				exponent = 0,
				tetrate = 0,
				pentate = 10,
				hexate = 0,
				heptate = 0,
			})

			local slogOk = pcall(function()
				slogValue:slog(10)
			end)
			local pentlogOk = pcall(function()
				pentlogValue:pentlog(10)
			end)
			local hextlogOk = pcall(function()
				hextlogValue:hextlog(10)
			end)
			expect(slogOk):toBe(true)
			expect(pentlogOk):toBe(true)
			expect(hextlogOk):toBe(true)
			expect(slogValue.exponent):toBe(10)
			expect(pentlogValue.tetrate):toBe(10)
			expect(hextlogValue.pentate):toBe(10)
		end)
	end)

	describe("Common logarithms", function()
		test("log10 of one is zero", function()
			expect(AlyaNum.new(1):log10()):toEqual(AlyaNum.new(0))
		end)

		test("log10 is strictly increasing on positive values", function()
			expect(AlyaNum.new(10):log10()):toBeLessThan(AlyaNum.new(100):log10())
		end)

		test("log10 converts products into sums", function()
			local left, right = AlyaNum.new(100), AlyaNum.new(1000)
			expect(left:mul(right):log10()):toEqual(left:log10():add(right:log10()))
		end)

		test("log10 converts quotients into differences", function()
			local numerator, denominator = AlyaNum.new(1000), AlyaNum.new(10)
			expect(numerator:div(denominator):log10()):toEqual(numerator:log10():sub(denominator:log10()))
		end)
	end)

	describe("Hyperoperation inverses", function()
		test("slog inverts tetration at height two", function()
			expect(AlyaNum.new(2):tet(2):slog(2)):toEqual(AlyaNum.new(2))
		end)

		test("slog inverts tetration at height three", function()
			expect(AlyaNum.new(2):tet(3):slog(2)):toEqual(AlyaNum.new(3))
		end)

		test("slog inverts tetration for base three", function()
			expect(AlyaNum.new(3):tet(2):slog(3)):toEqual(AlyaNum.new(2))
		end)

		test("pentlog inverts pentation at height two", function()
			expect(AlyaNum.new(2):pent(2):pentlog(2)):toEqual(AlyaNum.new(2))
		end)

		test("pentlog inverts pentation for base three", function()
			expect(AlyaNum.new(3):pent(2):pentlog(3)):toEqual(AlyaNum.new(2))
		end)

		test("hextlog inverts hexation at height two", function()
			expect(AlyaNum.new(2):hext(2):hextlog(2)):toEqual(AlyaNum.new(2))
		end)
	end)
end)
