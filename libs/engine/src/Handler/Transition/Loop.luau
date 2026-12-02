const insert = table.insert

-- One running tween. `step` advances it by one frame and returns whether it keeps running. Both functions take the job itself, so a job can share them with every other job of its kind instead of making its own.
export type Job = {
    step: (job: any, deltaTime: number) -> boolean,
    stop: (job: any) -> (),
}

-- Every running tween of every handler, stepped by one shared loop. A job added during a frame starts on the
-- next one.
local jobs: { Job } = {}
local isLooping = false
-- With the manual clock, the loop does not run, and `advance` steps the jobs instead. Tests use it to check values at
-- exact times.
local isManual = false
-- Whether the jobs are being stepped. A job's callback that steps the clock again would compact the list while it is
-- being stepped, so `advance` refuses it.
local isStepping = false

-- Steps every job once. A job added while they are stepped waits for the next step. The jobs run inside one `pcall`
-- per frame instead of one per job. A listener that raises an error ends only its own job: the error is reported, that
-- job is stopped, and the frame carries on with the next job.
const function stepAll(deltaTime: number)
    isStepping = true

    -- The list is compacted in place: a job that keeps running moves down to the next free slot. Jobs that are added
    -- during the frame land after `count`, so they are not stepped until the next frame.
    local count = #jobs
    -- The next job to step. It moves past a job before the job runs, so a job that raises an error is skipped.
    local cursor = 1
    local kept = 0
    local stepping: Job? = nil

    const function stepFromCursor()
        while cursor <= count do
            local job = jobs[cursor]

            cursor += 1
            stepping = job

            if job.step(job, deltaTime) then
                kept += 1
                jobs[kept] = job
            end
        end
    end

    while true do
        local ok, result = pcall(stepFromCursor)

        if ok then
            break
        end

        task.spawn(error, result, 0)

        -- A cleanup that raises an error is reported too, and the frame still carries on.
        const failed = stepping :: Job
        local stopped, stopError = pcall(failed.stop, failed)

        if not stopped then
            task.spawn(error, stopError, 0)
        end
    end

    -- Moves the jobs added during the frame down after the ones that kept running, and clears the slots left over.
    local total = #jobs

    for index = count + 1, total do
        kept += 1
        jobs[kept] = jobs[index]
    end

    for index = kept + 1, total do
        jobs[index] = nil
    end

    isStepping = false
end

-- Runs while any job is left, then stops until the next job is added. It also stops when the manual clock is turned
-- on while it waits for a frame.
const function loop()
    -- The time of a frame is read from the clock, from one step to the next. `task.wait` returns only the time it waited, which leaves out the time the step itself took, so under load every transition would run slower than its duration.
    local last = os.clock()

    while #jobs > 0 do
        task.wait()

        if isManual then
            break
        end

        const now = os.clock()

        stepAll(now - last)
        last = now
    end

    isLooping = false
end

const function startLoop()
    local hasJobs = #jobs > 0
    local canStart = hasJobs and not isLooping and not isManual

    if not canStart then
        return
    end

    isLooping = true
    task.spawn(loop)
end

const function add(job: Job)
    insert(jobs, job)
    startLoop()
end

const function setManual(enabled: boolean)
    isManual = enabled
    startLoop()
end

const function getManual(): boolean
    return isManual
end

-- Steps every running tween by `seconds`, as one frame. Only with the manual clock.
const function advance(seconds: number)
    stepAll(seconds)
end

-- Whether any job is running: a transition, a delay before one, or the hold of a sequence.
const function hasJobs(): boolean
    return #jobs > 0
end

-- Whether the jobs are being stepped right now, which means the caller is a callback of a running transition.
const function isSteppingNow(): boolean
    return isStepping
end

return table.freeze({
    add = add,
    setManual = setManual,
    getManual = getManual,
    advance = advance,
    isStepping = isSteppingNow,
    hasJobs = hasJobs,
})
