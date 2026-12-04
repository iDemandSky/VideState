const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<NumberRange>
    return Helper.createSchemaWithSource<<NumberRange, nil, nil>>(
        "NumberRange",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "NumberRange", "NumberRange")
        end,
        nil,
        nil
    )
end
