const Options = require("./Config/Options")
const Group = require("./Group")
const Loop = require("./Loop")

-- Sends the first frame, then steps the group on the shared loop until it is done. With a delay, the first frame
-- waits until that much scaled time has passed; without one, it is sent at once.
-- `emit` returns how many listeners are still connected, and the tween stops when none are.
-- Stops silently as soon as `isStale` reports that a newer transition replaced this one, or that it was ended.
-- `getRate` scales the time that passes: 0 holds the group, and the first frame is still sent.
-- `onEnd` is called once when the tween ends on its own, with true if the group reached its end.
return function <T>(
    group: Group.Group<T>,
    settings: Options.Settings,
    delay: number,
    getRate: () -> number,
    emit: (alpha: number) -> number,
    isStale: () -> boolean,
    onEnd: (completed: boolean) -> ()
)
    -- Sends the first frame and returns whether the group still has frames to play.
    const function start(): boolean
        local remaining = emit(Group.advance(group, 0))

        if isStale() then
            return false
        end

        if remaining == 0 then
            onEnd(false)

            return false
        end

        if Group.isDone(group) then
            onEnd(true)

            return false
        end

        return true
    end

    -- Settings without a Vide source cannot change, so they are read once here instead of on every frame, and the
    -- group never needs to be configured again.
    const isDynamic = settings.isDynamic
    const fixedSpeed = if isDynamic then 0 else settings.getSpeed()

    const function getSpeed(): number
        if isDynamic then
            return settings.getSpeed()
        end

        return fixedSpeed
    end

    -- Plays one frame and returns whether the group still has frames to play.
    const function advance(deltaTime: number): boolean
        local scaledDelta = deltaTime * getSpeed() * getRate()

        -- A paused transition keeps its values, so the listeners are not called again.
        if scaledDelta > 0 then
            if isDynamic then
                Group.configure(group, settings.getEasing(), settings.getDuration())
            end

            if emit(Group.advance(group, scaledDelta)) == 0 then
                onEnd(false)

                return false
            end
        end

        if not Group.isDone(group) then
            return true
        end

        if not isStale() then
            onEnd(true)
        end

        return false
    end

    local hasDelay = delay > 0
    local started = not hasDelay
    local waited = 0

    if started then
        local hasFrames = start()

        if not hasFrames then
            return
        end
    end

    Loop.add({
        step = function(deltaTime: number): boolean
            if isStale() then
                return false
            end

            if started then
                return advance(deltaTime)
            end

            -- The delay counts scaled time, so a pause or a speed of 0 holds it as well.
            waited += deltaTime * getSpeed() * getRate()

            if waited < delay then
                return true
            end

            started = true

            return start()
        end,
        -- A listener raised an error. The tween ends without reaching its end.
        stop = function()
            if not isStale() then
                onEnd(false)
            end
        end,
    })
end
