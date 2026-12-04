const Compare = require("./Compare")
const Lest = require("@Lest")

local describe, it = Lest.describe, Lest.it

describe("compare benchmark", function()
    it("compares VideState with hand-written transitions for 10000 components", function()
        Compare.run(10000)
    end)
end)

return nil
