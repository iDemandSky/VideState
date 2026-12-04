const Types = require("../Types")

-- How the debug tools read a handler. Every handler adds its record here when it is created, and the handler module installs the one function that reads a record. The keys are weak, so an entry goes away with its handler, and nothing is listed until a handler is tracked.
const records: { [any]: unknown } = setmetatable({}, {
    __mode = "k",
}) :: any

local inspector: ((record: unknown) -> Types.DebugSnapshot)? = nil

const function setInspector(value: (record: unknown) -> Types.DebugSnapshot)
    inspector = value
end

const function register(handler: unknown, record: unknown)
    records[handler] = record
end

-- The inspect function of a handler, or nil when the value is not a handler. It is made on each call, because only the debug tools ask.
const function get(handler: unknown): (() -> Types.DebugSnapshot)?
    const record = records[handler]

    if record == nil then
        return nil
    end

    const read = inspector :: (record: unknown) -> Types.DebugSnapshot

    return function(): Types.DebugSnapshot
        return read(record)
    end
end

return table.freeze({
    register = register,
    get = get,
    setInspector = setInspector,
})
