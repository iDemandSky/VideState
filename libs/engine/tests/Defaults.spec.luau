const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("default values", function()
    it("fills in a field that a state leaves out", function()
        local handler = VideState.rule({
            alpha = VideState.withDefault(VideState.float({ min = 0, max = 1 }), 1),
            visible = VideState.boolean(),
        }, { name = "DefaultsFillPanel" }).new({
            Idle = { visible = Vide.source(true) },
            Faded = { visible = Vide.source(true), alpha = Vide.source(0.5) },
        }, "Idle")

        expect(handler.sources.alpha()).toBe(1)

        handler.setState("Faded")

        expect(handler.sources.alpha()).toBe(0.5)

        handler.setState("Idle")

        expect(handler.sources.alpha()).toBe(1)
    end)

    it("tweens from the default to a given value", function()
        VideState.setManualClock(true)

        local handler = VideState.rule({
            alpha = VideState.withDefault(VideState.float(), 1),
        }, { name = "DefaultsTweenPanel" }).new({
            Idle = {},
            Faded = { alpha = Vide.source(0) },
        }, "Idle")

        local seen: { number } = {}

        handler.onTransition(function(_, _, current)
            table.insert(seen, current.alpha)
        end, { tweenDefault = { duration = 1, easing = "linear" } })
        handler.setState("Faded")
        VideState.advanceClock(0.5)

        expect(seen[#seen]).toBe(0.5)

        VideState.setManualClock(false)
    end)

    it("gives each state its own source and does not change the states passed in", function()
        local states = {
            Idle = {},
            Active = {},
        }
        local handler = VideState.rule({
            alpha = VideState.withDefault(VideState.float(), 1),
        }, { name = "DefaultsOwnSourcePanel" }).new(states :: any, "Idle")

        handler.sources.alpha(0.25)
        handler.setState("Active")

        expect(handler.sources.alpha()).toBe(1)
        expect(next(states.Idle)).toBe(nil)
    end)

    it("fills a default of false", function()
        local handler = VideState.rule({
            enabled = VideState.withDefault(VideState.boolean(), false),
            alpha = VideState.float(),
        }, { name = "DefaultsFalsePanel" }).new({
            Idle = { alpha = Vide.source(1) },
            Active = { alpha = Vide.source(0), enabled = Vide.source(true) },
        }, "Idle")

        expect(handler.sources.enabled()).toBe(false)
    end)

    it("still requires a field that has no default", function()
        expect(function()
            VideState.rule({
                alpha = VideState.withDefault(VideState.float(), 1),
                visible = VideState.boolean(),
            }, { name = "DefaultsRequiredPanel" }).new({
                Idle = { visible = Vide.source(true) },
                Active = {},
            }, "Idle")
        end).toThrow("visible")
    end)

    it("works with withDefaults and with extend", function()
        local base = VideState.rule(VideState.withDefaults({
            alpha = VideState.float(),
            scale = VideState.float(),
        }, { alpha = 1, scale = 2 }), { name = "DefaultsBasePanel" })
        local child = VideState.extend(base, {
            rotation = VideState.withDefault(VideState.float(), 0),
        }, { name = "DefaultsChildPanel" })
        local handler = child.new({ Idle = {}, Active = {} }, "Idle")

        expect(handler.sources.alpha()).toBe(1)
        expect(handler.sources.scale()).toBe(2)
        expect(handler.sources.rotation()).toBe(0)
    end)
end)

return nil
