const Types = require("../Types")
const State = require("@self/State")
const Connect = require("@self/Connect")
const Start = require("@self/Start")

export type Transition<T> = {
    -- Listens for transitions. Each connection can override the tween settings of the handler.
    read onTransition: Types.ConnectTransition<T>,
    -- `onTransition` with a reader for the frames. `animate` and `progress` use it, and it is not public.
    read connectReader: State.ConnectReader<T>,
    -- Starts a transition on every connection. `setState` calls it.
    read emit: Types.StartTransition<T>,
    -- Stops every running transition without another frame, and removes every connection. `destroy` calls it.
    read stop: () -> (),
}

-- The `onTransition` event of a handler: it tweens between the states, and one connection plays its own tween.
-- `getRate` scales the time that passes, and `settle` counts a connection of a transition as ended.
return function <T>(
    state: State.State<T>,
    stateNames: { string },
    getRate: () -> number,
    settle: Types.SettleTransition
): Transition<T>
    const connect = Connect(state, stateNames, settle, getRate)

    local transition: Transition<T> = {
        onTransition = function(callback: Types.OnTransitionCallback<T>, options: Types.TransitionOptions?): Types.Disconnect
            return connect(callback, options, nil)
        end,
        connectReader = connect,
        emit = Start(state, settle),
        stop = function()
            -- A new generation makes every running loop stale, so each one stops on its next frame.
            state.generation += 1
            state.currentTransition = nil
            table.clear(state.connections)
        end,
    }

    return table.freeze(transition)
end
