-- Counts the handlers that are still alive after the game lets go of them, for the leak tests. Roblox cannot force a collection, so the wait makes garbage every frame to keep the collector moving, and gives up after a number of frames.
const COUNT = 500
const MAX_FRAMES = 600

-- Makes `COUNT` handlers with `make`, drops them, and returns how many are still alive after the wait. `afterDrop` runs once they are dropped, for a case that has to end its transitions first.
const function countSurvivors(make: (index: number) -> any, afterDrop: (() -> ())?): number
    local weak: { [number]: any } = setmetatable({}, { __mode = "v" }) :: any

    for index = 1, COUNT do
        weak[index] = make(index)
    end

    if afterDrop ~= nil then
        afterDrop()
    end

    local left = COUNT

    for _ = 1, MAX_FRAMES do
        task.wait()

        -- Several megabytes of garbage a frame. The collector advances as memory is allocated, so a quiet wait can leave a full cycle unfinished for a long time.
        for _ = 1, 40 do
            local junk = table.create(10000, 0)

            junk[1] = #junk
        end

        left = 0

        for _ in weak do
            left += 1
        end

        if left == 0 then
            break
        end
    end

    return left
end

return countSurvivors
