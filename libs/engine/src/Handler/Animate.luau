const Vide = require("../../packages/roblox/Vide")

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

        -- The same as `Group.valueOf` for each field, read inline because it runs for every field on every frame.
        const function writeFrame()
            const group = frameGroup :: Group.Group<T>
            const positions = group.positions
            const targets = group.to :: any

            for fieldName, write in animated do
                const position = positions[fieldName]

                write(if position ~= nil then position else targets[fieldName])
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
            Vide.batch(writeFrame)
            frameGroup = nil
        end)

        return table.freeze(animated) :: any, disconnect
    end
end
