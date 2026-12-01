const Types = require("../../Types")
const Options = require("./Config/Options")
const Overrides = require("./Config/Overrides")
const Group = require("./Group")

-- What one connection plays for one transition. `ended` is set when it finishes, is finished early, or disconnects. It is also the job that the shared loop steps, so starting a transition makes this one table and the tween group, and no functions: `step` and `stop` are shared by every run and take the run itself.
export type Run<T> = {
    group: Group.Group<T>,
    from: T,
    to: T,
    ended: boolean,
    transition: Types.Transition,

    step: (run: Run<T>, deltaTime: number) -> boolean,
    stop: (run: Run<T>) -> (),
    connection: Connection<T>,
    settings: Options.Settings,
    -- The delay before the first frame, in scaled time, and how much of it has passed.
    delay: number,
    waited: number,
    started: boolean,
    -- Settings without a Vide source cannot change, so their speed is read once.
    fixedSpeed: number,
}

-- Reads the values of a frame straight from the group, so no table is built for it. `animate` and `progress` use it.
export type Reader<T> = (group: Group.Group<T>, alpha: number) -> ()

-- Connects a callback, and optionally a reader that replaces it for the frames. `finish` still calls the callback.
export type ConnectReader<T> = (
    callback: Types.OnTransitionCallback<T>,
    options: Types.TransitionOptions?,
    reader: Reader<T>?
) -> Types.Disconnect

export type Connection<T> = {
    -- Where the connection lives, and what its runs need from the handler. They are kept here once instead of on every run.
    id: number,
    state: State<T>,
    getRate: () -> number,
    settle: Types.SettleTransition,
    callback: Types.OnTransitionCallback<T>,
    reader: Reader<T>?,
    settings: Options.Settings,
    -- Finds the override for a state change. Nil when the connection has no overrides, so it costs nothing then.
    overrides: Overrides.Resolver?,
    -- The last run, and whether it sent a frame. A new transition that starts before this run ends continues from the
    -- run's current value instead of jumping back to the previous state.
    run: Run<T>?,
    sent: boolean,
}

-- What the parts of the transition handling share for one handler.
export type State<T> = {
    connections: { [number]: Connection<T> },
    nextId: number,
    -- Counts the transitions. A running transition is stale once this moves past its own number.
    generation: number,
    startedAt: number?,
    currentTransition: Types.Transition?,
    -- The scale that `scaleSpeed` puts on the running transition. A new transition resets it.
    scale: number,
    -- The scale that `scaleSpeed` keeps for every transition when `once` is false.
    baseScale: number,
    -- The round of the `playSequence` that is starting a transition. 0 when no sequence is.
    round: number,
    -- The kept tween plan of a pair of states, or nil when the states' values can change. A run that starts from its own last value makes its own plan.
    planOf: ((fromState: string, toState: string) -> any)?,
}

const function create<T>(): State<T>
    return {
        connections = {},
        nextId = 0,
        generation = 0,
        startedAt = nil,
        currentTransition = nil,
        scale = 1,
        baseScale = 1,
        round = 0,
        planOf = nil,
    }
end

-- The time the latest transition started. Before the first one, it is the current time.
const function getStartedAt<T>(state: State<T>): number
    return state.startedAt or os.clock()
end

return table.freeze({
    create = create,
    getStartedAt = getStartedAt,
})
