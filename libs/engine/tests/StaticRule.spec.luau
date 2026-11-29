const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

const function buttonRule(name: string, extra: { [string]: any }?)
    local metadata: { [string]: any } = {
        name = name,
        states = {
            Idle = { alpha = 1, size = UDim2.fromScale(1, 1) },
            Hover = { alpha = 0.5, size = UDim2.fromScale(2, 2) },
        },
    }

    for key, value in extra or {} do
        metadata[key] = value
    end

    return VideState.staticRule({
        alpha = VideState.float({ min = 0, max = 1 }),
        size = VideState.udim2(),
    }, metadata :: any)
end

describe("static rules", function()
    it("creates handlers whose sources follow the shared states", function()
        local rule = buttonRule("StaticFollowPanel")
        local first = rule.new("Idle")
        local second = rule.new("Hover")

        expect(rule.isStatic()).toBe(true)
        expect(first.sources.alpha()).toBe(1)
        expect(second.sources.alpha()).toBe(0.5)

        first.setState("Hover")

        expect(first.sources.alpha()).toBe(0.5)
        expect(first.sources.size()).toBe(UDim2.fromScale(2, 2))
        expect(first.currentState()).toBe("Hover")
    end)

    it("updates a Vide binding when the state changes", function()
        local handler = buttonRule("StaticBindingPanel").new("Idle")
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

    it("tweens between the static values", function()
        VideState.setManualClock(true)

        local handler = buttonRule("StaticTweenPanel").new("Idle")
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
        local handler = buttonRule("StaticWritePanel").new("Idle")

        expect(function()
            (handler.sources.alpha :: any)(0.2)
        end).toThrow("static rule are fixed")
        expect(next(handler.defaults)).toBe(nil)
    end)

    it("fills a field with a default and checks every state once", function()
        local rule = VideState.staticRule({
            alpha = VideState.withDefault(VideState.float(), 1),
            visible = VideState.boolean(),
        }, {
            name = "StaticDefaultPanel",
            states = {
                Idle = { visible = true },
                Faded = { visible = true, alpha = 0.5 },
            },
        })
        local handler = rule.new("Idle")

        expect(handler.sources.alpha()).toBe(1)
    end)

    it("rejects sources, invalid values, and too few states when the rule is made", function()
        expect(function()
            VideState.staticRule({ alpha = VideState.float() }, {
                name = "StaticSourcePanel",
                states = { Idle = { alpha = Vide.source(1) }, Hover = { alpha = 0 } },
            })
        end).toThrow("plain values")
        expect(function()
            VideState.staticRule({ alpha = VideState.float({ max = 1 }) }, {
                name = "StaticInvalidPanel",
                states = { Idle = { alpha = 5 }, Hover = { alpha = 0 } },
            })
        end).toThrow('Invalid state "Idle"')
        expect(function()
            VideState.staticRule({ alpha = VideState.float() }, {
                name = "StaticMissingPanel",
                states = { Idle = { alpha = 1 }, Hover = {} },
            })
        end).toThrow('Invalid state "Hover"')
        expect(function()
            VideState.staticRule({ alpha = VideState.float() }, {
                name = "StaticOnePanel",
                states = { Idle = { alpha = 1 } },
            })
        end).toThrow("at least 2 states")
        expect(function()
            VideState.staticRule({ alpha = VideState.float() }, { name = "StaticNoStatesPanel" } :: any)
        end).toThrow("metadata.states")
        expect(function()
            buttonRule("StaticNamesPanel", { allowedStateNames = { "Idle" } })
        end).toThrow("not in allowedStateNames")
    end)

    it("checks the initial state and the arguments of new", function()
        local rule = buttonRule("StaticNewPanel")

        expect(function()
            rule.new("Missing")
        end).toThrow('unknown initial state "Missing"')
        expect(function()
            (rule.new :: any)({}, "Idle")
        end).toThrow("initial state name")
        expect(function()
            (rule.new :: any)("Idle", {})
        end).toThrow("takes only the initial state")
    end)

    it("applies allowedTransitions and works with everyHandler and tags", function()
        local rule = buttonRule("StaticEveryPanel", {
            tags = { "StaticEveryTag" },
            allowedTransitions = { Hover = { "Hover" } },
        })
        local handlers = { rule.new("Idle"), rule.new("Idle") }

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

    it("is not a base for extend, and a normal rule is not static", function()
        local base = buttonRule("StaticExtendPanel")

        expect(function()
            VideState.extend(base :: any, {}, { name = "StaticExtendChild" })
        end).toThrow("static rule")
        expect(VideState.dynamicRule({ alpha = VideState.float() }, { name = "StaticNormalPanel" }).isStatic()).toBe(false)
    end)
end)

return nil
