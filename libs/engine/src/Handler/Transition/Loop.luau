const insert = table.insert

-- One running tween. `step` advances it by one frame and returns whether it keeps running.
export type Job = {
    step: (deltaTime: number) -> boolean,
    stop: () -> (),
}

-- Every running tween of every handler, stepped by one shared loop. A job added during a frame starts on the
-- next one.
local jobs: { Job } = {}
local isLooping = false
-- With the manual clock, the loop does not run, and `advance` steps the jobs instead. Tests use it to check values at
-- exact times.
local isManual = false

-- Steps every job once. A job added while they are stepped waits for the next step. The jobs run inside one `pcall`
-- per frame instead of one per job. A listener that raises an error ends only its own job: the error is reported, that
-- job is stopped, and the frame carries on with the next job.
const function stepAll(deltaTime: number)
    local current = jobs
    -- The next job to step. It moves past a job before the job runs, so a job that raises an error is skipped.
    local cursor = 1

    jobs = {}

    const function stepFromCursor()
        while cursor <= #current do
            local job = current[cursor]

            cursor += 1

            if job.step(deltaTime) then
                insert(jobs, job)
            end
        end
    end

    while true do
        local ok, result = pcall(stepFromCursor)

        if ok then
            return
        end

        current[cursor - 1].stop()
        task.spawn(error, result, 0)
    end
end

-- Runs while any job is left, then stops until the next job is added. It also stops when the manual clock is turned
-- on while it waits for a frame.
const function loop()
    while #jobs > 0 do
        local deltaTime = task.wait()

        if isManual then
            break
        end

        stepAll(deltaTime)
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

return table.freeze({
    add = add,
    setManual = setManual,
    getManual = getManual,
    advance = advance,
})
