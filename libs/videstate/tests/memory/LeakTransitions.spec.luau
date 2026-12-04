const Lest = require("@Lest")
const Operations = require("../bench/Operations")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")
const countSurvivors = require("./Survivors")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

-- Checks that nothing inside VideState keeps a handler alive once the game lets go of it. Each case makes handlers, keeps them only in a table with weak values, and waits for the collector to free them.
const function dynamicRule()
    return Operations.createRule()
end

local staticRule = VideState.rules.static(VideState.schemas.new({
    opacity = VideState.schemas.float(),
    size = VideState.schemas.udim2(),
}), { name = Operations.uniqueName("LeakStatic") })

const SHARED_STATES = table.freeze({
    Idle = table.freeze({
        opacity = 0,
        size = UDim2.fromScale(0, 0),
    }),
    A = table.freeze({
        opacity = 1,
        size = UDim2.fromScale(1, 1),
    }),
})

describe("handlers with transitions are collected", function()
    it("when a handler is dropped while its transition runs, once the transition ends", function()
        local rule = dynamicRule()

        VideState.setManualClock(true)

        local survivors = countSurvivors(function()
            local handler = rule.new(Operations.createStates(), "Idle")

            handler.animate({ tweenDefault = { duration = 1 } })
            handler.setState("A")

            return handler
        end, function()
            -- The shared loop holds a running transition, so the handlers can only go once it has ended.
            VideState.advanceClock(2)
        end)

        VideState.setManualClock(false)

        expect(survivors).toBe(0)
    end)

    it("when handlers of a static rule that share their states are dropped", function()
        expect(countSurvivors(function()
            local handler = staticRule.new(SHARED_STATES, "Idle")

            handler.animate()
            handler.setState("A", { instant = true })

            return handler
        end)).toBe(0)
    end)

    it("when a handler whose sources are bound in a destroyed Vide root is dropped", function()
        local rule = dynamicRule()

        expect(countSurvivors(function()
            local handler = rule.new(Operations.createStates(), "Idle")
            local destroy = Vide.root(function(destroyRoot)
                Vide.effect(function()
                    handler.sources.opacity()
                    handler.sources.size()
                end)

                return destroyRoot
            end)

            handler.setState("A")
            destroy()

            return handler
        end)).toBe(0)
    end)
end)

describe("the registries let go", function()
    it("of every handler that was collected", function()
        local rule = dynamicRule()
        local before = VideState.everyHandler.count()

        countSurvivors(function()
            return rule.new(Operations.createStates(), "Idle")
        end)

        expect(VideState.everyHandler.count()).toBe(before)
    end)
end)
