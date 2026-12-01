const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const LogService = game:GetService("LogService")

-- Runs a transition whose duration source turns invalid, and returns the VideState warnings it printed.
const function collectWarnings(name: string, enabled: boolean): { string }
    local warnings: { string } = {}
    local connection = LogService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
        local isWarning = kind == Enum.MessageType.MessageWarning

        if isWarning and string.find(message, "VideState: the duration source", 1, true) ~= nil then
            table.insert(warnings, message)
        end
    end)

    VideState.debug.setFallbackWarnings(enabled)
    VideState.setManualClock(true)

    local duration = Vide.source(1)
    local handler = VideState.rules.dynamic(VideState.schemas.new({
        opacity = VideState.schemas.float(),
    }), { name = name }).new({
        Idle = { opacity = Vide.source(0) },
        Active = { opacity = Vide.source(1) },
    }, "Idle")

    handler.onTransition(function() end, { tweenDefault = { duration = duration } })
    handler.setState("Active")
    duration(-5)
    VideState.advanceClock(0.1)
    VideState.advanceClock(0.1)

    -- The log service reports a message on a later frame.
    task.wait(0.2)

    handler.destroy()
    VideState.setManualClock(false)
    VideState.debug.setFallbackWarnings(false)
    connection:Disconnect()

    return warnings
end

describe("fallback warnings", function()
    it("is off by default and can be turned on", function()
        expect(VideState.debug.isFallbackWarnings()).toBe(false)

        VideState.debug.setFallbackWarnings(true)
        expect(VideState.debug.isFallbackWarnings()).toBe(true)

        VideState.debug.setFallbackWarnings(false)
        expect(VideState.debug.isFallbackWarnings()).toBe(false)
    end)

    it("rejects a value that is not a boolean", function()
        expect(function()
            VideState.debug.setFallbackWarnings("yes" :: any)
        end).toThrow("debug.setFallbackWarnings expects a boolean, got string")
    end)

    it("warns once while a source stays invalid", function()
        expect(#collectWarnings("FallbackWarned", true)).toBe(1)
    end)

    it("stays silent when the warnings are off", function()
        expect(#collectWarnings("FallbackSilent", false)).toBe(0)
    end)
end)
