const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("videstate", function()
    it("returns every function of the core, the schemas, and the engine", function()
        local names = {
            "schemas",
            "rules",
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

    it("keeps every schema builder and schema function in schemas, and none at the top level", function()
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
            "new",
            "extend",
            "withDefaults",
        }

        for _, name in names do
            expect((VideState.schemas :: any)[name] ~= nil).toBe(true)
        end

        for _, name in { "boolean", "float", "udim2", "withDefault", "schema", "rule" } do
            expect((VideState :: any)[name]).toBe(nil)
        end

        expect(table.isfrozen(VideState.schemas)).toBe(true)
    end)

    it("keeps every rule function in rules, and none at the top level", function()
        for _, name in { "dynamic", "static", "extendDynamic", "extendStatic" } do
            expect((VideState.rules :: any)[name] ~= nil).toBe(true)
        end

        for _, name in { "rule", "dynamicRule", "staticRule", "extend", "extendStatic" } do
            expect((VideState :: any)[name]).toBe(nil)
        end

        expect(table.isfrozen(VideState.rules)).toBe(true)
    end)

    it("does not return the internals of the core package", function()
        expect((VideState :: any).internal).toBe(nil)
    end)

    it("runs a transition that uses a schema, a rule, and a custom easing together", function()
        VideState.setManualClock(true)

        local handler = VideState.rules.dynamic(VideState.schemas.new({
            opacity = VideState.schemas.float(),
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
