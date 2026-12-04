const Loop = require("./Handler/Transition/Loop")

-- The clock of every transition. Tests turn on the manual clock and step it, so a transition reaches the same values
-- on every run.
const function setManualClock(enabled: boolean)
    if type(enabled) ~= "boolean" then
        error(`setManualClock expects a boolean, got {typeof(enabled)}`, 2)
    end

    Loop.setManual(enabled)
end

const function isManualClock(): boolean
    return Loop.getManual()
end

-- Steps every running transition by `seconds`, as one frame. The time is scaled like a real frame, so pause and the
-- speed still apply.
const function advanceClock(seconds: number)
    if not Loop.getManual() then
        error("advanceClock needs the manual clock. Call setManualClock(true) first", 2)
    end

    -- Stepping again from inside a step would corrupt the frame that is running.
    if Loop.isStepping() then
        error("advanceClock cannot be called from inside a transition callback", 2)
    end

    if type(seconds) ~= "number" then
        error("advanceClock expects a finite non-negative number of seconds", 2)
    end

    local isNotNaN = seconds == seconds
    local isNotNegative = seconds >= 0
    local isNotInfinite = seconds ~= math.huge
    local isValid = isNotNaN and isNotNegative and isNotInfinite

    if not isValid then
        error("advanceClock expects a finite non-negative number of seconds", 2)
    end

    Loop.advance(seconds)
end

const DEFAULT_FRAME_SECONDS = 1 / 60
const DEFAULT_MAX_SECONDS = 60

const function isFinitePositive(value: unknown): boolean
    if type(value) ~= "number" then
        return false
    end

    local isPositive = value > 0
    local isNotInfinite = value ~= math.huge

    return isPositive and isNotInfinite
end

-- Steps the clock in frames of `frameSeconds` until nothing is left to step: no transition, no delay before one, and no hold of a sequence. Returns the time it advanced. Something that never ends, such as a paused handler or a looping sequence, raises an error once `maxSeconds` have passed.
const function advanceClockUntilIdle(frameSeconds: number?, maxSeconds: number?): number
    if not Loop.getManual() then
        error("advanceClockUntilIdle needs the manual clock. Call setManualClock(true) first", 2)
    end

    if Loop.isStepping() then
        error("advanceClockUntilIdle cannot be called from inside a transition callback", 2)
    end

    const isFrameGiven = frameSeconds ~= nil
    const isMaxGiven = maxSeconds ~= nil

    if isFrameGiven and not isFinitePositive(frameSeconds) then
        error("advanceClockUntilIdle expects frameSeconds to be a finite positive number", 2)
    end

    if isMaxGiven and not isFinitePositive(maxSeconds) then
        error("advanceClockUntilIdle expects maxSeconds to be a finite positive number", 2)
    end

    const frame = frameSeconds or DEFAULT_FRAME_SECONDS
    const limit = maxSeconds or DEFAULT_MAX_SECONDS
    local frames = 0

    while Loop.hasJobs() do
        if frames * frame >= limit then
            error(`advanceClockUntilIdle advanced {limit} seconds and a transition is still running. A paused handler or a looping sequence never becomes idle`, 2)
        end

        Loop.advance(frame)
        frames += 1
    end

    return frames * frame
end

return table.freeze({
    setManualClock = setManualClock,
    isManualClock = isManualClock,
    advanceClock = advanceClock,
    advanceClockUntilIdle = advanceClockUntilIdle,
})
