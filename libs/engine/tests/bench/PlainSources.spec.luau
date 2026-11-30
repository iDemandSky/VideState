const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const Operations = require("./Operations")
const VideState = require("@VideState")

local describe, it = Lest.describe, Lest.it

-- Compares a handler with no transition against the plain Vide sources a developer would write by hand for the same component: one source per field, written from a table of values when the state changes. Each field is bound to a Vide effect, as a property would be, so a change also pays for the update.
const GROUP = "plain sources"
const COUNT = 1000

const VALUES = {
    Idle = {
        opacity = 0,
        size = UDim2.fromScale(1, 1),
    },
    Hover = {
        opacity = 0.2,
        size = UDim2.fromScale(1.1, 1.1),
    },
}

-- The same values frozen all the way down, as a game would keep a shared design. A static rule can check them once for every handler.
const FROZEN_VALUES = table.freeze({
    Idle = table.freeze(table.clone(VALUES.Idle)),
    Hover = table.freeze(table.clone(VALUES.Hover)),
})

const NAMES = {
    "Idle",
    "Hover",
}

const function fields()
    return VideState.schemas.new({
        opacity = VideState.schemas.float(),
        size = VideState.schemas.udim2(),
    })
end

const function dynamicStates()
    return {
        Idle = {
            opacity = Vide.source(VALUES.Idle.opacity),
            size = Vide.source(VALUES.Idle.size),
        },
        Hover = {
            opacity = Vide.source(VALUES.Hover.opacity),
            size = Vide.source(VALUES.Hover.size),
        },
    }
end

-- The hand-written component: a source per field and a function that writes them.
const function createPlain()
    local opacity = Vide.source(VALUES.Idle.opacity)
    local size = Vide.source(VALUES.Idle.size)

    return {
        sources = {
            opacity = opacity,
            size = size,
        },
        setState = function(name: string)
            local values = (VALUES :: any)[name]

            opacity(values.opacity)
            size(values.size)
        end,
    }
end

-- How many times the bound effects ran, checked at the end so the effects cannot be skipped.
local effectRuns = 0

-- Binds every field to an effect inside one root, as a UI would. Returns the function that destroys the root.
const function bindAll(components: { any }): () -> ()
    return Vide.root(function(destroy)
        for _, component in components do
            const sources = component.sources

            Vide.effect(function()
                sources.opacity()
                sources.size()
                effectRuns += 1
            end)
        end

        return destroy
    end)
end

-- Times creating, changing, and reading `COUNT` components made by `create`.
const function measureKind(name: string, create: () -> any)
    local made = {}

    Operations.measure(GROUP, `{name}: create`, COUNT, function(index)
        made[index] = create()
    end)

    local components = {}

    for index = 1, COUNT do
        components[index] = create()
    end

    local destroy = bindAll(components)
    local turn = 0

    Operations.measure(GROUP, `{name}: change state, bound`, COUNT, function(index)
        if index == 1 then
            turn += 1
        end

        components[index].setState(NAMES[turn % 2 + 1])
    end)

    local total = 0

    Operations.measure(GROUP, `{name}: read a field`, COUNT, function(index)
        total += components[index].sources.opacity()
    end)

    destroy()

    for _, component in components do
        if component.destroy then
            component.destroy()
        end
    end

    for _, component in made do
        if component.destroy then
            component.destroy()
        end
    end

    assert(total >= 0, "the reads returned nothing")
    assert(effectRuns > 0, "the bound effects never ran")
end

describe("plain sources benchmark", function()
    it("compares a handler with hand-written sources", function()
        const staticRule = VideState.rules.static(fields(), { name = Operations.uniqueName("BenchPlainStatic") })
        const dynamicRule = VideState.rules.dynamic(fields(), { name = Operations.uniqueName("BenchPlainDynamic") })

        measureKind("plain Vide sources", createPlain)
        measureKind("static rule", function()
            return staticRule.new(VALUES, "Idle")
        end)
        measureKind("static rule, shared frozen states", function()
            return staticRule.new(FROZEN_VALUES, "Idle")
        end)
        measureKind("dynamic rule", function()
            return dynamicRule.new(dynamicStates(), "Idle")
        end)
    end)
end)
