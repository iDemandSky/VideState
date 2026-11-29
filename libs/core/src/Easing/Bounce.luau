const Types = require("../Types")
const Check = require("../Check")
const Make = require("./Make")

const readNumber = Check.readNumber
const MAX_BOUNCES = Check.MAX_BOUNCES
const make = Make.make

-- The highest first bounce that a bounce can have, as a fraction of the distance back toward the start.
const MAX_BOUNCE_HEIGHT = 0.9

const DEFAULT_BOUNCE_HEIGHT = 0.25
const DEFAULT_BOUNCE_COUNT = 3
const DEFAULT_BOUNCE_LOSS = 0.5

const BOUNCE_KEYS: { [string]: boolean } = {
    height = true,
    bounces = true,
    loss = true,
}

type BounceShape = {
    height: number,
    bounces: number,
    loss: number,
}

-- Reads the options of `bounce`. The error level of 3 points at the user's call.
const function readBounceOptions(options: unknown): BounceShape
    if options == nil then
        return {
            height = DEFAULT_BOUNCE_HEIGHT,
            bounces = DEFAULT_BOUNCE_COUNT,
            loss = DEFAULT_BOUNCE_LOSS,
        }
    end

    if type(options) ~= "table" then
        error("bounce options must be a table", 3)
    end

    const fields = options :: { [any]: unknown }

    for key in fields do
        local isKnownKey = BOUNCE_KEYS[key :: any] == true

        if not isKnownKey then
            error(`bounce options has an unknown key {tostring(key)}`, 3)
        end
    end

    const height = readNumber(fields.height, `bounce height must be a number above 0 and at most {MAX_BOUNCE_HEIGHT}`, {
        minimum = 0,
        includesMinimum = false,
        maximum = MAX_BOUNCE_HEIGHT,
        includesMaximum = true,
    })
    const loss = readNumber(fields.loss, "bounce loss must be a number above 0 and below 1", {
        minimum = 0,
        includesMinimum = false,
        maximum = 1,
        includesMaximum = false,
    })
    -- Whole numbers only, so the bounces are read here with an extra check.
    const bouncesValue = fields.bounces
    local bounces = DEFAULT_BOUNCE_COUNT

    if bouncesValue ~= nil then
        const bouncesMessage = `bounce bounces must be a whole number from 1 to {MAX_BOUNCES}`

        if type(bouncesValue) ~= "number" then
            error(bouncesMessage, 3)
        end

        local isWhole = bouncesValue % 1 == 0
        local isAtLeastOne = bouncesValue >= 1
        local isAtMost = bouncesValue <= MAX_BOUNCES

        if not (isWhole and isAtLeastOne and isAtMost) then
            error(bouncesMessage, 3)
        end

        bounces = bouncesValue
    end

    return {
        height = height or DEFAULT_BOUNCE_HEIGHT,
        bounces = bounces,
        loss = loss or DEFAULT_BOUNCE_LOSS,
    }
end

-- A ball that drops onto the target and bounces back up toward the start, `bounces` times, each bounce keeping `1 - loss`
-- of the height of the one before, and ends resting on 1. It is made of parabolas, so it moves like a falling ball:
-- the drop takes one unit of time, and a bounce that rises `h` takes `2 * sqrt(h)` of it, so lower bounces are also
-- shorter. The units are scaled to the duration. It starts at 0 without a jump, and never passes 1.
const function bounce(options: {
    height: number?,
    bounces: number?,
    loss: number?,
}?): Types.CustomEasing
    const shape = readBounceOptions(options)
    const keep = 1 - shape.loss
    const starts: { number } = {}
    const widths: { number } = {}
    const heights: { number } = {}
    local total = 1

    for index = 1, shape.bounces do
        const rise = shape.height * keep ^ (index - 1)
        const width = 2 * math.sqrt(rise)

        starts[index] = total
        widths[index] = width
        heights[index] = rise
        total += width
    end

    return make(function(progress: number): number
        if progress <= 0 then
            return 0
        end

        if progress >= 1 then
            return 1
        end

        const time = progress * total

        if time < 1 then
            return time * time
        end

        for index = 1, shape.bounces do
            const isInBounce = time <= starts[index] + widths[index]

            if isInBounce then
                const half = widths[index] / 2
                const along = (time - starts[index] - half) / half

                return 1 - heights[index] * (1 - along * along)
            end
        end

        return 1
    end)
end

return table.freeze({
    bounce = bounce,
})
