const Types = require("./Types")

type ParseIssue = Types.ParseIssue

-- The issues of a failed check. The text matches Typed's, so an error message reads the same as it did with Typed.
const function create(issueType: string, message: string): ParseIssue
    return {
        type = issueType,
        message = message,
    }
end

-- A failed check with one issue, in the form `_validate` returns.
const function fail(issueType: string, message: string): (boolean, any)
    return false, { create(issueType, message) }
end

-- Puts the context of an outer schema in front of the issue's own, such as `index: outer; index: inner`.
const function appendContext(issue: ParseIssue, context: string): ParseIssue
    if issue.context then
        issue.context = `{context}; {issue.context}`
    else
        issue.context = context
    end

    return issue
end

const function formatIssue(issue: ParseIssue): string
    return `{if issue.context then `{issue.context}: ` else ""}{issue.type} - {issue.message}`
end

const function formatIssues(issues: { ParseIssue }): string
    local formatted = table.create(#issues)

    for _, issue in issues do
        table.insert(formatted, formatIssue(issue))
    end

    return table.concat(formatted, "\n")
end

return table.freeze({
    create = create,
    fail = fail,
    appendContext = appendContext,
    formatIssue = formatIssue,
    formatIssues = formatIssues,
})
