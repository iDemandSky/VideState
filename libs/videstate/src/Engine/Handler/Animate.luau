const Vide = require("../../../packages/roblox/Vide")

const Types = require("../Types")
const Group = require("./Transition/Group")
const State = require("./Transition/State")

-- The `animate` function of a handler: `onTransition` with a Vide source for every field, so a property can
-- be bound to the animated value directly. The sources start at the current state's values and follow the
-- tween of one `onTransition` connection, which takes the same options.
return function <T>(connect: State.ConnectReader<T>, sources: Types.Sources<T>): Types.Animate<T>
    return function(options: Types.TransitionOptions?): (Types.Sources<T>, Types.Disconnect)
        const animated: { [string]: (...unknown) -> unknown } = {}

        for fieldName, source in sources :: { [string]: () -> unknown } do
            animated[fieldName] = Vide.source(source()) :: any
        end

        -- The group of the frame being written. The batch reads it, so no function is made for each frame.
        local frameGroup: Group.Group<T>? = nil
        -- The group whose first frame was written, and how many of its fields move. A field that does not move keeps the value its first frame wrote, so later frames of the same group write only the fields that move.
        local writtenGroup: Group.Group<T>? = nil
        local movingCount = 0
        local movingName: string? = nil

        -- The same as `Group.valueOf` for each field, read inline because it runs for every field on every frame.
        const function writeAll()
            const group = frameGroup :: Group.Group<T>
            const positions = group.positions
            const targets = group.to :: any

            for fieldName, write in animated do
                const position = positions[fieldName]

                write(if position ~= nil then position else targets[fieldName])
            end
        end

        -- Only the fields that move. `positions` holds exactly those.
        const function writeMoving()
            const positions = (frameGroup :: Group.Group<T>).positions

            for fieldName, position in positions do
                animated[fieldName](position)
            end
        end

        const disconnect = connect(function(_from, _to, current)
            const values = current :: { [string]: unknown }

            -- One batch, so a binding that reads several fields runs once per frame.
            Vide.batch(function()
                for fieldName, write in animated do
                    write(values[fieldName])
                end
            end)
        end, options, function(group: Group.Group<T>)
            frameGroup = group

            if group ~= writtenGroup then
                writtenGroup = group
                movingCount = 0
                movingName = nil

                for fieldName in group.positions do
                    movingCount += 1
                    movingName = fieldName
                end

                -- One batch, so a binding that reads several fields runs once per frame.
                Vide.batch(writeAll)
            elseif movingCount == 1 then
                -- A batch only helps when a binding could read several changed fields, so one field is written directly.
                const fieldName = movingName :: string

                animated[fieldName](group.positions[fieldName])
            elseif movingCount > 1 then
                Vide.batch(writeMoving)
            end

            frameGroup = nil
        end)

        return table.freeze(animated) :: any, disconnect
    end
end
