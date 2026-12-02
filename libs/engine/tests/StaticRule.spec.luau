const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const function buttonRule(name: string, extra: { [string]: any }?)
    local metadata: { [string]: any } = { name = name }

    for key, value in extra or {} do
        metadata[key] = value
    end

    return VideState.rules.static(VideState.schemas.new({
        alpha = VideState.schemas.float({ min = 0, max = 1 }),
        size = VideState.schemas.udim2(),
    }), metadata :: any)
end

const function buttonStates(hoverAlpha: number?)
    return {
        Idle = { alpha = 1, size = UDim2.fromScale(1, 1) },
        Hover = { alpha = hoverAlpha or 0.5, size = UDim2.fromScale(2, 2) },
    }
end

describe("static rules", function()
    it("creates handlers with their own fixed values", function()
        local rule = buttonRule("StaticFollowPanel")
        local first = rule.new(buttonStates(), "Idle")
        local second = rule.new(buttonStates(0.2), "Hover")

        expect(rule.isStatic()).toBe(true)
        expect(first.sources.alpha()).toBe(1)
        expect(second.sources.alpha()).toBe(0.2)

        first.setState("Hover")

        expect(first.sources.alpha()).toBe(0.5)
        expect(first.sources.size()).toBe(UDim2.fromScale(2, 2))
        expect(first.currentState()).toBe("Hover")
    end)

    it("does not change when the table passed to new changes", function()
        local states = buttonStates()
        local handler = buttonRule("StaticCopyPanel").new(states, "Idle")

        states.Idle.alpha = 0

        expect(handler.sources.alpha()).toBe(1)
    end)

    it("updates a Vide binding when the state changes", function()
        local handler = buttonRule("StaticBindingPanel").new(buttonStates(), "Idle")
        local seen: { number } = {}

        local destroy = Vide.root(function()
            Vide.effect(function()
                table.insert(seen, handler.sources.alpha())
            end)
        end)

        handler.setState("Hover")
        destroy()

        expect(seen[#seen]).toBe(0.5)
    end)

    it("does not subscribe an effect that sets the state", function()
        local handler = buttonRule("StaticEffectPanel").new(buttonStates(), "Idle")
        local runs = 0

        local destroy = Vide.root(function()
            Vide.effect(function()
                runs += 1
                handler.setState("Hover")
            end)
        end)

        -- A change from outside the effect must not run it again.
        handler.setState("Idle")
        destroy()

        expect(runs).toBe(1)
        expect(handler.currentState()).toBe("Idle")
    end)

    it("tweens between the static values", function()
        VideState.setManualClock(true)

        local handler = buttonRule("StaticTweenPanel").new(buttonStates(), "Idle")
        local animated = handler.animate({ tweenDefault = { duration = 1, easing = "linear" } })
        local froms: { any } = {}

        handler.onChange(function(from)
            table.insert(froms, from)
        end)
        handler.setState("Hover")
        VideState.advanceClock(0.5)

        expect(animated.alpha()).toBe(0.75)
        expect(table.isfrozen(froms[1])).toBe(true)

        VideState.setManualClock(false)
    end)

    it("does not allow writing to a source", function()
        local handler = buttonRule("StaticWritePanel").new(buttonStates(), "Idle")

        expect(function()
            (handler.sources.alpha :: any)(0.2)
        end).toThrow("static rule are fixed")
        expect(next(handler.defaults)).toBe(nil)
    end)

    it("fills a field with a default", function()
        local rule = VideState.rules.static(VideState.schemas.new({
            alpha = VideState.schemas.withDefault(VideState.schemas.float(), 1),
            visible = VideState.schemas.boolean(),
        }), { name = "StaticDefaultPanel" })
        local handler = rule.new({
            Idle = { visible = true },
            Faded = { visible = true, alpha = 0.5 },
        } :: any, "Idle")

        expect(handler.sources.alpha()).toBe(1)
    end)

    it("rejects sources, invalid values, and too few states in new", function()
        local rule = VideState.rules.static(VideState.schemas.new({ alpha = VideState.schemas.float({ max = 1 }) }), { name = "StaticInvalidPanel" })

        expect(function()
            rule.new({ Idle = { alpha = Vide.source(1) }, Hover = { alpha = 0 } } :: any, "Idle")
        end).toThrow("plain values")
        expect(function()
            rule.new({ Idle = { alpha = 5 }, Hover = { alpha = 0 } }, "Idle")
        end).toThrow('Invalid state "Idle"')
        expect(function()
            rule.new({ Idle = { alpha = 1 }, Hover = {} } :: any, "Idle")
        end).toThrow('Invalid state "Hover"')
        expect(function()
            rule.new({ Idle = { alpha = 1 } }, "Idle")
        end).toThrow("at least 2 states")
        expect(function()
            rule.new(nil :: any, "Idle")
        end).toThrow("rule states must be a table")
        expect(function()
            buttonRule("StaticNamesPanel", { allowedStateNames = { "Idle" } }).new(buttonStates(), "Idle")
        end).toThrow("not in allowedStateNames")
    end)

    it("checks the initial state and the arguments of new", function()
        local rule = buttonRule("StaticNewPanel")

        expect(function()
            rule.new(buttonStates(), "Missing")
        end).toThrow('unknown initial state "Missing"')
        expect(function()
            (rule.new :: any)(buttonStates(), "Idle", {})
        end).toThrow("takes only the states and the initial state")
    end)

    it("applies allowedTransitions and works with everyHandler and tags", function()
        local rule = buttonRule("StaticEveryPanel", {
            tags = { "StaticEveryTag" },
            allowedTransitions = { Hover = { "Hover" } },
        })
        local handlers = { rule.new(buttonStates(), "Idle"), rule.new(buttonStates(0.3), "Idle") }

        VideState.everyHandler.withTags("StaticEveryTag").setState("Hover")

        for _, handler in handlers do
            expect(handler.currentState()).toBe("Hover")
        end

        expect(function()
            handlers[1].setState("Idle")
        end).toThrow("cannot change state")
        expect(rule.hasTag("StaticEveryTag")).toBe(true)

        for _, handler in handlers do
            handler.destroy()
        end
    end)
end)

describe("rules.extendStatic", function()
    it("makes a static rule with the base fields and its own", function()
        local base = buttonRule("StaticExtendBase", { tags = { "StaticExtendTag" } })
        local child = VideState.rules.extendStatic(base, VideState.schemas.new({
            rotation = VideState.schemas.float(),
        }), { name = "StaticExtendChild" })
        local handler = child.new({
            Idle = { alpha = 1, size = UDim2.fromScale(1, 1), rotation = 0 },
            Hover = { alpha = 0.5, size = UDim2.fromScale(2, 2), rotation = 15 },
        }, "Idle")

        expect(child.isStatic()).toBe(true)
        expect(child.hasTag("StaticExtendTag")).toBe(true)

        handler.setState("Hover")

        expect(handler.sources.rotation()).toBe(15)
        expect(function()
            (handler.sources.rotation :: any)(0)
        end).toThrow("static rule are fixed")
    end)

    it("keeps each kind of rule with its own extend", function()
        local static = buttonRule("StaticKindBase")
        local dynamic = VideState.rules.dynamic(VideState.schemas.new({ alpha = VideState.schemas.float() }), { name = "DynamicKindBase" })

        expect(function()
            VideState.rules.extendDynamic(static :: any, VideState.schemas.new({}), { name = "StaticKindWrong" })
        end).toThrow("Use VideState.rules.extendStatic")
        expect(function()
            VideState.rules.extendStatic(dynamic :: any, VideState.schemas.new({}), { name = "DynamicKindWrong" })
        end).toThrow("Use VideState.rules.extendDynamic")
        expect(function()
            VideState.rules.extendStatic(static, VideState.schemas.new({ alpha = VideState.schemas.float() }), { name = "StaticKindDuplicate" })
        end).toThrow('extendStatic cannot redefine field "alpha"')
        expect(dynamic.isStatic()).toBe(false)
    end)
end)

describe("static rule states shared between handlers", function()
    const function makeRule(name: string)
        return VideState.rules.static(VideState.schemas.new({
            alpha = VideState.schemas.float({ min = 0, max = 1 }),
        }), { name = name })
    end

    it("gives handlers that share a frozen table their own state", function()
        local rule = makeRule("SharedStatesIndependent")
        local states = table.freeze({
            Idle = table.freeze({ alpha = 1 }),
            Hover = table.freeze({ alpha = 0.5 }),
        })
        local first = rule.new(states, "Idle")
        local second = rule.new(states, "Hover")

        first.setState("Hover")

        expect(first.sources.alpha()).toBe(0.5)
        expect(second.sources.alpha()).toBe(0.5)

        second.setState("Idle")

        expect(first.currentState()).toBe("Hover")
        expect(second.sources.alpha()).toBe(1)
    end)

    it("checks a table that is not frozen again for the next handler", function()
        local rule = makeRule("SharedStatesUnfrozen")
        local states = {
            Idle = { alpha = 1 },
            Hover = { alpha = 0.5 },
        }

        rule.new(states, "Idle")
        states.Hover.alpha = 2

        expect(function()
            rule.new(states, "Idle")
        end).toThrow('Invalid state "Hover"')
    end)

    it("checks a frozen table that holds a state that is not frozen again", function()
        local rule = makeRule("SharedStatesPartlyFrozen")
        local hover = { alpha = 0.5 }
        local states = table.freeze({
            Idle = table.freeze({ alpha = 1 }),
            Hover = hover,
        })

        rule.new(states, "Idle")
        hover.alpha = 2

        expect(function()
            rule.new(states, "Idle")
        end).toThrow('Invalid state "Hover"')
    end)
end)

return nil
