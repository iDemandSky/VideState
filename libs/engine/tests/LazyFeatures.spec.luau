const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

local nameCounter = 0

-- A dynamic handler with one number field, on a rule with a name that was never used.
const function createHandler()
    nameCounter += 1

    return VideState.rules.dynamic(VideState.schemas.new({
        alpha = VideState.schemas.float(),
    }), { name = `LazyFeatures{nameCounter}` }).new({
        Idle = { alpha = Vide.source(0) },
        Active = { alpha = Vide.source(1) },
    }, "Idle")
end

describe("handler features made on first use", function()
    it("returns the same function every time one is read", function()
        local handler = createHandler()

        expect(handler.setState).toBe(handler.setState)
        expect(handler.onChange).toBe(handler.onChange)
        expect(handler.animate).toBe(handler.animate)
        expect((handler :: any).missing).toBe(nil)
    end)

    it("changes state and follows the sources with nothing connected", function()
        local handler = createHandler()

        handler.setState("Active")

        expect(handler.currentState()).toBe("Active")
        expect(handler.sources.alpha()).toBe(1)
    end)

    it("gives an onChange connected during onEnter the change that is happening", function()
        local handler = createHandler()
        local received: { any } = {}

        handler.onEnter("Active", function()
            handler.onChange(function(from, to)
                table.insert(received, { from.alpha, to.alpha })
            end)
        end)

        handler.setState("Active")

        expect(#received).toBe(1)
        expect(received[1][1]).toBe(0)
        expect(received[1][2]).toBe(1)
    end)

    it("keeps a feature made after destroy inert", function()
        local handler = createHandler()
        local paused = 0

        handler.destroy()
        handler.onPause(function()
            paused += 1
        end)
        handler.pause()

        expect(paused).toBe(0)
        expect(function()
            handler.setState("Active")
        end).toThrow("setState cannot be called after destroy")
    end)

    it("counts a state change for a transition connected later", function()
        local handler = createHandler()
        local startedAt = 0

        handler.setState("Active")
        handler.onPause(function(time)
            startedAt = time
        end)
        handler.pause()

        expect(startedAt > 0).toBe(true)
        handler.resume()
    end)
end)
