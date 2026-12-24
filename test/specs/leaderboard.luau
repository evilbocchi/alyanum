local AlyaNum = require("../../src")
local harness = require("../harness")
local helpers = require("../helpers")
local describe = harness.describe
local test = harness.test
local expect = harness.expect
local expectClose = helpers.expectClose
type AlyaNumber = typeof(AlyaNum.new(0))

describe("Leaderboard encoding", function()
	local function makeNumber(multiplicand, exponent, tetrate, pentate, hexate, heptate): AlyaNumber
		return AlyaNum.new({
			sign = 1,
			multiplicand = multiplicand,
			exponent = exponent,
			tetrate = tetrate,
			pentate = pentate,
			hexate = hexate,
			heptate = heptate,
		})
	end

	local function getMode(number: AlyaNumber): number
		return math.floor(math.abs(number:toSingle()) / 1e16)
	end

	describe("Encoding modes", function()
		test("toSingle: preserves tetrate mode bands", function()
			local modeSix = AlyaNum.new({
				sign = 1,
				multiplicand = 2,
				exponent = 3,
				tetrate = 1,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})
			local modeSeven = AlyaNum.new({
				sign = 1,
				multiplicand = 2,
				exponent = 3,
				tetrate = 2,
				pentate = 0,
				hexate = 0,
				heptate = 0,
			})

			expect(math.floor(modeSix:toSingle() / 1e16)):toBe(6)
			expect(math.floor(modeSeven:toSingle() / 1e16)):toBe(7)
		end)

		test("toSingle: reaches every encoding mode", function()
			local cases: { { number: AlyaNumber, mode: number } } = {
				{ number = makeNumber(2, 0, 0, 0, 0, 0), mode = 0 },
				{ number = makeNumber(2, 1, 0, 0, 0, 0), mode = 1 },
				{ number = makeNumber(2, 2, 0, 0, 0, 0), mode = 2 },
				{ number = makeNumber(2, 3, 0, 0, 0, 0), mode = 3 },
				{ number = makeNumber(2, 4, 0, 0, 0, 0), mode = 4 },
				{ number = makeNumber(2, 10000, 0, 0, 0, 0), mode = 5 },
				{ number = makeNumber(2, 0, 1, 0, 0, 0), mode = 6 },
				{ number = makeNumber(2, 0, 2, 0, 0, 0), mode = 7 },
				{ number = makeNumber(2, 0, 3, 0, 0, 0), mode = 8 },
				{ number = makeNumber(2, 0, 9999, 0, 0, 0), mode = 9 },
				{ number = makeNumber(2, 0, 0, 1, 0, 0), mode = 10 },
				{ number = makeNumber(2, 0, 0, 0, 1, 0), mode = 11 },
				{ number = makeNumber(2, 0, 0, 0, 0, 1), mode = 12 },
			}

			for _, case in ipairs(cases) do
				expect(getMode(case.number)):toBe(case.mode)
				if case.mode >= 6 then
					expect(getMode(AlyaNum.fromSingle(case.number:toSingle()))):toBe(case.mode)
				end
			end
		end)
	end)

	describe("Round trips", function()
		test("edge: lbencode/lbdecode precision", function()
			local a = AlyaNum.new(1)
			expect(AlyaNum.lbdecode(a:lbencode())):toEqual(a, "lbencode/decode should preserve value at this scale")

			local b = AlyaNum.new(5.24)
			expect(AlyaNum.lbdecode(b:lbencode())):toEqual(
				b,
				"lbencode/decode should preserve value for small decimals"
			)

			local c = AlyaNum.new(0)
			expect(AlyaNum.lbdecode(c:lbencode())):toEqual(c, "lbencode/decode should preserve zero")

			local d = AlyaNum.new(-20)
			expect(AlyaNum.lbdecode(d:lbencode())):toEqual(d, "lbencode/decode should preserve negative numbers")
		end)

		test("leaderboard round trips a negative decimal", function()
			local value = AlyaNum.new(-2.5)
			expectClose(AlyaNum.lbdecode(value:lbencode()), -2.5, 8)
		end)
	end)

	describe("Sign and order", function()
		test("leaderboard encoding is odd with respect to sign", function()
			local value = AlyaNum.new(2.5)
			expect(value:lbencode()):toBe(-value:unary():lbencode())
		end)

		test("leaderboard encoding preserves positive order", function()
			expect(AlyaNum.new(2):lbencode()):toBeLessThan(AlyaNum.new(200):lbencode())
		end)
	end)

	describe("Aliases", function()
		test("toSingle is the leaderboard encoding alias", function()
			local value = AlyaNum.new(37.5)
			expect(value:toSingle()):toBe(value:lbencode())
		end)

		test("fromSingle is the leaderboard decoding alias", function()
			local value = AlyaNum.new(37.5)
			expect(AlyaNum.fromSingle(value:toSingle())):toEqual(AlyaNum.lbdecode(value:lbencode()))
		end)
	end)
end)
