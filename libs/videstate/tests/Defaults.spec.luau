const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("default values", function()
    it("fills in a field that a state leaves out", function()
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float({ min = 0, max = 1 }), 1),
            visible = VideState.schemas.boolean(),
        }), { name = "DefaultsFillPanel" }).new({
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

        local handler = VideState.rules.dynamic(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
        }), { name = "DefaultsTweenPanel" }).new({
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

    it("shares one source for the default between the states that use it", function()
        local states = {
            Idle = {},
            Active = {},
        }
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
        }), { name = "DefaultsSharedPanel" }).new(states :: any, "Idle")

        expect(handler.defaults.alpha()).toBe(1)

        handler.defaults.alpha(0.25)

        expect(handler.sources.alpha()).toBe(0.25)

        handler.setState("Active")

        expect(handler.sources.alpha()).toBe(0.25)
        expect(next(states.Idle)).toBe(nil)
    end)

    it("does not share the default between handlers or with a state that sets the field", function()
        local rule = VideState.rules.dynamic(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
        }), { name = "DefaultsSeparatePanel" })
        local own = Vide.source(0.5)
        local first = rule.new({ Idle = {}, Active = { alpha = own } }, "Idle")
        local second = rule.new({ Idle = {}, Active = { alpha = own } }, "Idle")

        first.defaults.alpha(0.1)

        expect(second.defaults.alpha()).toBe(1)

        first.setState("Active")

        expect(first.sources.alpha()).toBe(0.5)
    end)

    it("has no default source for a field that every state sets", function()
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
        }), { name = "DefaultsUnusedPanel" }).new({
            Idle = { alpha = Vide.source(0) },
            Active = { alpha = Vide.source(1) },
        }, "Idle")

        expect(handler.defaults.alpha).toBe(nil)
    end)

    it("fills a default of false", function()
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            enabled = VideState.schemas.withDefault(VideState.schemas.boolean(), false),
            alpha = VideState.schemas.float(),
        }), { name = "DefaultsFalsePanel" }).new({
            Idle = { alpha = Vide.source(1) },
            Active = { alpha = Vide.source(0), enabled = Vide.source(true) },
        }, "Idle")

        expect(handler.sources.enabled()).toBe(false)
    end)

    it("still requires a field that has no default", function()
        expect(function()
            VideState.rules.dynamic(VideState.schemas.new({
                alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
                visible = VideState.schemas.boolean(),
            }), { name = "DefaultsRequiredPanel" }).new({
                Idle = { visible = Vide.source(true) },
                Active = {},
            }, "Idle")
        end).toThrow("visible")
    end)

    it("works with withDefaults and with extend", function()
        local base = VideState.rules.dynamic(VideState.schemas.withDefaults(VideState.schemas.new({
            alpha = VideState.schemas.float(),
            scale = VideState.schemas.float(),
        }), { alpha = 1, scale = 2 }), { name = "DefaultsBasePanel" })
        local child = VideState.rules.extendDynamic(base, VideState.schemas.new({
            rotation = VideState.schemas.withDefault(VideState.schemas.float(), 0),
        }), { name = "DefaultsChildPanel" })
        local handler = child.new({ Idle = {}, Active = {} }, "Idle")

        expect(handler.sources.alpha()).toBe(1)
        expect(handler.sources.scale()).toBe(2)
        expect(handler.sources.rotation()).toBe(0)
    end)
end)

return nil
