const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("videstate", function()
    it("returns every builder and function of the three packages", function()
        local names = {
            "boolean",
            "enum",
            "float",
            "integer",
            "optional",
            "union",
            "withDefault",
            "string",
            "table",
            "record",
            "color3",
            "numberRange",
            "numberSequence",
            "colorSequence",
            "udim",
            "udim2",
            "vector2",
            "schema",
            "rule",
            "dynamicRule",
            "extend",
            "staticRule",
            "extendStatic",
            "bezier",
            "spring",
            "bounce",
            "easing",
            "tween",
            "setReducedMotion",
            "isReducedMotion",
            "setManualClock",
            "isManualClock",
            "advanceClock",
            "everyHandler",
            "info",
            "debug",
        }

        for _, name in names do
            expect(VideState[name] ~= nil).toBe(true)
        end
    end)

    it("does not return the internals of the core package", function()
        expect((VideState :: any).internal).toBe(nil)
    end)

    it("runs a transition that uses a schema, a rule, and a custom easing together", function()
        VideState.setManualClock(true)

        local handler = VideState.dynamicRule(VideState.schema.new({
            opacity = VideState.float(),
        }), { name = "UmbrellaPanel" }).new({
            Idle = { opacity = Vide.source(0) },
            Active = { opacity = Vide.source(1) },
        }, "Idle")
        local last = 0

        handler.onTransition(function(_, _, current)
            last = current.opacity
        end, {
            tweenDefault = VideState.tween({
                duration = 1,
                easing = VideState.bounce({ height = 0.3 }),
            }),
        })

        handler.setState("Active")

        for _ = 1, 20 do
            VideState.advanceClock(0.05)
        end

        expect(last).toBe(1)

        VideState.setManualClock(false)
    end)

    it("shares the fallback warning switch with the engine", function()
        VideState.debug.setFallbackWarnings(true)
        expect(VideState.debug.isFallbackWarnings()).toBe(true)
        VideState.debug.setFallbackWarnings(false)
        expect(VideState.debug.isFallbackWarnings()).toBe(false)
    end)
end)
