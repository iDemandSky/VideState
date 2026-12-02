const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

local nameCounter = 0

-- A static handler with three states, on a rule with a name that was never used.
const function createHandler(metadata: { [string]: any }?)
    nameCounter += 1

    local fullMetadata: { [string]: any } = { name = `Follow{nameCounter}` }

    for key, value in metadata or {} do
        fullMetadata[key] = value
    end

    return VideState.rules.static(VideState.schemas.new({
        alpha = VideState.schemas.float(),
    }), fullMetadata :: any).new({
        Idle = { alpha = 0 },
        Hover = { alpha = 0.5 },
        Pressed = { alpha = 1 },
    }, "Idle")
end

describe("follow", function()
    it("follows a source that holds the state name", function()
        local handler = createHandler()
        local state = Vide.source("Hover")
        local stop = handler.follow(state)

        expect(handler.currentState()).toBe("Hover")

        state("Pressed")
        expect(handler.currentState()).toBe("Pressed")
        expect(handler.sources.alpha()).toBe(1)

        stop()
        state("Idle")
        expect(handler.currentState()).toBe("Pressed")
    end)

    it("maps each value to a state, and nil keeps the current state", function()
        local handler = createHandler()
        local hovered = Vide.source(false)
        local locked = Vide.source(false)

        local stop = handler.follow(hovered, function(isHovered)
            if locked() then
                return nil
            end

            return if isHovered then "Hover" else "Idle"
        end)

        hovered(true)
        expect(handler.currentState()).toBe("Hover")

        locked(true)
        hovered(false)
        expect(handler.currentState()).toBe("Hover")

        -- The map reads `locked`, so changing it applies the current value.
        locked(false)
        expect(handler.currentState()).toBe("Idle")

        stop()
    end)

    it("applies the first value at once and later values as transitions", function()
        VideState.setManualClock(true)

        local handler = createHandler()
        local seen: { boolean } = {}

        local disconnect = handler.onTransition(function(_from, _to, _current, alpha)
            table.insert(seen, alpha >= 1)
        end, { tweenDefault = { duration = 1 } })

        local state = Vide.source("Hover")
        local stop = handler.follow(state)

        -- The first change was instant: one frame at the end.
        expect(#seen).toBe(1)
        expect(seen[1]).toBe(true)

        state("Pressed")
        VideState.advanceClock(0.5)
        expect(seen[#seen]).toBe(false)

        stop()
        disconnect()
        VideState.setManualClock(false)
    end)

    it("does not subscribe the source to what the change's listeners read", function()
        local handler = createHandler()
        local other = Vide.source(0)
        local runs = 0

        local disconnect = handler.onEnter("Pressed", function()
            other()
        end)

        local state = Vide.source("Idle")
        local stop = handler.follow(state, function(name)
            runs += 1

            return name
        end)

        state("Pressed")
        other(1)

        expect(runs).toBe(2)

        stop()
        disconnect()
    end)

    it("replaces the source it followed before", function()
        local handler = createHandler()
        local first = Vide.source("Idle")
        local second = Vide.source("Hover")

        local stopFirst = handler.follow(first)
        local stopSecond = handler.follow(second)

        expect(handler.currentState()).toBe("Hover")

        first("Pressed")
        expect(handler.currentState()).toBe("Hover")

        -- Stopping the replaced one does not stop the current one.
        stopFirst()
        second("Idle")
        expect(handler.currentState()).toBe("Idle")

        stopSecond()
    end)

    it("stops when the handler is destroyed, and does nothing afterwards", function()
        local handler = createHandler()
        local state = Vide.source("Idle")

        handler.follow(state)
        handler.destroy()

        state("Pressed")
        expect(handler.currentState()).toBe("Idle")

        local stop = handler.follow(state)
        stop()
        expect(handler.currentState()).toBe("Idle")
    end)

    it("stops when the Vide scope it was called in is cleaned up", function()
        local handler = createHandler()
        local state = Vide.source("Idle")

        local destroy = Vide.root(function()
            handler.follow(state)
        end)

        state("Hover")
        expect(handler.currentState()).toBe("Hover")

        destroy()
        state("Pressed")
        expect(handler.currentState()).toBe("Hover")
    end)

    it("raises an error at the call for a bad first value, and does not follow", function()
        local handler = createHandler({ allowedTransitions = { Idle = { "Hover" } } })
        local state = Vide.source("Missing")

        expect(function()
            handler.follow(state)
        end).toThrow('follow has an unknown state "Missing"')

        expect(function()
            handler.follow(Vide.source(1) :: any)
        end).toThrow("follow expected a state name or nil, got number")

        expect(function()
            handler.follow(Vide.source("Pressed"))
        end).toThrow('follow cannot change state from "Idle" to "Pressed"')

        state("Hover")
        expect(handler.currentState()).toBe("Idle")
    end)

    it("checks its arguments", function()
        local handler = createHandler()

        expect(function()
            handler.follow("Idle" :: any)
        end).toThrow("follow source must be a function")

        expect(function()
            handler.follow(Vide.source("Idle"), "Hover" :: any)
        end).toThrow("follow toState must be a function")
    end)
end)

describe("handlers made inside a Vide scope", function()
    it("are destroyed when the scope is cleaned up", function()
        local handler: any

        local destroy = Vide.root(function()
            handler = createHandler()
        end)

        handler.setState("Hover")
        destroy()

        expect(function()
            handler.setState("Idle")
        end).toThrow("setState cannot be called after destroy")
    end)

    it("are destroyed when the effect that made them runs again", function()
        local made: { any } = {}
        local trigger = Vide.source(0)

        local destroy = Vide.root(function()
            Vide.effect(function()
                trigger()
                table.insert(made, createHandler())
            end)
        end)

        trigger(1)

        expect(#made).toBe(2)
        expect(VideState.everyHandler.withRule(`Follow{nameCounter - 1}`).count()).toBe(0)
        expect(VideState.everyHandler.withRule(`Follow{nameCounter}`).count()).toBe(1)

        destroy()
        expect(VideState.everyHandler.withRule(`Follow{nameCounter}`).count()).toBe(0)
    end)

    it("are destroyed with the scope when made inside untrack", function()
        local handler: any

        local destroy = Vide.root(function()
            Vide.untrack(function()
                handler = createHandler()
            end)
        end)

        destroy()

        expect(function()
            handler.setState("Idle")
        end).toThrow("setState cannot be called after destroy")
    end)

    it("are not destroyed when made outside a scope", function()
        local handler = createHandler()
        local destroy = Vide.root(function()
            handler.setState("Hover")
        end)

        destroy()
        handler.setState("Idle")

        expect(handler.currentState()).toBe("Idle")
        handler.destroy()
    end)

    it("can still be destroyed by hand first", function()
        local destroy = Vide.root(function()
            local handler = createHandler()

            handler.destroy()
            Vide.cleanup(handler.destroy)
        end)

        destroy()
    end)
end)
