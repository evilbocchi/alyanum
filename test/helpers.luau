local AlyaNum = require("../src")
local harness = require("./harness")
local expect = harness.expect
type AlyaNum = typeof(AlyaNum.new(0))

local helpers = {}

function helpers.expectExact(actual: AlyaNum, expected: number, message: string?)
	expect(actual):toEqual(AlyaNum.new(expected), message)
end

function helpers.expectClose(actual: AlyaNum, expected: number, precision: number?, message: string?)
	expect(actual:toNumber()):toBeCloseTo(expected, precision or 9, message)
end

return helpers
