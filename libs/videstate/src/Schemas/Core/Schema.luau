const Types = require("./Types")
const Issue = require("./Issue")

type Validate = Types.Validate

-- `cast` does nothing at runtime, so every schema shares one.
const function cast(value: any): any
    return value
end

-- Makes a schema from its check. `parse`, `unwrapParse`, and `cast` are the public functions every schema has, and `_validate` is the check itself, which other schemas call directly so a value that passes allocates nothing.
const function create<T, S, M>(name: string, validate: Validate, shape: S, metadata: M): Types.Schema<T, S, M>
    return {
        type = name,
        shape = shape,
        metadata = metadata,
        _validate = validate,
        parse = function(value: any): Types.ParseResult<T>
            const ok, result = validate(value)

            if ok then
                return {
                    ok = true,
                    value = result,
                }
            end

            return {
                ok = false,
                issues = result,
            }
        end,
        unwrapParse = function(value: any): T
            const ok, result = validate(value)

            if not ok then
                error(Issue.formatIssues(result))
            end

            return result
        end,
        cast = cast,
    } :: any
end

-- The check of any schema. A schema made elsewhere, without `_validate`, is checked through its `parse`.
const function validatorOf(schema: any): Validate
    const validate = schema._validate

    if type(validate) == "function" then
        return validate
    end

    return function(value: any): (boolean, any)
        const result = schema.parse(value)

        if result.ok then
            return true, result.value
        end

        return false, result.issues
    end
end

-- The type, shape, and metadata of a schema, without its functions, as Typed keeps them in the shape of `table` and `union`.
const function innerSchema<S>(schema: S): Types.InnerSchema<Types.shape<S>, Types.metadata<S>>
    const source = schema :: any

    return {
        type = source.type,
        metadata = source.metadata,
        shape = source.shape,
    }
end

return table.freeze({
    create = create,
    validatorOf = validatorOf,
    innerSchema = innerSchema,
})
