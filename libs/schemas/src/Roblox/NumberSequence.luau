const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<NumberSequence>
    return Helper.createSchemaWithSource<<NumberSequence, nil, nil>>(
        "NumberSequence",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "NumberSequence", "NumberSequence")
        end,
        nil,
        nil
    )
end
