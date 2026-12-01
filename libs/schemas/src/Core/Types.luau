-- The shape of a schema and of its results. The public types match those of Typed (typed/engine, Copyright 2026 metamethods, MIT License), so a schema looks the same to the analyzer as it did when VideState used Typed.

export type ParseIssue = {
    type: string,
    message: string,
    context: string?,
}

export type ParseResultOk<T> = { ok: true, value: T }

export type ParseResultErr = {
    ok: false,
    issues: { ParseIssue },
}

export type ParseResult<T> = ParseResultOk<T> | ParseResultErr

export type InnerSchema<S = nil, M = nil> = {
    type: string,
    shape: S,
    metadata: M,
}

export type Schema<T, S = nil, M = nil> = {
    type: string,
    infer: T,
    shape: S,
    metadata: M,
    parse: (value: any) -> ParseResult<T>,
    unwrapParse: (value: any) -> T,
    cast: (value: T) -> T,
}

export type infer<T> = index<T, "infer">

export type metadata<T> = index<T, "metadata">

export type shape<T> = index<T, "shape">

export type UnknownSchema = Schema<unknown, unknown, unknown>

export type SchemaFromGeneric<S> = Schema<infer<S>, shape<S>, metadata<S>>

-- The private check of a schema. It returns `true` and the parsed value, or `false` and the issues. A value that passes allocates nothing.
export type Validate = (value: any) -> (boolean, any)

return table.freeze({})
