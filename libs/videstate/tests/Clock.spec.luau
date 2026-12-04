const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const function createHandler(name: string)
    return VideState.rules.dynamic(VideState.schemas.new({
        opacity = VideState.schemas.float(),
    }), { name = name }).new({
        Idle = { opacity = Vide.source(0) },
        Active = { opacity = Vide.source(1) },
    }, "Idle")
end

describe("manual clock", function()
    it("holds every transition until the clock is advanced", function()
        VideState.setManualClock(true)

        local handler = createHandler("ClockHoldPanel")
        local values: { number } = {}

        handler.onTransition(function(_, _, current)
            table.insert(values, current.opacity)
        end, {
            tweenDefault = {
                duration = 1,
            },
        })

        handler.setState("Active")

        -- Real frames pass, but the manual clock does not move the transition.
        task.wait(0.1)

        expect(#values).toBe(1)
        expect(values[1]).toBe(0)

        VideState.advanceClock(0.25)
        expect(values[#values]).toBe(0.25)

        VideState.advanceClock(0.5)
        expect(values[#values]).toBe(0.75)

        VideState.advanceClock(0.25)
        expect(values[#values]).toBe(1)

        VideState.setManualClock(false)
    end)

    it("applies the easing, the speed, and pause to the time it advances", function()
        VideState.setManualClock(true)

        local handler = createHandler("ClockScalePanel")
        local last = -1

        handler.onTransition(function(_, _, current)
            last = current.opacity
        end, {
            tweenDefault = {
                duration = 1,
                easing = "quadIn",
            },
        })

        handler.setState("Active")
        VideState.advanceClock(0.5)
        expect(last).toBe(0.25)

        handler.pause()
        VideState.advanceClock(0.4)
        expect(last).toBe(0.25)

        handler.resume()
        handler.scaleSpeed({ speed = 2 })
        VideState.advanceClock(0.25)
        expect(last).toBe(1)

        VideState.setManualClock(false)
    end)

    it("fires onFinish when the clock reaches the end", function()
        VideState.setManualClock(true)

        local handler = createHandler("ClockFinishPanel")
        local finishes = 0

        handler.onTransition(function() end, {
            tweenDefault = {
                duration = 0.5,
            },
        })
        handler.onFinish(function()
            finishes += 1
        end)

        handler.setState("Active")
        VideState.advanceClock(0.4)
        expect(finishes).toBe(0)

        VideState.advanceClock(0.2)
        expect(finishes).toBe(1)

        VideState.setManualClock(false)
    end)

    it("hands the running transitions back to the real clock", function()
        VideState.setManualClock(true)

        local handler = createHandler("ClockRealPanel")
        local last = -1

        handler.onTransition(function(_, _, current)
            last = current.opacity
        end, {
            tweenDefault = {
                duration = 0.2,
            },
        })

        handler.setState("Active")
        VideState.setManualClock(false)
        expect(VideState.isManualClock()).toBe(false)

        task.wait(0.5)

        expect(last).toBe(1)
    end)

    it("rejects bad arguments and an advance without the manual clock", function()
        expect(function()
            VideState.advanceClock(0.1)
        end).toThrow("needs the manual clock")
        expect(function()
            VideState.setManualClock("yes" :: any)
        end).toThrow("boolean")

        VideState.setManualClock(true)

        expect(function()
            VideState.advanceClock(-1)
        end).toThrow("finite non-negative")
        expect(function()
            VideState.advanceClock(math.huge)
        end).toThrow("finite non-negative")

        VideState.setManualClock(false)
    end)

    it("refuses to step the clock from inside a transition callback", function()
        VideState.setManualClock(true)

        local handler = createHandler("ClockNestedPanel")
        local other = createHandler("ClockNestedOtherPanel")
        local nestedError: string? = nil
        local otherValues: { number } = {}

        handler.onTransition(function(_, _, current)
            -- The first frame is sent by setState, outside the loop, so only a stepped frame tries.
            if current.opacity > 0 and nestedError == nil then
                local ok, message = pcall(VideState.advanceClock, 0.1)

                nestedError = if ok then "no error" else tostring(message)
            end
        end, { tweenDefault = { duration = 1, easing = "linear" } })
        other.onTransition(function(_, _, current)
            table.insert(otherValues, current.opacity)
        end, { tweenDefault = { duration = 1, easing = "linear" } })

        handler.setState("Active")
        other.setState("Active")
        VideState.advanceClock(0.25)

        expect(nestedError).toContain("inside a transition callback")
        -- The frame that was running still stepped the other handler once, by the outer delta only.
        expect(otherValues[#otherValues]).toBe(0.25)

        -- The flag is cleared after the frame, so the next advance works.
        VideState.advanceClock(0.25)

        expect(otherValues[#otherValues]).toBe(0.5)

        VideState.setManualClock(false)
    end)

    it("advances until every handler is idle, through delays and sequence holds", function()
        VideState.setManualClock(true)

        local first = createHandler("UntilIdleFirstPanel")
        local second = createHandler("UntilIdleSecondPanel")
        local finished = 0

        first.onFinish(function()
            finished += 1
        end)
        second.onFinish(function()
            finished += 1
        end)

        local firstValue = first.animate({ tweenDefault = { duration = 0.5 } })
        local secondValue = second.animate({ tweenDefault = { duration = 0.5 } })

        first.setState("Active", { delay = 0.25 })
        second.playSequence({
            { state = "Active", hold = 0.5 },
            { state = "Idle" },
        })

        const advanced = VideState.advanceClockUntilIdle()

        expect(firstValue.opacity()).toBe(1)
        expect(secondValue.opacity()).toBe(0)
        expect(finished).toBe(3)
        -- The sequence takes 0.5 + 0.5 + 0.5 s, in frames of 1/60 s, and each of its steps can start a frame late, because a job added during a frame starts on the next one.
        const isAboutTheSequence = advanced >= 1.5 and advanced < 1.6
        expect(isAboutTheSequence).toBe(true)
        expect(VideState.advanceClockUntilIdle()).toBe(0)

        VideState.setManualClock(false)
    end)

    it("raises an error when something never becomes idle, and checks its arguments", function()
        expect(function()
            VideState.advanceClockUntilIdle()
        end).toThrow("advanceClockUntilIdle needs the manual clock")

        VideState.setManualClock(true)

        expect(function()
            VideState.advanceClockUntilIdle(0)
        end).toThrow("frameSeconds to be a finite positive number")
        expect(function()
            VideState.advanceClockUntilIdle(nil, math.huge)
        end).toThrow("maxSeconds to be a finite positive number")

        local handler = createHandler("UntilIdlePausedPanel")

        handler.onTransition(function() end, { tweenDefault = { duration = 1 } })
        handler.setState("Active")
        handler.pause()

        expect(function()
            VideState.advanceClockUntilIdle(0.1, 2)
        end).toThrow("advanced 2 seconds and a transition is still running")

        handler.resume()
        VideState.advanceClockUntilIdle(0.1)
        handler.destroy()
        VideState.setManualClock(false)
    end)
end)

return nil
