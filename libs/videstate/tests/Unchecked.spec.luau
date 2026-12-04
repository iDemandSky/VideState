const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const LogService = game:GetService("LogService")

const WARNING_PREFIX = "VideState: the states given to VideState.handler"

-- Runs `make`, and returns the warnings about a handler's states that it printed.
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
        Idle = { opacity = Vide.source(0), size = Vide.source(UDim2.fromScale(1, 1)) },
        Hover = { opacity = Vide.source(1), size = Vide.source(UDim2.fromScale(2, 2)) },
    }
end

describe("VideState.handler", function()
    it("makes a handler whose sources follow the active state", function()
        const handler = VideState.handler(buttonStates(), "Idle")

        expect(handler.currentState()).toBe("Idle")
        expect(handler.sources.opacity()).toBe(0)

        handler.setState("Hover")

        expect(handler.currentState()).toBe("Hover")
        expect(handler.sources.opacity()).toBe(1)
        expect(handler.sources.size()).toBe(UDim2.fromScale(2, 2))

        handler.destroy()
    end)

    it("tweens like a handler from a rule", function()
        VideState.setManualClock(true)

        const handler = VideState.handler(buttonStates(), "Idle")
        const animated = handler.animate({ tweenDefault = { duration = 1 } })

        handler.setState("Hover")
        VideState.advanceClock(0.5)

        expect(animated.opacity()).toBeCloseTo(0.5, 3)
        expect(animated.size()).toBe(UDim2.fromScale(1.5, 1.5))

        VideState.advanceClock(0.6)

        expect(animated.opacity()).toBe(1)

        handler.destroy()
        VideState.setManualClock(false)
    end)

    it("reads the current value of each source, without checking it", function()
        const states = buttonStates()
        const handler = VideState.handler(states, "Idle")

        states.Hover.opacity(5)
        handler.setState("Hover")

        expect(handler.sources.opacity()).toBe(5)

        handler.destroy()
    end)

    it("prints no warning when the states match", function()
        const warnings = collectWarnings(function()
            VideState.handler(buttonStates(), "Idle").destroy()
            VideState.handler({
                Idle = { label = Vide.source("Idle"), visible = Vide.source(true), font = Vide.source(Enum.Font.Gotham) },
                Busy = { label = Vide.source("Busy"), visible = Vide.source(false), font = Vide.source(Enum.Font.Arial) },
            }, "Idle").destroy()
        end)

        expect(#warnings).toBe(0)
    end)

    it("warns once, listing every field that cannot tween", function()
        local handler: any = nil
        const warnings = collectWarnings(function()
            handler = VideState.handler({
                Idle = {
                    opacity = Vide.source(0),
                    part = Vide.source(Instance.new("Folder")),
                    sequence = Vide.source(NumberSequence.new(0, 1)),
                },
                Hover = {
                    opacity = Vide.source("half") :: any,
                    part = Vide.source(Instance.new("Folder")),
                    sequence = Vide.source(NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.5, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    })),
                },
            }, "Idle")
        end)

        expect(#warnings).toBe(1)

        const message = warnings[1]

        expect(string.find(message, `field "opacity" is of type number in state "Idle" but of type string in state "Hover"`, 1, true) ~= nil).toBe(true)
        expect(string.find(message, `field "part" holds a value of type Instance in state "Idle"`, 1, true) ~= nil).toBe(true)
        expect(string.find(message, `field "sequence" cannot tween from state "Idle" to state "Hover"`, 1, true) ~= nil).toBe(true)

        -- The handler still works, and a field that cannot tween switches.
        handler.setState("Hover")

        expect(handler.sources.opacity()).toBe("half")

        handler.destroy()
    end)

    it("fills a missing field from the initial state and ignores an extra one, with a warning", function()
        local handler: any = nil
        const warnings = collectWarnings(function()
            handler = VideState.handler({
                Idle = { opacity = Vide.source(0), size = Vide.source(UDim2.new()) },
                Hover = { opacity = Vide.source(1), extra = Vide.source(3) } :: any,
            }, "Idle")
        end)

        expect(#warnings).toBe(1)
        expect(string.find(warnings[1], `state "Hover" has no source for field "size", so it uses the one of state "Idle"`, 1, true) ~= nil).toBe(true)
        expect(string.find(warnings[1], `state "Hover" has a field "extra" that state "Idle" does not have`, 1, true) ~= nil).toBe(true)

        handler.setState("Hover")

        expect(handler.sources.size()).toBe(UDim2.new())
        expect(handler.sources.extra).toBeNil()

        handler.destroy()
    end)

    it("accepts nil in an optional source without a warning", function()
        const warnings = collectWarnings(function()
            VideState.handler({
                Idle = { color = Vide.source(nil :: Color3?) },
                Hover = { color = Vide.source(Color3.new(1, 0, 0) :: Color3?) },
            }, "Idle").destroy()
        end)

        expect(#warnings).toBe(0)
    end)

    it("raises an error for states it cannot use", function()
        expect(function()
            VideState.handler("states" :: any, "Idle")
        end).toThrow("VideState.handler states must be a table, got string")

        expect(function()
            VideState.handler({ Idle = { opacity = Vide.source(0) } }, "Idle")
        end).toThrow("VideState.handler requires at least 2 states")

        expect(function()
            VideState.handler(buttonStates(), "Pressed")
        end).toThrow(`unknown initial state "Pressed"`)

        expect(function()
            VideState.handler({ Idle = { opacity = Vide.source(0) }, Hover = { opacity = 1 } } :: any, "Idle")
        end).toThrow(`state "Hover" field "opacity" must be a Vide source`)

        expect(function()
            (VideState.handler :: any)(buttonStates(), "Idle", {})
        end).toThrow("VideState.handler takes only the states and the initial state")
    end)

    it("raises an error for an unknown state in setState", function()
        const handler = VideState.handler(buttonStates(), "Idle")

        expect(function()
            handler.setState("Pressed" :: any)
        end).toThrow(`unknown state "Pressed"`)

        handler.destroy()
    end)

    it("does not change the tables it was given", function()
        const states = {
            Idle = { opacity = Vide.source(0), size = Vide.source(UDim2.new()) },
            Hover = { opacity = Vide.source(1) },
        }

        VideState.handler(states :: any, "Idle").destroy()

        expect(states.Hover.size).toBeNil()
        expect(table.isfrozen(states.Hover)).toBe(false)
    end)

    it("is counted by everyHandler until it is destroyed", function()
        const before = VideState.everyHandler.count()
        const handler = VideState.handler(buttonStates(), "Idle")

        expect(VideState.everyHandler.count()).toBe(before + 1)

        handler.destroy()

        expect(VideState.everyHandler.count()).toBe(before)
    end)
end)
