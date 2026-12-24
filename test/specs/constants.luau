local AlyaNum = require("../../src")
local harness = require("../harness")
local describe = harness.describe
local test = harness.test
local expect = harness.expect

describe("Constants", function()
	test("googol is 10^100", function()
		expect(AlyaNum.GOOGOL):toEqual(AlyaNum.new(10):pow(100))
	end)

	test("the googolplex exceeds the googol", function()
		expect(AlyaNum.GOOGOLPLEX):toBeGreaterThan(AlyaNum.GOOGOL)
	end)

	test("the googolplex is ten raised to the googol", function()
		expect(AlyaNum.GOOGOLPLEX):toEqual(AlyaNum.new(10):pow(AlyaNum.GOOGOL))
	end)

	test("Graham's first term exceeds tritri", function()
		expect(AlyaNum.GRAHAM1):toBeGreaterThan(AlyaNum.TRITRI)
	end)

	test("tritet exceeds Graham's first term", function()
		expect(AlyaNum.TRITET):toBeGreaterThan(AlyaNum.GRAHAM1)
	end)
end)
