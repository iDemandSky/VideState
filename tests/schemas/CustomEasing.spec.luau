const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const function createHandler(name: string)
    return VideState.rule({
        opacity = VideState.float(),
    }, { name = name }).new({
        Idle = { opacity = Vide.source(0) },
        Active = { opacity = Vide.source(1) },
    }, "Idle")
end

describe("custom easing", function()
    it("makes a bezier that matches the CSS curves", function()
        -- cubic-bezier(0, 0, 1, 1) is a straight line.
        local linear = VideState.bezier(0, 0, 1, 1)
        expect(math.abs(linear.fn(0.25) - 0.25) < 0.001).toBe(true)
        expect(math.abs(linear.fn(0.8) - 0.8) < 0.001).toBe(true)

        -- cubic-bezier(0.25, 0.1, 0.25, 1) is CSS `ease`, which is 0.8024 at 0.5.
        local ease = VideState.bezier(0.25, 0.1, 0.25, 1)
        expect(ease.fn(0)).toBe(0)
        expect(ease.fn(1)).toBe(1)
        expect(math.abs(ease.fn(0.5) - 0.8024) < 0.002).toBe(true)
    end)

    it("overshoots when a vertical control leaves 0 to 1", function()
        local back = VideState.bezier(0.34, 1.56, 0.64, 1)
        local highest = 0

        for step = 1, 99 do
            highest = math.max(highest, back.fn(step / 100))
        end

        expect(highest > 1).toBe(true)
    end)

    it("rejects a bezier with controls that cannot be solved", function()
        expect(function()
            VideState.bezier(-0.1, 0, 0.5, 1)
        end).toThrow("between 0 and 1")
        expect(function()
            VideState.bezier(0, 0, 1.5, 1)
        end).toThrow("between 0 and 1")
        expect(function()
            VideState.bezier(0, 0, 0 / 0, 1)
        end).toThrow("finite")
    end)

    it("wraps a function and checks it", function()
        local squared = VideState.easing(function(progress: number): number
            return progress * progress
        end)
        expect(squared.fn(0.5)).toBe(0.25)

        expect(function()
            VideState.easing("quadIn" :: any)
        end).toThrow("function")
        expect(function()
            VideState.easing(function(): number
                return 0 / 0
            end)
        end).toThrow("finite")
    end)

    it("makes a spring that starts at 0, rises without a jump, and ends on 1", function()
        for _, bounces in { 1, 2, 3, 5 } do
            local spring = VideState.spring({ height = 0.2, bounces = bounces })

            expect(spring.fn(0)).toBe(0)
            expect(spring.fn(1)).toBe(1)
            expect(math.abs(spring.fn(0.99) - 1) < 0.01).toBe(true)

            -- It does not jump at the start: the first thousandth of the time moves it very little.
            expect(spring.fn(0.001) < 0.01).toBe(true)
        end
    end)

    it("sets how high the first bounce goes with height", function()
        for _, bounces in { 1, 2, 3, 5 } do
            for _, height in { 0.05, 0.1, 0.2, 0.35, 0.5 } do
                local spring = VideState.spring({ height = height, bounces = bounces })
                local top = 0

                for step = 1, 3999 do
                    top = math.max(top, spring.fn(step / 4000))
                end

                -- The highest point is the first bounce, 1 plus the height.
                expect(math.abs(top - (1 + height)) < 0.004).toBe(true)
            end
        end
    end)

    it("sets how many times it bounces with bounces, each bounce lower than the last", function()
        for _, bounces in { 1, 2, 3, 5, 8 } do
            local spring = VideState.spring({ height = 0.3, bounces = bounces })
            local peaks: { number } = {}
            local samples: { number } = {}

            for step = 0, 8000 do
                table.insert(samples, spring.fn(step / 8000))
            end

            for index = 2, #samples - 1 do
                local isAbove = samples[index] > samples[index - 1]
                local isPeak = isAbove and samples[index] >= samples[index + 1]

                if isPeak and samples[index] > 1.0001 then
                    table.insert(peaks, samples[index] - 1)
                end
            end

            expect(#peaks).toBe(bounces)

            for index = 2, #peaks do
                expect(peaks[index] < peaks[index - 1]).toBe(true)
            end
        end
    end)

    it("sets how much height each bounce loses with loss", function()
        for _, loss in { 0.2, 0.5, 0.8 } do
            local spring = VideState.spring({ height = 0.3, bounces = 5, loss = loss })
            local peaks: { number } = {}
            local samples: { number } = {}

            for step = 0, 8000 do
                table.insert(samples, spring.fn(step / 8000))
            end

            for index = 2, #samples - 1 do
                local isAbove = samples[index] > samples[index - 1]
                local isPeak = isAbove and samples[index] >= samples[index + 1]

                if isPeak and samples[index] > 1.0001 then
                    table.insert(peaks, samples[index] - 1)
                end
            end

            expect(#peaks).toBe(5)

            -- Each bounce keeps 1 - loss of the one before. The last one is cut a little by the end of the curve.
            for index = 2, 4 do
                local kept = peaks[index] / peaks[index - 1]

                expect(math.abs(kept - (1 - loss)) < 0.03).toBe(true)
            end
        end
    end)

    it("keeps the height of the first bounce whatever the loss is", function()
        for _, loss in { 0.1, 0.5, 0.9 } do
            local spring = VideState.spring({ height = 0.25, bounces = 3, loss = loss })
            local top = 0

            for step = 1, 3999 do
                top = math.max(top, spring.fn(step / 4000))
            end

            expect(math.abs(top - 1.25) < 0.004).toBe(true)
            expect(spring.fn(1)).toBe(1)
        end
    end)

    it("reaches the target at the time that arrive sets", function()
        for _, arrive in { 0.1, 0.25, 0.5 } do
            local spring = VideState.spring({ height = 0.2, bounces = 3, arrive = arrive })
            local reached = -1

            for step = 0, 8000 do
                if spring.fn(step / 8000) >= 1 then
                    reached = step / 8000

                    break
                end
            end

            expect(math.abs(reached - arrive) < 0.002).toBe(true)
        end
    end)

    it("keeps the height and the bounce count when arrive is set", function()
        local spring = VideState.spring({ height = 0.3, bounces = 4, arrive = 0.2 })
        local top = 0
        local peaks = 0
        local previous = 0
        local rising = false

        for step = 1, 8000 do
            local value = spring.fn(step / 8000)

            top = math.max(top, value)

            if value > previous then
                rising = true
            elseif rising and previous > 1.0001 then
                peaks += 1
                rising = false
            elseif value < previous then
                rising = false
            end

            previous = value
        end

        expect(math.abs(top - 1.3) < 0.004).toBe(true)
        expect(peaks).toBe(4)
    end)

    it("ends the last bounce the time that settle sets before the end", function()
        for _, settle in { 0.1, 0.3 } do
            local spring = VideState.spring({ height = 0.2, bounces = 3, settle = settle })
            local lastPeak = 0
            local samples: { number } = {}

            for step = 0, 8000 do
                table.insert(samples, spring.fn(step / 8000))
            end

            for index = 2, #samples - 1 do
                local isAbove = samples[index] > samples[index - 1]
                local isPeak = isAbove and samples[index] >= samples[index + 1]

                if isPeak and samples[index] > 1.0001 then
                    lastPeak = (index - 1) / 8000
                end
            end

            expect(math.abs((1 - lastPeak) - settle) < 0.02).toBe(true)
        end
    end)

    it("makes each bounce shorter than the last by tightening", function()
        for _, tightening in { 0.2, 0.4 } do
            local spring = VideState.spring({ height = 0.2, bounces = 4, tightening = tightening })
            local times: { number } = {}
            local samples: { number } = {}

            for step = 0, 8000 do
                table.insert(samples, spring.fn(step / 8000))
            end

            for index = 2, #samples - 1 do
                local isAbove = samples[index] > samples[index - 1]
                local isPeak = isAbove and samples[index] >= samples[index + 1]

                if isPeak and samples[index] > 1.0001 then
                    table.insert(times, (index - 1) / 8000)
                end
            end

            expect(#times).toBe(4)

            for index = 3, 4 do
                local kept = (times[index] - times[index - 1]) / (times[index - 1] - times[index - 2])

                expect(math.abs(kept - (1 - tightening)) < 0.06).toBe(true)
            end
        end
    end)

    it("dips backwards before it moves with anticipation, as deep as it says", function()
        for _, anticipation in { 0.05, 0.15, 0.3 } do
            local spring = VideState.spring({ height = 0.2, bounces = 3, anticipation = anticipation })
            local lowest = 0
            local top = 0

            for step = 0, 8000 do
                local value = spring.fn(step / 8000)

                lowest = math.min(lowest, value)
                top = math.max(top, value)
            end

            expect(math.abs(lowest + anticipation) < 0.004).toBe(true)
            -- The dip does not change how high the first bounce goes.
            expect(math.abs(top - 1.2) < 0.004).toBe(true)
            expect(spring.fn(0)).toBe(0)
            expect(spring.fn(1)).toBe(1)
        end
    end)

    it("combines every setting and still ends on the target", function()
        local spring = VideState.spring({
            height = 0.3,
            bounces = 4,
            loss = 0.4,
            arrive = 0.2,
            settle = 0.2,
            tightening = 0.3,
            anticipation = 0.1,
        })
        local top = 0
        local lowest = 0

        for step = 1, 3999 do
            local value = spring.fn(step / 4000)

            top = math.max(top, value)
            lowest = math.min(lowest, value)
        end

        expect(math.abs(top - 1.3) < 0.004).toBe(true)
        expect(math.abs(lowest + 0.1) < 0.004).toBe(true)
        expect(spring.fn(1)).toBe(1)
        expect(math.abs(spring.fn(0.995) - 1) < 0.005).toBe(true)
    end)

    it("makes the same spring when the options are left out as with the defaults", function()
        local plain = VideState.spring()
        local explicit = VideState.spring({
            height = 0.15,
            bounces = 2,
            loss = 0.5,
            tightening = 0,
            anticipation = 0,
        })

        expect(plain.fn(0.3)).toBe(explicit.fn(0.3))
        expect(plain.fn(0.7)).toBe(explicit.fn(0.7))
    end)

    it("rejects spring options that are not valid", function()
        expect(function()
            VideState.spring({ height = 0 })
        end).toThrow("spring height must be a number above 0 and at most 0.5")
        expect(function()
            VideState.spring({ height = 0.6 })
        end).toThrow("spring height must be a number above 0 and at most 0.5")
        expect(function()
            VideState.spring({ height = "tall" :: any })
        end).toThrow("spring height must be a number")
        expect(function()
            VideState.spring({ bounces = 0 })
        end).toThrow("spring bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.spring({ bounces = 2.5 })
        end).toThrow("spring bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.spring({ bounces = 11 })
        end).toThrow("spring bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.spring({ bounces = "many" :: any })
        end).toThrow("spring bounces must be a whole number")
        expect(function()
            VideState.spring({ loss = 0 })
        end).toThrow("spring loss must be a number above 0 and below 1")
        expect(function()
            VideState.spring({ loss = 1 })
        end).toThrow("spring loss must be a number above 0 and below 1")
        expect(function()
            VideState.spring({ loss = "half" :: any })
        end).toThrow("spring loss must be a number")
        expect(function()
            VideState.spring({ arrive = 0 })
        end).toThrow("spring arrive must be a number above 0 and at most 0.8")
        expect(function()
            VideState.spring({ arrive = 0.9 })
        end).toThrow("spring arrive must be a number above 0 and at most 0.8")
        expect(function()
            VideState.spring({ arrive = "soon" :: any })
        end).toThrow("spring arrive must be a number")
        expect(function()
            VideState.spring({ settle = 0 })
        end).toThrow("spring settle must be a number above 0 and at most 0.8")
        expect(function()
            VideState.spring({ settle = 0.9 })
        end).toThrow("spring settle must be a number above 0 and at most 0.8")
        expect(function()
            VideState.spring({ arrive = 0.5, settle = 0.5 })
        end).toThrow("spring arrive and settle must add up to at most 0.9")
        expect(function()
            VideState.spring({ tightening = -0.1 })
        end).toThrow("spring tightening must be a number from 0 to 0.6")
        expect(function()
            VideState.spring({ tightening = 0.7 })
        end).toThrow("spring tightening must be a number from 0 to 0.6")
        expect(function()
            VideState.spring({ anticipation = -0.1 })
        end).toThrow("spring anticipation must be a number from 0 to 0.3")
        expect(function()
            VideState.spring({ anticipation = 0.4 })
        end).toThrow("spring anticipation must be a number from 0 to 0.3")
        expect(function()
            VideState.spring({ bounce = 0.3 } :: any)
        end).toThrow("unknown key bounce")
        expect(function()
            VideState.spring(0.3 :: any)
        end).toThrow("spring options must be a table")
    end)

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

    it("makes a bounce that starts at 0, never passes 1, and ends on 1", function()
        for _, bounces in { 1, 3, 6 } do
            local bounce = VideState.bounce({ height = 0.4, bounces = bounces })
            local lowest = 1

            expect(bounce.fn(0)).toBe(0)
            expect(bounce.fn(1)).toBe(1)
            expect(bounce.fn(0.001) < 0.001).toBe(true)

            for step = 1, 4000 do
                local value = bounce.fn(step / 4000)

                expect(value <= 1 + 1e-9).toBe(true)
                lowest = math.min(lowest, value)
            end

            expect(lowest >= 0).toBe(true)
        end
    end)

    it("makes each bounce rise by the height, and each next one keeps 1 - loss of it", function()
        local bounce = VideState.bounce({ height = 0.4, bounces = 3, loss = 0.5 })

        -- The bottom of each bounce is a local minimum of the curve.
        local dips: { number } = {}
        local before = bounce.fn(0)
        local current = bounce.fn(1 / 40000)

        for step = 2, 40000 do
            local after = bounce.fn(step / 40000)

            if current < before and current < after then
                table.insert(dips, 1 - current)
            end

            before = current
            current = after
        end

        expect(#dips).toBe(3)
        expect(math.abs(dips[1] - 0.4) < 0.001).toBe(true)
        expect(math.abs(dips[2] - 0.2) < 0.001).toBe(true)
        expect(math.abs(dips[3] - 0.1) < 0.001).toBe(true)
    end)

    it("makes the same bounce when the options are left out as with the defaults", function()
        local plain = VideState.bounce()
        local explicit = VideState.bounce({ height = 0.25, bounces = 3, loss = 0.5 })

        for step = 0, 100 do
            expect(plain.fn(step / 100)).toBe(explicit.fn(step / 100))
        end
    end)

    it("rejects bounce options that are not valid", function()
        expect(function()
            VideState.bounce({ height = 0 })
        end).toThrow("bounce height must be a number above 0 and at most 0.9")
        expect(function()
            VideState.bounce({ height = 1 })
        end).toThrow("bounce height must be a number above 0 and at most 0.9")
        expect(function()
            VideState.bounce({ bounces = 0 })
        end).toThrow("bounce bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.bounce({ bounces = 2.5 })
        end).toThrow("bounce bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.bounce({ bounces = 11 })
        end).toThrow("bounce bounces must be a whole number from 1 to 10")
        expect(function()
            VideState.bounce({ loss = 0 })
        end).toThrow("bounce loss must be a number above 0 and below 1")
        expect(function()
            VideState.bounce({ loss = 1 })
        end).toThrow("bounce loss must be a number above 0 and below 1")
        expect(function()
            VideState.bounce({ arrive = 0.3 } :: any)
        end).toThrow("unknown key arrive")
        expect(function()
            VideState.bounce(0.3 :: any)
        end).toThrow("bounce options must be a table")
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

    it("lerps between two values with the curve of the easing", function()
        local linear = VideState.bezier(0, 0, 1, 1)
        local squared = VideState.easing(function(progress: number): number
            return progress * progress
        end)

        expect(linear.lerp(10, 20, 0)).toBe(10)
        expect(linear.lerp(10, 20, 1)).toBe(20)
        expect(math.abs(linear.lerp(10, 20, 0.5) - 15) < 0.01).toBe(true)
        expect(squared.lerp(0, 100, 0.5)).toBe(25)

        -- An overshooting curve goes past the target, and alpha is not clamped.
        local back = VideState.bounce({ height = 0.4 })
        expect(back.lerp(0, 100, 1)).toBe(100)

        local color = linear.lerp(Color3.new(0, 0, 0), Color3.new(1, 1, 1), 0.5)
        expect(color.R > 0.3 and color.R < 0.7).toBe(true)

        local size = squared.lerp(UDim2.fromOffset(0, 0), UDim2.fromOffset(100, 200), 0.5)
        expect(size.X.Offset).toBe(25)
        expect(size.Y.Offset).toBe(50)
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

    it("switches a value that cannot be tweened to the target once alpha leaves 0", function()
        local linear = VideState.bezier(0, 0, 1, 1)

        expect(linear.lerp("a", "b", 0)).toBe("a")
        expect(linear.lerp("a", "b", 0.5)).toBe("b")
        expect(linear.lerp(1, "b" :: any, 0.5)).toBe("b")
    end)

    it("rejects an alpha that is not a finite number", function()
        local linear = VideState.bezier(0, 0, 1, 1)

        expect(function()
            linear.lerp(0, 1, 0 / 0)
        end).toThrow("lerp alpha must be a finite number")
        expect(function()
            linear.lerp(0, 1, "half" :: any)
        end).toThrow("lerp alpha must be a finite number")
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
end)

return nil
