--!nocheck
-- Mistakes the analyzer reports for a handler without a rule. `--!nocheck` keeps them out of the normal diagnostics; remove it to see each error.
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

const inferred = VideState.handler({
    Idle = { transparency = Vide.source(0) },
    Hover = { transparency = Vide.source(1) },
}, "Idle")

-- Error: the source holds a number.
const _wrong: string = inferred.sources.transparency()

-- Error: the source must hold a number.
const _wrongValue: VideState.HandlerStates<{ transparency: number }> = {
    Idle = { transparency = Vide.source("0") },
    Hover = { transparency = Vide.source(1) },
}

-- Error: the state "Hover" is missing.
const _missing: VideState.HandlerStates<{ transparency: number }, "Idle" | "Hover"> = {
    Idle = { transparency = Vide.source(0) },
}

const inferredStatic = VideState.staticHandler({
    Idle = { transparency = 0 },
    Hover = { transparency = 1 },
}, "Idle")

-- Error: the value is a number.
const _wrongStatic: string = inferredStatic.sources.transparency()

-- Error: the value must be a number.
const _wrongStaticValue: VideState.StaticHandlerStates<{ transparency: number }> = {
    Idle = { transparency = "0" },
    Hover = { transparency = 1 },
}

-- Error: the state "Hover" is missing.
const _missingStatic: VideState.StaticHandlerStates<{ transparency: number }, "Idle" | "Hover"> = {
    Idle = { transparency = 0 },
}

return nil
