local AlyaNum = require("../src")
local harness = require("./harness")
local expect = harness.expect
type AlyaNumber = typeof(AlyaNum.new(0))

local helpers = {}

function helpers.expectExact(actual: AlyaNumber, expected: number, message: string?)
	expect(actual):toEqual(AlyaNum.new(expected), message)
end

function helpers.expectClose(actual: AlyaNumber, expected: number, precision: number?, message: string?)
	expect(actual:toNumber()):toBeCloseTo(expected, precision or 9, message)
end

return helpers
