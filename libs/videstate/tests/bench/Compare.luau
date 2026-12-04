const Vide = require("@packages/Vide")
const Operations = require("./Operations")
const VideState = require("@VideState")

-- Compares VideState with the animation code a developer would write by hand for the same job: many components that
-- each move two Vide sources (a number and a UDim2) from one state to another over the same duration, with a linear
-- easing. The hand-written side is the best case for hand-written code. It has one shared loop, no easing choice, no
-- delay, no pause, no interrupted-transition handling, and no validation, so it does less than VideState does.
--
-- Both sides are stepped directly with the same delta, instead of waiting for real frames, because Studio caps the
-- frame rate. Both write the same sources every step.
const REPEATS = 3
const STEPS = 30
const STEP_TIME = 1 / 60
-- Far longer than the steps, so every transition is still running when the last one is measured.
const DURATION = 100

const STATE_NAMES = { "Idle", "A", "B", "C" }

type Result = {
    create: number,
    start: number,
    frame: number,
}

local nameCounter = 0

const function median(values: { number }): number
    local sorted = table.clone(values)

    table.sort(sorted)

    return sorted[(#sorted + 1) // 2]
end

const function toMilliseconds(seconds: number): number
    return seconds * 1000
end

-- ## VideState

const function createStates()
    local states = {}

    for index, name in STATE_NAMES do
        states[name] = {
            opacity = Vide.source(index - 1),
            size = Vide.source(UDim2.fromScale(index - 1, index - 1)),
        }
    end

    return states
end

-- The plain values of the states, for a static rule.
const function staticStates()
    local states = {}

    for index, name in STATE_NAMES do
        states[name] = { opacity = index - 1, size = UDim2.fromScale(index - 1, index - 1) }
    end

    return states
end

-- Times VideState with a dynamic rule, whose states are Vide sources, or with a static rule, whose states are plain
-- values given to each handler. The rule is made before the timing starts, because a game makes it once.
const function measureRule(count: number, isStatic: boolean): Result
    nameCounter += 1

    local fields = {
        opacity = VideState.schemas.float(),
        size = VideState.schemas.udim2(),
    }
    local rule: any = if isStatic
        then VideState.rules.static(VideState.schemas.new(fields), { name = `BenchCompare{nameCounter}` })
        else VideState.rules.dynamic(VideState.schemas.new(fields), { name = `BenchCompare{nameCounter}` })

    VideState.setManualClock(true)

    local handlers = {}
    local followers = {}
    local createBegin = os.clock()

    for _ = 1, count do
        local handler = if isStatic then rule.new(staticStates(), "Idle") else rule.new(createStates(), "Idle")
        local animated = handler.animate({ tweenDefault = { duration = DURATION, easing = "linear" } })

        table.insert(handlers, handler)
        table.insert(followers, animated.opacity)
    end

    local create = toMilliseconds(os.clock() - createBegin)
    local startBegin = os.clock()

    for _, handler in handlers do
        handler.setState("A")
    end

    local start = toMilliseconds(os.clock() - startBegin)
    local frames: { number } = {}

    for _ = 1, STEPS do
        local begin = os.clock()

        VideState.advanceClock(STEP_TIME)
        table.insert(frames, toMilliseconds(os.clock() - begin))
    end

    -- A round is only worth reading if the transitions really ran.
    assert(followers[1]() > 0, "the VideState transitions did not run")

    for _, handler in handlers do
        handler.destroy()
    end

    VideState.setManualClock(false)

    return { create = create, start = start, frame = median(frames) }
end

const function measureVideState(count: number): Result
    return measureRule(count, false)
end

const function measureStatic(count: number): Result
    return measureRule(count, true)
end

-- ## By hand

type Item = {
    opacity: Vide.Source<number>,
    size: Vide.Source<UDim2>,
    state: string,
    fromOpacity: number,
    toOpacity: number,
    fromSize: UDim2,
    toSize: UDim2,
    elapsed: number,
}

const function measureByHand(count: number): Result
    -- Plain values for the states, because a hand-written version would not wrap them in sources.
    local states = {}

    for index, name in STATE_NAMES do
        states[name] = { opacity = index - 1, size = UDim2.fromScale(index - 1, index - 1) }
    end

    local items: { Item } = {}
    local active: { Item } = {}
    local createBegin = os.clock()

    for _ = 1, count do
        table.insert(items, {
            opacity = Vide.source(0),
            size = Vide.source(UDim2.fromScale(0, 0)),
            state = "Idle",
            fromOpacity = 0,
            toOpacity = 0,
            fromSize = UDim2.fromScale(0, 0),
            toSize = UDim2.fromScale(0, 0),
            elapsed = 0,
        })
    end

    local create = toMilliseconds(os.clock() - createBegin)
    local startBegin = os.clock()

    for _, item in items do
        const target = states.A

        item.state = "A"
        item.fromOpacity = item.opacity()
        item.fromSize = item.size()
        item.toOpacity = target.opacity
        item.toSize = target.size
        item.elapsed = 0

        table.insert(active, item)
    end

    local start = toMilliseconds(os.clock() - startBegin)

    -- One shared loop that moves every running item and removes the ones that have finished.
    const function step(delta: number)
        local index = 1

        while index <= #active do
            const item = active[index]

            item.elapsed += delta

            const alpha = math.min(item.elapsed / DURATION, 1)

            item.opacity(item.fromOpacity + (item.toOpacity - item.fromOpacity) * alpha)
            item.size(item.fromSize:Lerp(item.toSize, alpha))

            if alpha >= 1 then
                active[index] = active[#active]
                active[#active] = nil
            else
                index += 1
            end
        end
    end

    local frames: { number } = {}

    for _ = 1, STEPS do
        local begin = os.clock()

        step(STEP_TIME)
        table.insert(frames, toMilliseconds(os.clock() - begin))
    end

    assert(items[1].opacity() > 0, "the hand-written transitions did not run")

    return { create = create, start = start, frame = median(frames) }
end

const function summarize(measure: (number) -> Result, count: number): Result
    local creates, starts, frames = {}, {}, {}

    for _ = 1, REPEATS do
        -- The garbage of the round before would be collected during this one and slow it down, so wait for the heap
        -- to settle first. Without it, whichever side runs second at 10,000 components looked several times slower.
        Operations.memoryNow()

        const result = measure(count)

        table.insert(creates, result.create)
        table.insert(starts, result.start)
        table.insert(frames, result.frame)
    end

    return { create = median(creates), start = median(starts), frame = median(frames) }
end

-- Runs every side for one count of components and prints a `[bench]` line for each. Each count has its own spec file,
-- because the waits for the heap make one file of all three too long for Lest's deadline.
const function run(count: number)
    -- Garbage that an earlier suite left behind would slow the rounds.
    Operations.memoryNow()

    -- One small round of each first, so the first measured round does not pay for warming up.
    measureVideState(100)
    measureStatic(100)
    measureByHand(100)

    const videState = summarize(measureVideState, count)
    const static = summarize(measureStatic, count)
    const byHand = summarize(measureByHand, count)

    for _, entry in { { "VideState", videState }, { "VideState static", static }, { "by hand", byHand } } do
        const result: Result = entry[2]

        print(
            string.format(
                "[bench] compare, %s, %d components: create %.1f ms, start %.1f ms, frame %.3f ms",
                entry[1],
                count,
                result.create,
                result.start,
                result.frame
            )
        )
    end

    print(
        string.format(
            "[bench] compare, %d components: VideState frame is %.1fx the hand-written frame",
            count,
            videState.frame / byHand.frame
        )
    )
end

return table.freeze({
    run = run,
})
