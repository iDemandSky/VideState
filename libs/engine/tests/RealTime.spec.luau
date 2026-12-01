const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("transitions under load", function()
    it("take their own duration when the frames are slow", function()
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            opacity = VideState.schemas.float(),
        }), { name = "RealTimePanel" }).new({
            Idle = { opacity = Vide.source(0) },
            Active = { opacity = Vide.source(1) },
        }, "Idle")
        local finishedAt: number? = nil

        -- Every frame of the transition takes 25 ms of work, as a busy game would.
        local spins = 0

        handler.onTransition(function()
            local began = os.clock()

            while os.clock() - began < 0.025 do
                spins += 1
            end
        end, { tweenDefault = { duration = 0.4 } })
        handler.onFinish(function()
            finishedAt = os.clock()
        end)

        -- Studio's first frames after a start can take over a second, which would end the transition at once.
        for _ = 1, 10 do
            task.wait()
        end

        local startedAt = os.clock()

        handler.setState("Active")

        while finishedAt == nil and os.clock() - startedAt < 5 do
            task.wait()
        end

        expect(finishedAt ~= nil).toBe(true)

        -- With the time of a frame taken from `task.wait`, the work is left out and this transition takes over a second.
        local elapsed = (finishedAt :: number) - startedAt

        expect(spins > 0).toBe(true)
        expect(elapsed < 0.8).toBe(true)
        expect(elapsed > 0.3).toBe(true)

        handler.destroy()
    end)
end)
