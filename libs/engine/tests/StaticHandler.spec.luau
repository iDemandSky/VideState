const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const LogService = game:GetService("LogService")

const WARNING_PREFIX = "VideState: the states given to VideState.staticHandler"

-- Runs `make`, and returns the warnings about a static handler's states that it printed.
const function collectWarnings(make: () -> ()): { string }
    local warnings: { string } = {}
    const connection = LogService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
        const isOurs = kind == Enum.MessageType.MessageWarning and string.find(message, WARNING_PREFIX, 1, true) ~= nil

        if isOurs then
            table.insert(warnings, message)
        end
    end)

    make()

    -- The log service reports a message on a later frame.
    task.wait(0.2)
    connection:Disconnect()

    return warnings
end

const function buttonStates()
    return {
        Idle = { opacity = 0, size = UDim2.fromScale(1, 1), label = "Play" },
        Hover = { opacity = 1, size = UDim2.fromScale(2, 2), label = "Play!" },
    }
end

describe("VideState.staticHandler", function()
    it("makes a handler whose sources follow the active state and cannot be written", function()
        const handler = VideState.staticHandler(buttonStates(), "Idle")

        expect(handler.currentState()).toBe("Idle")
        expect(handler.sources.opacity()).toBe(0)

        handler.setState("Hover")

        expect(handler.sources.opacity()).toBe(1)
        expect(handler.sources.size()).toBe(UDim2.fromScale(2, 2))
        expect(handler.sources.label()).toBe("Play!")
        expect(function()
            (handler.sources :: any).opacity(0.5)
        end).toThrow(`cannot write to "opacity": the states of a static handler are fixed`)

        handler.destroy()
    end)

    it("tweens like a handler from a rule, and switches the fields that cannot tween", function()
        VideState.setManualClock(true)

        const handler = VideState.staticHandler(buttonStates(), "Idle")
        const animated = handler.animate({ tweenDefault = { duration = 1 } })

        handler.setState("Hover")
        expect(animated.label()).toBe("Play!")

        VideState.advanceClock(0.5)
        expect(animated.opacity()).toBe(0.5)
        expect(animated.size()).toBe(UDim2.fromScale(1.5, 1.5))

        VideState.advanceClockUntilIdle()
        expect(animated.opacity()).toBe(1)

        handler.destroy()
        VideState.setManualClock(false)
    end)

    it("prints no warning when the states match", function()
        const warnings = collectWarnings(function()
            VideState.staticHandler(buttonStates(), "Idle").destroy()
        end)

        expect(#warnings).toBe(0)
    end)

    it("warns once, listing every field that does not match, and fills or ignores fields", function()
        local handler: any
        const warnings = collectWarnings(function()
            handler = (VideState :: any).staticHandler({
                Idle = { opacity = 0, size = UDim2.fromScale(1, 1), part = Instance.new("Folder") },
                Hover = { opacity = "1", extra = 5, part = Instance.new("Folder") },
            }, "Idle")
        end)

        expect(#warnings).toBe(1)

        const message = warnings[1]

        expect(string.find(message, `field "part" holds a value of type Instance in state "Idle"`, 1, true) ~= nil).toBe(true)
        expect(string.find(message, `field "opacity" is of type number in state "Idle" but of type string in state "Hover"`, 1, true) ~= nil).toBe(true)
        expect(string.find(message, `state "Hover" has no value for field "size", so it uses the one of state "Idle"`, 1, true) ~= nil).toBe(true)
        expect(string.find(message, `state "Hover" has a field "extra" that state "Idle" does not have, so it is ignored`, 1, true) ~= nil).toBe(true)

        handler.setState("Hover")
        expect(handler.sources.size()).toBe(UDim2.fromScale(1, 1))
        expect(handler.sources.opacity()).toBe("1")
        expect(handler.sources.extra).toBe(nil)

        handler.destroy()
    end)

    it("checks a table frozen all the way down once for every handler made from it", function()
        const shared = table.freeze({
            Idle = table.freeze({ opacity = 0, label = 1 }),
            Hover = table.freeze({ opacity = 1, label = "a" }),
        })
        local first: any
        local second: any
        const warnings = collectWarnings(function()
            first = (VideState :: any).staticHandler(shared, "Idle")
            second = (VideState :: any).staticHandler(shared, "Idle")
        end)

        expect(#warnings).toBe(1)

        second.setState("Hover")
        expect(first.sources.opacity()).toBe(0)
        expect(second.sources.opacity()).toBe(1)

        first.destroy()
        second.destroy()
    end)

    it("does not change the tables it was given, and copies them", function()
        const nested = { value = 1 }
        const states = {
            Idle = { opacity = 0, data = nested },
            Hover = { opacity = 1, data = nested },
        }
        const handler = VideState.staticHandler(states, "Idle")

        nested.value = 2
        states.Idle.opacity = 0.5

        expect(table.isfrozen(states)).toBe(false)
        expect(handler.sources.opacity()).toBe(0)
        expect(handler.sources.data().value).toBe(1)
        expect(table.isfrozen(handler.sources.data())).toBe(true)

        handler.destroy()
    end)

    it("raises an error for states it cannot use", function()
        expect(function()
            VideState.staticHandler({ Idle = { opacity = 0 } }, "Idle")
        end).toThrow("VideState.staticHandler requires at least 2 states")
        expect(function()
            VideState.staticHandler(buttonStates(), "Missing")
        end).toThrow(`unknown initial state "Missing"`)
        expect(function()
            (VideState :: any).staticHandler({ Idle = { opacity = 0 }, Hover = { opacity = Vide.source(1) } }, "Idle")
        end).toThrow(`state "Hover" field "opacity" is a function. VideState.staticHandler takes plain values, not Vide sources`)
        expect(function()
            (VideState :: any).staticHandler({ Idle = { opacity = 0 }, Hover = 1 }, "Idle")
        end).toThrow(`state "Hover" must be a table of values`)
        expect(function()
            (VideState :: any).staticHandler(5, "Idle")
        end).toThrow("VideState.staticHandler states must be a table, got number")
        expect(function()
            VideState.staticHandler(buttonStates(), "Idle").setState("Missing")
        end).toThrow(`unknown state "Missing"`)
    end)

    it("is labelled VideState.staticHandler in everyHandler", function()
        const handler = VideState.staticHandler(buttonStates(), "Idle")

        expect(VideState.everyHandler.withRule("VideState.staticHandler").count() >= 1).toBe(true)

        handler.destroy()
    end)
end)

return nil
