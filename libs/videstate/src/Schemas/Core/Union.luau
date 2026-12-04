const Types = require("./Types")
const Schema = require("./Schema")

type InnerSchema<S, M> = Types.InnerSchema<S, M>

type infer<T> = Types.infer<T>

type metadata<T> = Types.metadata<T>

type shape<T> = Types.shape<T>

-- A schema that accepts what either schema accepts, trying the first one first. When both fail, the issues of both are kept, the first one's first, as Typed did.
return function <SA, SB>(first: SA, second: SB)
    const validateFirst = Schema.validatorOf(first)
    const validateSecond = Schema.validatorOf(second)

    return Schema.create<<infer<SA> | infer<SB>, {
        left: InnerSchema<shape<SA>, metadata<SA>>,
        right: InnerSchema<shape<SB>, metadata<SB>>,
    }, nil>>("union", function(value: any): (boolean, any)
        const firstOk, firstResult = validateFirst(value)

        if firstOk then
            return true, firstResult
        end

        const secondOk, secondResult = validateSecond(value)

        if secondOk then
            return true, secondResult
        end

        const issues = table.clone(firstResult)

        for _, issue in secondResult do
            table.insert(issues, issue)
        end

        return false, issues
    end, {
        left = Schema.innerSchema(first),
        right = Schema.innerSchema(second),
    }, nil)
end
