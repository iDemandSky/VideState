const Vide = require("@packages/Vide")
const Schemas = require("@Schemas")

-- Every case of the parity test: a schema and a value to parse. `ParseGolden.luau` holds what the Typed version of the schemas returned for each one, and `Parity.spec.luau` checks that the current schemas return the same. The names are the keys of the golden table, so never rename a case without updating it.
export type Case = {
    name: string,
    schema: () -> any,
    value: () -> any,
}

local cases: { Case } = {}

const function add(name: string, schema: () -> any, values: { [string]: () -> any })
    local names = {}

    for valueName in values do
        table.insert(names, valueName)
    end

    table.sort(names)

    for _, valueName in names do
        table.insert(cases, {
            name = `{name} / {valueName}`,
            schema = schema,
            value = values[valueName],
        })
    end
end

const function constant(value: any): () -> any
    return function()
        return value
    end
end

-- A Vide source made fresh for each parse, so no case shares one.
const function source(value: any): () -> any
    return function()
        return Vide.source(value)
    end
end

const PRIMITIVES = {
    ["nil"] = constant(nil),
    ["true"] = constant(true),
    ["zero"] = constant(0),
    ["number"] = constant(2.5),
    ["string"] = constant("text"),
    ["table"] = constant({}),
    ["udim2"] = constant(UDim2.fromScale(1, 1)),
}

add("boolean", Schemas.boolean, PRIMITIVES)
add("float", Schemas.float, PRIMITIVES)
add("float nan", Schemas.float, { ["nan"] = constant(0 / 0), ["inf"] = constant(math.huge) })
add("float range", function()
    return Schemas.float({ min = 0, max = 1 })
end, { ["below"] = constant(-0.5), ["above"] = constant(1.5), ["inside"] = constant(0.25), ["edge"] = constant(1) })
add("float step", function()
    return Schemas.float({ step = 0.25 })
end, { ["on step"] = constant(0.75), ["off step"] = constant(0.3), ["huge"] = constant(1e308) })
add("integer", Schemas.integer, PRIMITIVES)
add("integer range", function()
    return Schemas.integer({ min = 1, max = 3 })
end, { ["fraction"] = constant(1.5), ["below"] = constant(0), ["above"] = constant(4), ["inside"] = constant(2) })
add("string", Schemas.string, PRIMITIVES)
add("string max", function()
    return Schemas.string({ maxLength = 3 })
end, { ["short"] = constant("ab"), ["long"] = constant("abcdef") })
add("string truncate", function()
    return Schemas.string({ maxLength = 3, truncate = true })
end, { ["long"] = constant("abcdef") })
add("enum", function()
    return Schemas.enum("Auto", "Fill")
end, { ["listed"] = constant("Fill"), ["unlisted"] = constant("None"), ["number"] = constant(1) })
add("color3", Schemas.color3, { ["color"] = constant(Color3.new(1, 0, 0)), ["number"] = constant(1) })
add("udim", Schemas.udim, { ["udim"] = constant(UDim.new(1, 0)), ["udim2"] = constant(UDim2.new()) })
add("udim2", Schemas.udim2, PRIMITIVES)
add("vector2", Schemas.vector2, { ["vector"] = constant(Vector2.new(1, 2)), ["string"] = constant("x") })
add("numberRange", Schemas.numberRange, { ["range"] = constant(NumberRange.new(0, 1)), ["number"] = constant(1) })
add("numberSequence", Schemas.numberSequence, { ["sequence"] = constant(NumberSequence.new(0)), ["number"] = constant(1) })
add("colorSequence", Schemas.colorSequence, { ["sequence"] = constant(ColorSequence.new(Color3.new())), ["color"] = constant(Color3.new()) })

add("optional float", function()
    return Schemas.optional(Schemas.float())
end, { ["nil"] = constant(nil), ["number"] = constant(1), ["string"] = constant("x") })
add("union", function()
    return Schemas.union(Schemas.float(), Schemas.enum("Auto"))
end, { ["number"] = constant(1), ["listed"] = constant("Auto"), ["neither"] = constant(true) })
add("union nested", function()
    return Schemas.union(Schemas.boolean(), Schemas.union(Schemas.float({ min = 0 }), Schemas.string({ maxLength = 1 })))
end, { ["boolean"] = constant(false), ["negative"] = constant(-1), ["long string"] = constant("ab"), ["table"] = constant({}) })
add("withDefault", function()
    return Schemas.withDefault(Schemas.float({ min = 0 }), 1)
end, { ["number"] = constant(2), ["negative"] = constant(-1), ["nil"] = constant(nil) })

const function fields()
    return {
        alpha = Schemas.float({ min = 0, max = 1 }),
        visible = Schemas.boolean(),
        size = Schemas.udim2(),
        label = Schemas.optional(Schemas.string()),
    }
end

const TABLE_VALUES = {
    ["valid"] = constant({ alpha = 0.5, visible = true, size = UDim2.new() }),
    ["valid with optional"] = constant({ alpha = 0.5, visible = true, size = UDim2.new(), label = "Play" }),
    ["missing field"] = constant({ alpha = 0.5, size = UDim2.new() }),
    ["wrong field"] = constant({ alpha = 2, visible = "yes", size = UDim2.new() }),
    ["extra key"] = constant({ alpha = 0.5, visible = true, size = UDim2.new(), extra = 1 }),
    ["every problem"] = constant({ alpha = "a", extra = 1, other = 2 }),
    ["not a table"] = constant(5),
    ["nil"] = constant(nil),
}

add("table", function()
    return Schemas.table(fields())
end, TABLE_VALUES)
add("record", function()
    return Schemas.record(fields())
end, TABLE_VALUES)
add("table nested", function()
    return Schemas.table({
        outer = Schemas.record({ inner = Schemas.float({ max = 1 }) }),
        flag = Schemas.boolean(),
    })
end, {
    ["valid"] = constant({ outer = { inner = 0.5 }, flag = true }),
    ["inner wrong"] = constant({ outer = { inner = 5 }, flag = true }),
    ["inner extra"] = constant({ outer = { inner = 0.5, more = true }, flag = true }),
    ["outer wrong"] = constant({ outer = 1, flag = 1 }),
})
add("table of sources", function()
    return Schemas.table(fields())
end, {
    ["valid sources"] = function()
        return { alpha = Vide.source(0.5), visible = Vide.source(true), size = Vide.source(UDim2.new()) }
    end,
    ["invalid source"] = function()
        return { alpha = Vide.source(5), visible = Vide.source(true), size = Vide.source(UDim2.new()) }
    end,
    ["source of nil for optional"] = function()
        return { alpha = Vide.source(0.5), visible = Vide.source(true), size = Vide.source(UDim2.new()), label = Vide.source(nil) }
    end,
})
add("float source", Schemas.float, { ["valid"] = source(1), ["invalid"] = source("x") })
add("union source", function()
    return Schemas.union(Schemas.float(), Schemas.enum("Auto"))
end, { ["valid"] = source("Auto"), ["invalid"] = source(true) })
add("optional source", function()
    return Schemas.optional(Schemas.boolean())
end, { ["nil"] = source(nil), ["invalid"] = source(1) })

return table.freeze(cases)
