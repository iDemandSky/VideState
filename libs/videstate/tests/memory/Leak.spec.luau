const Lest = require("@Lest")
const Operations = require("../bench/Operations")
const countSurvivors = require("./Survivors")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

-- Checks that nothing inside VideState keeps a handler alive once the game lets go of it. Each case makes handlers, keeps them only in a table with weak values, and waits for the collector to free them.
const function dynamicRule()
    return Operations.createRule()
end

describe("handlers are collected", function()
    it("when a handler that was never used is dropped", function()
        local rule = dynamicRule()

        expect(countSurvivors(function()
            return rule.new(Operations.createStates(), "Idle")
        end)).toBe(0)
    end)

    it("when a handler with every kind of connection is dropped without destroy", function()
        local rule = dynamicRule()

        expect(countSurvivors(function()
            local handler = rule.new(Operations.createStates(), "Idle")

            handler.onChange(function() end)
            handler.onEnter("A", function() end)
            handler.onExit("A", function() end)
            handler.onPause(function() end)
            handler.onFinish(function() end)
            handler.onTransition(function() end)
            handler.animate()
            handler.progress()
            handler.setState("A", { instant = true })

            return handler
        end)).toBe(0)
    end)

    it("when a destroyed handler is dropped, with a transition that was running", function()
        local rule = dynamicRule()

        expect(countSurvivors(function()
            local handler = rule.new(Operations.createStates(), "Idle")

            handler.animate({ tweenDefault = { duration = 1000 } })
            handler.setState("A")
            handler.destroy()

            return handler
        end)).toBe(0)
    end)
end)
