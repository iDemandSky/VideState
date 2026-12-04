-- Turns the result of parsing one case into a string, so the parity test can compare it with the golden one. A parse that raises an error is described by its message without the script and line in front, because those move when the code changes.
const function describeValue(value: any): string
    if type(value) ~= "table" then
        return `{typeof(value)}({tostring(value)})`
    end

    local keys = {}

    for key in value do
        table.insert(keys, tostring(key))
    end

    table.sort(keys)

    local parts = {}

    for _, key in keys do
        table.insert(parts, `{key}={describeValue(value[key])}`)
    end

    return `\{{table.concat(parts, ",")}\}`
end

const function describeIssues(issues: { any }): string
    local parts = {}

    for _, issue in issues do
        table.insert(parts, `[{issue.context or ""}|{issue.type}|{issue.message}]`)
    end

    return table.concat(parts, " ")
end

const function stripLocation(message: string): string
    -- The first "name:line: " prefix is the script that raised the error.
    return (string.gsub(message, "^[^\n]-:%d+: ", ""))
end

return function(schema: any, value: any): string
    const ok, result = pcall(schema.parse, value)

    if not ok then
        return `error: {stripLocation(tostring(result))}`
    end

    if result.ok then
        return `ok: {describeValue(result.value)}`
    end

    return `issues: {describeIssues(result.issues)}`
end
