const Vide = require("../../../packages/roblox/Vide")

const Types = require("../Types")
const Scope = require("../Utils/Scope")

type Disconnect = Types.Disconnect

-- What `follow` needs from its handler.
export type Controls = {
    read getState: () -> string,
    read hasState: (stateName: string) -> boolean,
    -- The reason a change is not allowed, or nil when it is.
    read checkChange: (from: string, to: string) -> string?,
    read isDestroyed: () -> boolean,
    read setState: (stateName: string, options: Types.SetStateOptions?) -> (),
}

export type Follow = {
    read follow: Types.Follow,
    -- Stops the source the handler follows. `destroy` calls it.
    read clear: () -> (),
}

-- Not frozen: a frozen table has read-only fields, which the analyzer does not accept for `SetStateOptions`. `setState` never writes to its options.
const INSTANT: Types.SetStateOptions = { instant = true }

const function doNothing() end

-- The reason a state name from the source cannot be applied, or nil when it can.
const function problemOf(controls: Controls, stateName: unknown): string?
    if type(stateName) ~= "string" then
        return `follow expected a state name or nil, got {typeof(stateName)}`
    end

    if not controls.hasState(stateName) then
        return `follow has an unknown state "{stateName}"`
    end

    const reason = controls.checkChange(Vide.untrack(controls.getState), stateName)

    if reason ~= nil then
        return `follow {reason}`
    end

    return nil
end

-- Makes the `follow` of one handler. A handler follows one source at a time, so a new `follow` stops the one before.
return function(controls: Controls): Follow
    local stopCurrent: (() -> ())? = nil

    const function clear()
        const stop = stopCurrent

        stopCurrent = nil

        if stop ~= nil then
            stop()
        end
    end

    const function follow<V>(source: () -> V, toState: ((value: V) -> string?)?): Disconnect
        if type(source) ~= "function" then
            error("follow source must be a function", 2)
        end

        if toState ~= nil and type(toState) ~= "function" then
            error("follow toState must be a function", 2)
        end

        if controls.isDestroyed() then
            return doNothing
        end

        clear()

        local isFirstRun = true
        -- A problem with the first value is raised at the call to `follow`, after the effect is stopped.
        local firstProblem: string? = nil

        const destroyRoot = Vide.root(function()
            Vide.effect(function()
                const value = source()
                const stateName: unknown = if toState ~= nil then toState(value) else value
                const isFirst = isFirstRun

                isFirstRun = false

                -- nil keeps the current state.
                if stateName == nil then
                    return
                end

                const problem = problemOf(controls, stateName)

                if problem ~= nil then
                    if isFirst then
                        firstProblem = problem

                        return
                    end

                    error(problem, 0)
                end

                -- Untracked, so the listeners that this change runs do not subscribe the effect to what they read. The first value is applied at once, as the initial state is.
                Vide.untrack(function()
                    controls.setState(stateName :: string, if isFirst then INSTANT else nil)
                end)
            end)
        end)

        local isStopped = false

        const function stop()
            if isStopped then
                return
            end

            isStopped = true

            if stopCurrent == stop then
                stopCurrent = nil
            end

            destroyRoot()
        end

        if firstProblem ~= nil then
            stop()
            error(firstProblem, 2)
        end

        stopCurrent = stop
        -- Inside a Vide scope, the handler stops following when the scope is cleaned up.
        Scope.onCleanup(stop)

        return stop
    end

    return table.freeze({
        follow = follow :: any,
        clear = clear,
    })
end
