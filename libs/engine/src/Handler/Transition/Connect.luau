const Types = require("../../Types")
const Options = require("./Config/Options")
const Overrides = require("./Config/Overrides")
const State = require("./State")

type Disconnect = Types.Disconnect

-- Creates `onTransition`. A connection keeps its own settings, and a setting it leaves out takes the built-in
-- default.
return function<T>(
    state: State.State<T>,
    stateNames: { string },
    settle: Types.SettleTransition,
    getRate: () -> number
): State.ConnectReader<T>
    -- `onTransition` wraps this function, so an error is raised at the level of its caller.
    return function(
        callback: Types.OnTransitionCallback<T>,
        connectionOptions: Types.TransitionOptions?,
        reader: State.Reader<T>?
    ): Disconnect
        if typeof(callback) ~= "function" then
            error("onTransition callback must be a function", 3)
        end

        local settings = Options.parse(connectionOptions)
        local overrides = Overrides.parse(
            if connectionOptions == nil then nil else connectionOptions.tweenOverrides,
            stateNames,
            settings
        )

        state.nextId += 1

        local id = state.nextId

        state.connections[id] = {
            id = id,
            state = state,
            getRate = getRate,
            settle = settle,
            callback = callback,
            reader = reader,
            settings = settings,
            overrides = overrides,
            run = nil,
            sent = false,
        }

        local connected = true

        return function()
            if not connected then
                return
            end

            connected = false

            local connection = state.connections[id]

            state.connections[id] = nil

            local run = if connection == nil then nil else connection.run

            if run == nil then
                return
            end

            local isPlaying = not run.ended

            -- A connection that leaves in the middle of a transition no longer counts toward its end.
            if isPlaying then
                run.ended = true
                settle(run.transition, false)
            end
        end
    end
end
