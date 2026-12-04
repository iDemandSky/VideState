const Types = require("../../Types")
const Group = require("./Group")
const Loop = require("./Loop")
const State = require("./State")

type Run<T> = State.Run<T>

-- Whether the previous run of a connection is still playing, so a new transition continues from its last value.
const function isInterrupted<T>(connection: State.Connection<T>): boolean
    local run = connection.run

    if run == nil then
        return false
    end

    if not connection.sent then
        return false
    end

    local hasEnded = run.ended
    local isDone = Group.isDone(run.group)

    return not hasEnded and not isDone
end

-- Sends one frame to the connection and returns how many listeners are still connected. A connection that was disconnected is no longer in the table, so its run stops.
const function emit<T>(run: Run<T>, alpha: number): number
    const connection = run.connection

    if connection.state.connections[connection.id] ~= connection then
        return 0
    end

    connection.sent = true

    const reader = connection.reader

    if reader ~= nil then
        reader(run.group, alpha)
    else
        connection.callback(run.from, run.to, Group.snapshot(run.group), alpha, run.transition.round)
    end

    return 1
end

-- Whether a newer transition replaced this one, or the run was ended.
const function isStale<T>(run: Run<T>): boolean
    const isReplaced = run.connection.state.generation ~= run.transition.generation

    return isReplaced or run.ended
end

-- Ends the run once, with `completed` true if it reached its end.
const function finish<T>(run: Run<T>, completed: boolean)
    run.ended = true
    run.connection.settle(run.transition, completed)
end

const function getSpeed<T>(run: Run<T>): number
    if run.settings.isDynamic then
        return run.settings.getSpeed()
    end

    return run.fixedSpeed
end

-- Sends the first frame and returns whether the group still has frames to play. `elapsed` is the scaled time the transition has already played, which is more than 0 when a delay ended partway through a frame.
const function begin<T>(run: Run<T>, elapsed: number): boolean
    const settings = run.settings

    -- Settings that are sources may have changed during the delay.
    if elapsed > 0 and settings.isDynamic then
        Group.configure(run.group, settings.getEasing(), settings.getDuration())
    end

    const remaining = emit(run, Group.advance(run.group, elapsed))

    if isStale(run) then
        return false
    end

    if remaining == 0 then
        finish(run, false)

        return false
    end

    if Group.isDone(run.group) then
        finish(run, true)

        return false
    end

    return true
end

-- Plays one frame and returns whether the group still has frames to play. It runs for every run on every frame, so the speed is read inline.
const function advance<T>(run: Run<T>, deltaTime: number): boolean
    const settings = run.settings
    const isDynamic = settings.isDynamic
    const speed = if isDynamic then settings.getSpeed() else run.fixedSpeed
    const scaledDelta = deltaTime * speed * run.connection.getRate()
    const group = run.group

    -- A paused transition keeps its values, so the listeners are not called again.
    if scaledDelta > 0 then
        if isDynamic then
            Group.configure(group, settings.getEasing(), settings.getDuration())
        end

        if emit(run, Group.advance(group, scaledDelta)) == 0 then
            finish(run, false)

            return false
        end
    end

    if not group.complete then
        return true
    end

    if not isStale(run) then
        finish(run, true)
    end

    return false
end

-- One step of the shared loop. With a delay, the first frame waits until that much scaled time has passed.
const function step<T>(run: Run<T>, deltaTime: number): boolean
    if isStale(run) then
        return false
    end

    if run.started then
        return advance(run, deltaTime)
    end

    -- The delay counts scaled time, so a pause or a speed of 0 holds it as well.
    run.waited += deltaTime * getSpeed(run) * run.connection.getRate()

    if run.waited < run.delay then
        return true
    end

    run.started = true

    -- The time past the delay belongs to the transition, so a delay that ends partway through a frame does not lose the rest of it.
    return begin(run, run.waited - run.delay)
end

-- A listener raised an error. The run ends without reaching its end.
const function stop<T>(run: Run<T>)
    if not isStale(run) then
        finish(run, false)
    end
end

-- Starts the run of one connection for a transition. It sends the first frame now, unless there is a delay, and joins the shared loop while it has frames left.
const function play<T>(
    state: State.State<T>,
    transition: Types.Transition,
    connection: State.Connection<T>,
    from: T,
    to: T,
    instant: boolean,
    fromState: string,
    toState: string,
    extraDelay: number
)
    -- The override for this state change replaces the settings of the connection. Settings are picked when the
    -- transition starts, and a source inside them is still read every frame.
    const override = if connection.overrides == nil then nil else connection.overrides(fromState, toState)
    const settings = override or connection.settings
    -- The table is built here, once, instead of on every frame.
    const interrupted = isInterrupted(connection)
    const start = if interrupted then Group.snapshot((connection.run :: Run<T>).group) else from
    -- A kept plan fits only a run that starts from the state's own values.
    const planOf = state.planOf
    const plan = if planOf ~= nil and not interrupted then planOf(fromState, toState) else nil
    -- A duration of 0 sends one frame with the next values and an alpha of 1, then ends.
    const duration = if instant then 0 else settings.getDuration()
    -- An instant transition ignores the delay as well. The delay of `setState` adds to the connection's own.
    const delay = if instant then 0 else settings.getDelay() + extraDelay
    const isDynamic = settings.isDynamic

    const run: Run<T> = {
        group = Group.create(start, to, settings.getEasing(), duration, plan),
        from = from,
        to = to,
        ended = false,
        transition = transition,
        step = step,
        stop = stop,
        connection = connection,
        settings = settings,
        delay = delay,
        waited = 0,
        started = delay <= 0,
        fixedSpeed = if isDynamic then 0 else settings.getSpeed(),
    }

    connection.run = run

    if run.started and not begin(run, 0) then
        return
    end

    Loop.add(run)
end

-- Creates the function that `setState` calls to start a transition on every connection.
return function <T>(
    state: State.State<T>,
    settle: Types.SettleTransition
): Types.StartTransition<T>
    return function(from: T, to: T, instant: boolean, fromState: string, toState: string, extraDelay: number)
        state.generation += 1
        state.startedAt = os.clock()
        state.scale = 1

        -- A connection added during a transition receives updates from the next transition.
        local ids: { number } = {}

        for id in state.connections do
            table.insert(ids, id)
        end

        -- One extra count holds the transition open until every connection has started, so it cannot end while
        -- they are being started. A transition with no connections ends right away.
        local transition: Types.Transition = {
            generation = state.generation,
            round = state.round,
            pending = #ids + 1,
            completed = false,
            fired = false,
        }

        state.currentTransition = transition

        for _, id in ids do
            local connection = state.connections[id]

            if connection == nil then
                settle(transition, false)

                continue
            end

            play(state, transition, connection, from, to, instant, fromState, toState, extraDelay)
        end

        settle(transition, false)
    end
end
