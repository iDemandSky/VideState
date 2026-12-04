const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const Schemas = require("@Schemas")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("centralized schema validators", function()
    it("validates booleans and returns typed issues", function()
        local schema = Schemas.boolean()
        expect(schema.parse(true).ok).toBe(true)
        expect(schema.parse(false).ok).toBe(true)

        local result = schema.parse("true")
        expect(result.ok).toBe(false)
        if not result.ok then
            expect(result.issues[1].type).toBe("invalid_type")
            expect(result.issues[1].message).toBe("expected Boolean, got string")
        end
    end)

    it("validates enum arguments, membership, and input types", function()
        local schema = Schemas.enum("Idle", "Active")
        expect(schema.parse("Idle").ok).toBe(true)
        expect(schema.parse("Active").ok).toBe(true)
        expect(schema.parse("Missing").ok).toBe(false)
        expect(schema.parse(1).ok).toBe(false)
        expect(function()
            Schemas.enum()
        end).toThrow("at least one")
        expect(function()
            Schemas.enum("Idle", 1 :: any)
        end).toThrow("argument 2")
    end)

    it("validates finite floats, ranges, and decimal precision", function()
        local schema = Schemas.float({ min = 0.15, max = 2, step = 0.1 })
        expect(schema.parse(0.2).ok).toBe(true)
        expect(schema.parse(1.2).ok).toBe(true)
        expect(schema.parse(0.25).ok).toBe(false)
        expect(schema.parse(1.23).ok).toBe(false)
        expect(schema.parse(0.149).ok).toBe(false)
        expect(schema.parse(math.huge).ok).toBe(false)
        expect(Schemas.float({ step = 0.01 }).parse(1.23).ok).toBe(true)
        expect(Schemas.float({ step = 0.01 }).parse(1.234).ok).toBe(false)
        expect(function()
            Schemas.float({ step = 0 })
        end).toThrow("positive")
        expect(function()
            Schemas.float({ min = 2, max = 1 })
        end).toThrow("minimum")
    end)

    it("validates finite integers and bounds", function()
        local schema = Schemas.integer({ min = -1, max = 2 })
        expect(schema.parse(-1).ok).toBe(true)
        expect(schema.parse(2).ok).toBe(true)
        expect(schema.parse(1.5).ok).toBe(false)
        expect(schema.parse(math.huge).ok).toBe(false)
        expect(schema.parse(3).ok).toBe(false)
        expect(function()
            Schemas.integer({ min = 0.5 })
        end).toThrow("integer")
    end)

    it("counts string code points, validates UTF-8, and truncates output", function()
        expect(Schemas.string({ maxLength = 2 }).parse("é🙂").ok).toBe(true)
        expect(Schemas.string({ maxLength = 2 }).parse("é🙂x").ok).toBe(false)
        expect(Schemas.string({ maxLength = 2 }).parse("\255").ok).toBe(false)

        local truncated = Schemas.string({ maxLength = 2, truncate = true }).parse("é🙂x")
        expect(truncated.ok).toBe(true)
        if truncated.ok then
            expect(truncated.value).toBe("é🙂")
        end

        expect(function()
            Schemas.string({ maxLength = -1 })
        end).toThrow("maxLength")
        expect(function()
            Schemas.string({ truncate = "yes" :: any })
        end).toThrow("truncate")
    end)

    it("validates strict records", function()
        local schema = Schemas.table({
            active = Schemas.boolean(),
            mode = Schemas.enum("Idle", "Active"),
        })

        expect(schema.parse({ active = false, mode = "Idle" }).ok).toBe(true)
        expect(schema.parse({ active = true }).ok).toBe(false)
        expect(schema.parse({ active = true, mode = "Idle", extra = true }).ok).toBe(false)
        expect(schema.parse({ true, "Idle" }).ok).toBe(false)
    end)

    it("accepts nil and nil-valued sources for optional schemas", function()
        local schema = Schemas.optional(Schemas.boolean())
        expect(schema.parse(nil).ok).toBe(true)
        expect(schema.parse(true).ok).toBe(true)
        expect(schema.parse("true").ok).toBe(false)

        local source = Vide.source(nil :: boolean?)
        local destroy = Vide.root(function()
            expect(schema.parse(source).ok).toBe(true)
        end)
        destroy()
    end)

    it("allows optional record fields to be missing", function()
        local schema = Schemas.table({
            label = Schemas.optional(Schemas.string()),
        })
        expect(schema.parse({}).ok).toBe(true)
        expect(schema.parse({ label = "Panel" }).ok).toBe(true)
        expect(schema.parse({ label = 1 }).ok).toBe(false)
    end)

    it("accepts a value that either union schema accepts", function()
        local schema = Schemas.union(Schemas.float(), Schemas.string())
        expect(schema.parse(1.5).ok).toBe(true)
        expect(schema.parse("Auto").ok).toBe(true)

        local result = schema.parse(true)
        expect(result.ok).toBe(false)
        if not result.ok then
            -- Both schemas explain why they rejected the value.
            expect(#result.issues).toBe(2)
        end
    end)

    it("nests unions to accept more than two schemas", function()
        local schema = Schemas.union(Schemas.float(), Schemas.union(Schemas.string(), Schemas.color3()))
        expect(schema.parse(1).ok).toBe(true)
        expect(schema.parse("Auto").ok).toBe(true)
        expect(schema.parse(Color3.new(1, 0, 0)).ok).toBe(true)
        expect(schema.parse(UDim.new()).ok).toBe(false)
    end)

    it("applies the limits of the schemas inside a union", function()
        local schema = Schemas.union(Schemas.integer({ min = 1 }), Schemas.enum("Auto"))
        expect(schema.parse(2).ok).toBe(true)
        expect(schema.parse("Auto").ok).toBe(true)
        expect(schema.parse(0).ok).toBe(false)
        expect(schema.parse("Other").ok).toBe(false)
    end)

    it("accepts a source that holds a union value", function()
        local schema = Schemas.union(Schemas.float(), Schemas.string())
        local numberSource = Vide.source(1 :: number | string)
        local stringSource = Vide.source("Auto" :: number | string)
        local badSource = Vide.source(true :: any)
        local destroy = Vide.root(function()
            expect(schema.parse(numberSource).ok).toBe(true)
            expect(schema.parse(stringSource).ok).toBe(true)
            expect(function()
                schema.parse(badSource)
            end).toThrow("Failed to validate the source")
        end)
        destroy()
    end)

    it("rejects arguments to union that are not schemas", function()
        expect(function()
            Schemas.union(Schemas.float(), nil :: any)
        end).toThrow("second union schema")
        expect(function()
            Schemas.union({} :: any, Schemas.float())
        end).toThrow("first union schema")
    end)

    it("validates supported Roblox datatypes", function()
        expect(Schemas.color3().parse(Color3.new(1, 0, 0)).ok).toBe(true)
        expect(Schemas.color3().parse(UDim.new()).ok).toBe(false)
        expect(Schemas.udim().parse(UDim.new(0.5, 2)).ok).toBe(true)
        expect(Schemas.udim().parse(Color3.new()).ok).toBe(false)
        expect(Schemas.udim2().parse(UDim2.fromOffset(10, 20)).ok).toBe(true)
        expect(Schemas.udim2().parse(Vector2.new()).ok).toBe(false)
        expect(Schemas.vector2().parse(Vector2.new(1, 2)).ok).toBe(true)
        expect(Schemas.vector2().parse(UDim2.new()).ok).toBe(false)
    end)

    it("checks the current value of a source once, without subscribing to it", function()
        local source = Vide.source(true)
        local schema = Schemas.boolean()
        local runs = 0
        local destroy = Vide.root(function()
            Vide.effect(function()
                runs += 1
                expect(schema.parse(source).ok).toBe(true)
            end)
        end)

        -- The parse inside the effect did not subscribe it, and a later write is not checked.
        expect(pcall(function()
            (source :: any)("not a boolean")
        end)).toBe(true)
        expect(runs).toBe(1)
        expect(pcall(schema.parse, source)).toBe(false)
        destroy()
    end)
end)

describe("default values", function()
    it("parses like the wrapped schema and keeps its default", function()
        local schema = Schemas.withDefault(Schemas.float({ min = 0, max = 1 }), 1)
        expect(schema.parse(0.5).ok).toBe(true)
        expect(schema.parse(2).ok).toBe(false)
        expect(schema.parse("1").ok).toBe(false)
        expect(Schemas.internal.hasDefault(schema)).toBe(true)
        expect(Schemas.internal.getDefault(schema)).toBe(1)
        expect(Schemas.internal.hasDefault(Schemas.float())).toBe(false)
    end)

    it("freezes a table default so no state can change it", function()
        local source = { x = 0, nested = { y = 1 } }
        local schema = Schemas.withDefault(Schemas.table({ x = Schemas.float(), nested = Schemas.table({ y = Schemas.float() }) }), source)
        local stored = Schemas.internal.getDefault(schema) :: any

        expect(table.isfrozen(stored)).toBe(true)
        expect(table.isfrozen(stored.nested)).toBe(true)
        expect(table.isfrozen(source)).toBe(false)
    end)

    it("keeps a default of false", function()
        local schema = Schemas.withDefault(Schemas.boolean(), false)
        expect(Schemas.internal.hasDefault(schema)).toBe(true)
        expect(Schemas.internal.getDefault(schema)).toBe(false)
    end)

    it("rejects a default that the schema does not accept", function()
        expect(function()
            Schemas.withDefault(Schemas.float({ max = 1 }), 5)
        end).toThrow("does not match")
    end)

    it("rejects a source, an optional schema, and a second default", function()
        expect(function()
            Schemas.withDefault(Schemas.float(), Vide.source(1) :: any)
        end).toThrow("plain value")
        expect(function()
            Schemas.withDefault(Schemas.optional(Schemas.float()), 1)
        end).toThrow("optional")
        expect(function()
            Schemas.withDefault(Schemas.withDefault(Schemas.float(), 1), 2)
        end).toThrow("already has a default")
        expect(function()
            Schemas.withDefault(nil :: any, 1)
        end).toThrow("schema")
    end)

    it("gives defaults to several fields of a schema at once without changing it", function()
        local base = Schemas.new({
            alpha = Schemas.float(),
            visible = Schemas.boolean(),
            title = Schemas.string(),
        })
        local result = Schemas.withDefaults(base, { alpha = 1, visible = true })

        expect(Schemas.internal.isSchema(result)).toBe(true)
        expect(Schemas.internal.getDefault(result._fields.alpha)).toBe(1)
        expect(Schemas.internal.getDefault(result._fields.visible)).toBe(true)
        expect(Schemas.internal.hasDefault(result._fields.title)).toBe(false)
        expect(Schemas.internal.hasDefault(base._fields.alpha)).toBe(false)
        expect(table.isfrozen(result)).toBe(true)
    end)

    it("names every unknown field and the field of a bad default", function()
        local base = Schemas.new({ alpha = Schemas.float({ max = 1 }) })

        expect(function()
            Schemas.withDefaults(base, { missing = 1, other = 2 })
        end).toThrow("missing, other")
        expect(function()
            Schemas.withDefaults(base, { alpha = 5 })
        end).toThrow('field "alpha"')
        expect(function()
            Schemas.withDefaults({ alpha = Schemas.float() } :: any, { alpha = 1 })
        end).toThrow("schemas.withDefaults expects a schema made with VideState.schemas.new")
    end)
end)

describe("rule schemas", function()
    it("checks the fields once and copies them", function()
        local fields: { [string]: any } = { alpha = Schemas.float() }
        local schema = Schemas.new(fields)

        fields.extra = Schemas.boolean()

        expect(Schemas.internal.isSchema(schema)).toBe(true)
        expect(schema._fields.extra).toBe(nil)
        expect(table.isfrozen(schema)).toBe(true)
        expect(table.isfrozen(schema._fields)).toBe(true)
        expect(Schemas.internal.isSchema({ _fields = {} })).toBe(false)
    end)

    it("rejects fields that are not schemas", function()
        expect(function()
            Schemas.new("alpha" :: any)
        end).toThrow("schemas.new expects a table of field schemas, got string")
        expect(function()
            Schemas.new({ alpha = 1 } :: any)
        end).toThrow('schemas.new expects a schema for field "alpha"')
        expect(function()
            Schemas.new({ [1] = Schemas.float() } :: any)
        end).toThrow("string field names")
        expect(function()
            Schemas.new(Schemas.new({}) :: any)
        end).toThrow("already a schema")
    end)

    it("extends a schema with new fields without changing it", function()
        local base = Schemas.withDefaults(Schemas.new({
            alpha = Schemas.float(),
        }), { alpha = 1 })
        local extended = Schemas.extend(base, {
            label = Schemas.string(),
        })

        expect(Schemas.internal.isSchema(extended)).toBe(true)
        expect(extended._fields.label ~= nil).toBe(true)
        -- The base field keeps its default.
        expect(Schemas.internal.getDefault(extended._fields.alpha)).toBe(1)
        expect(base._fields.label).toBe(nil)
    end)

    it("merges two schemas without changing either", function()
        local base = Schemas.withDefaults(Schemas.new({
            alpha = Schemas.float(),
        }), { alpha = 1 })
        local other = Schemas.withDefaults(Schemas.new({
            label = Schemas.string(),
        }), { label = "Play" })
        local merged = Schemas.extend(base, other)

        expect(Schemas.internal.isSchema(merged)).toBe(true)
        expect(merged._fields.alpha).toBe(base._fields.alpha)
        expect(merged._fields.label).toBe(other._fields.label)
        -- Both keep their defaults.
        expect(Schemas.internal.getDefault(merged._fields.alpha)).toBe(1)
        expect(Schemas.internal.getDefault(merged._fields.label)).toBe("Play")
        expect(base._fields.label).toBe(nil)
        expect(other._fields.alpha).toBe(nil)

        expect(function()
            Schemas.extend(base, Schemas.new({ alpha = Schemas.float(), beta = Schemas.float() }))
        end).toThrow("cannot redefine fields of the base schema: alpha")
    end)

    it("rejects a field the base has and a base that is not a schema", function()
        local base = Schemas.new({ alpha = Schemas.float(), visible = Schemas.boolean() })

        expect(function()
            Schemas.extend(base, { visible = Schemas.boolean(), alpha = Schemas.integer() })
        end).toThrow("cannot redefine fields of the base schema: alpha, visible")
        expect(function()
            Schemas.extend({ alpha = Schemas.float() } :: any, {})
        end).toThrow("schemas.extend expects a schema made with VideState.schemas.new")
    end)
end)

return nil
