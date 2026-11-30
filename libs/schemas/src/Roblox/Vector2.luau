const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<Vector2>
    return Helper.createSchemaWithSource<<Vector2, nil, nil>>(
        "Vector2",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "Vector2", "Vector2")
        end,
        nil,
        nil
    )
end

