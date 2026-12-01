--[[
    The type functions below are adapted from Typed (typed/core, `builders/structures/table.luau`).

    Copyright 2026 metamethods

    Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
    documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
    rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
    persons to whom the Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
    Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
    WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
    COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
    OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
]]

const Types = require("./Types")
const Issue = require("./Issue")
const Schema = require("./Schema")

type InnerSchema<S, M> = Types.InnerSchema<S, M>

type infer<T> = Types.infer<T>

type metadata<T> = Types.metadata<T>

type shape<T> = Types.shape<T>

type function infer_from_fields(fieldsTy: type)
    assert(fieldsTy:is("table"), "requires a table type")

    const resultTy = types.newtable()

    for key, value in fieldsTy:properties() do
        if value.read then
            resultTy:setproperty(key, infer(value.read))
        end
    end

    return resultTy
end

type function shape_from_fields(fieldsTy: type)
    assert(fieldsTy:is("table"), "requires a table type")

    const tableResultTy = types.newtable()

    local shapeResultTy: type?
    local metadataResultTy: type?

    for keyTy, valueTy in fieldsTy:properties() do
        if not valueTy.read then
            continue
        end

        const readValueTy = valueTy.read

        tableResultTy:setproperty(keyTy, InnerSchema(shape(readValueTy), metadata(readValueTy)))

        const shapeTy: type = shape(readValueTy)

        if not shapeResultTy then
            shapeResultTy = shapeTy
        elseif not shapeTy:issubtypeof(shapeResultTy) then
            shapeResultTy = types.unionof(shapeTy, shapeResultTy)
        end

        const metadataTy: type = metadata(readValueTy)

        if not metadataResultTy then
            metadataResultTy = metadataTy
        elseif not metadataTy:issubtypeof(metadataResultTy) then
            metadataResultTy = types.unionof(metadataTy, metadataResultTy)
        end
    end

    const indexerTy = types.newtable()

    indexerTy:setindexer(types.string, InnerSchema(shapeResultTy or types.unknown, metadataResultTy or types.unknown))

    return types.intersectionof(tableResultTy, indexerTy)
end

-- A schema for a table with these named fields. With `strict`, a key that is not a field is an issue. The fields are listed in arrays when the schema is made, so a check walks the arrays and makes nothing but the parsed table, and issues only when a field fails.
return function <T>(fields: T, strict: boolean)
    const definitions = fields :: { [string]: any }

    for key in definitions do
        -- A builder calls this, so the level of 3 blames the builder's caller.
        if type(key) ~= "string" then
            error(`expected string type key, got {key} ({typeof(key)})`, 3)
        end
    end

    const shape = {}
    const keys: { string } = {}
    const validators: { Types.Validate } = {}

    for key, fieldSchema in definitions do
        shape[key] = Schema.innerSchema(fieldSchema)
        table.insert(keys, key)
        table.insert(validators, Schema.validatorOf(fieldSchema))
    end

    const count = #keys

    return Schema.create<<infer_from_fields<T>, shape_from_fields<T>, nil>>("table", function(value: any): (boolean, any)
        if type(value) ~= "table" then
            return Issue.fail("invalid_type", `expected table, got {typeof(value)}`)
        end

        const parsed = {}
        local issues: { Types.ParseIssue }? = nil

        for index = 1, count do
            const key = keys[index]
            const ok, result = validators[index](value[key])

            if ok then
                parsed[key] = result

                continue
            end

            if issues == nil then
                issues = {}
            end

            for _, issue in result do
                table.insert(issues :: { Types.ParseIssue }, Issue.appendContext(issue, `index: {key}`))
            end
        end

        if strict then
            for key in value do
                if definitions[key] ~= nil then
                    continue
                end

                if issues == nil then
                    issues = {}
                end

                table.insert(issues :: { Types.ParseIssue }, Issue.appendContext(Issue.create("extra_key", "extra key provided"), `index: {key}`))
            end
        end

        if issues ~= nil then
            return false, issues
        end

        return true, parsed
    end, shape :: shape_from_fields<T>, nil)
end
