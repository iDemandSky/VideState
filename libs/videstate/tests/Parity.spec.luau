const Lest = require("@Lest")
const Corpus = require("./fixtures/ParseCorpus")
const Describe = require("./fixtures/Describe")
const Golden = require("./fixtures/ParseGolden")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

-- The schemas return exactly what the Typed version did, for every case in the corpus: the same values, issues, contexts, order, and error messages.
describe("parity with the Typed version", function()
    it("has a recorded result for every case", function()
        local count = 0

        for _ in Golden do
            count += 1
        end

        expect(count).toBe(#Corpus)
    end)

    it("returns the recorded result for every case", function()
        local mismatches = {}

        for _, case in Corpus do
            const described = string.gsub(Describe(case.schema(), case.value()), "\n", "\\n")
            const expected = Golden[case.name]

            if described ~= expected then
                table.insert(mismatches, `{case.name}\n  expected: {expected}\n  got:      {described}`)
            end
        end

        if #mismatches > 0 then
            error(`{#mismatches} cases differ:\n{table.concat(mismatches, "\n")}`, 0)
        end
    end)
end)
