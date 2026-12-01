const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const function createHandler(name: string)
    return VideState.rules.dynamic(VideState.schemas.new({
        opacity = VideState.schemas.float(),
    }), { name = name }).new({
        Idle = { opacity = Vide.source(0) },
        Active = { opacity = Vide.source(1) },
    }, "Idle")
end

describe("easings in transitions", function()
    it("plays a transition with a spring, and ends exactly on the next value", function()
        VideState.setManualClock(true)

        local handler = createHandler("SpringPanel")
        local values: { number } = {}

        handler.onTransition(function(_, _, current)
            table.insert(values, current.opacity)
        end, {
            tweenDefault = {
                duration = 1,
                easing = VideState.spring({ height = 0.3, bounces = 3 }),
            },
        })

        handler.setState("Active")

        local top = 0

        for _ = 1, 20 do
            VideState.advanceClock(0.05)
            top = math.max(top, values[#values])
        end

        -- The spring passed 1 on its way, and the transition ended on 1.
        expect(top > 1).toBe(true)
        expect(values[#values]).toBe(1)

        VideState.setManualClock(false)
    end)

    it("plays a transition with a bounce, and ends exactly on the next value", function()
        VideState.setManualClock(true)

        local handler = createHandler("BouncePanel")
        local values: { number } = {}

        handler.onTransition(function(_, _, current)
            table.insert(values, current.opacity)
        end, {
            tweenDefault = {
                duration = 1,
                easing = VideState.bounce({ height = 0.3, bounces = 3 }),
            },
        })

        handler.setState("Active")

        for _ = 1, 20 do
            VideState.advanceClock(0.05)
            expect(values[#values] <= 1).toBe(true)
        end

        expect(values[#values]).toBe(1)

        VideState.setManualClock(false)
    end)

    it("reads Vide sources for from, to, and alpha, and follows them", function()
        local squared = VideState.easing(function(progress: number): number
            return progress * progress
        end)
        local from = Vide.source(0)
        local to = Vide.source(100)
        local alpha = Vide.source(0.5)

        local destroy, result = Vide.root(function()
            return Vide.derive(function()
                return squared.lerp(from, to, alpha)
            end)
        end)

        expect(result()).toBe(25)

        alpha(1)
        expect(result()).toBe(100)

        to(200)
        from(100)
        alpha(0.5)
        expect(result()).toBe(125)

        destroy()
    end)

    it("plays a transition with a custom easing", function()
        local handler = createHandler("CustomEasingPanel")
        local alphas: { number } = {}

        handler.onTransition(function(_, _, current, alpha)
            table.insert(alphas, alpha)
            expect(current.opacity).toBe(alpha)
        end, {
            tweenDefault = {
                duration = 0.3,
                easing = VideState.easing(function(progress: number): number
                    return progress * progress
                end),
            },
        })

        handler.setState("Active")
        task.wait(0.15)
        handler.finish()

        expect(alphas[#alphas]).toBe(1)

        -- The squared curve stays below the progress, so no frame before the end is ahead of a straight line.
        expect(alphas[1]).toBe(0)
    end)

    it("takes a custom easing from a source", function()
        local handler = createHandler("CustomEasingSourcePanel")
        local easing = Vide.source(VideState.bezier(0.4, 0, 0.2, 1) :: VideState.Easing)
        local last = -1

        handler.onTransition(function(_, _, _, alpha)
            last = alpha
        end, {
            tweenDefault = {
                duration = 0.2,
                easing = easing,
            },
        })

        handler.setState("Active")
        handler.finish()

        expect(last).toBe(1)
    end)

    it("rejects a table that was not made by bezier or easing", function()
        local handler = createHandler("CustomEasingForgedPanel")

        expect(function()
            handler.onTransition(function() end, {
                tweenDefault = {
                    easing = { fn = function(progress: number): number
                        return progress
                    end } :: any,
                },
            })
        end).toThrow("known easing name")
    end)
    it("works as tweenDefault", function()
        local handler = VideState.rules.dynamic(VideState.schemas.new({
            opacity = VideState.schemas.float(),
        }), { name = "TweenSettingsPanel" }).new({
            Idle = { opacity = Vide.source(0) },
            Active = { opacity = Vide.source(1) },
        }, "Idle")

        local disconnect = handler.onTransition(function() end, {
            tweenDefault = VideState.tween({ duration = 0.5, easing = "quadOut" }),
        })

        disconnect()
        handler.destroy()
    end)
end)
