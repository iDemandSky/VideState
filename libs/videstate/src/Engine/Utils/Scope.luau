const Vide = require("../../../packages/roblox/Vide")

const untrack = Vide.untrack
const info = debug.info

-- What the last probe found.
local probedInScope = false

-- Vide has no way to ask for the current scope, and the error that `Vide.cleanup` raises outside one costs about 2 µs, as every error does. `Vide.untrack` calls its function directly outside a scope, and through `xpcall` inside one, so the function that called the probe tells the two apart without an error.
const function probe()
    probedInScope = info(2, "f") ~= untrack
end

-- Whether a Vide scope is running now, such as a component, a `Vide.root`, or an effect.
const function isInScope(): boolean
    untrack(probe)

    return probedInScope
end

-- Runs `callback` when the Vide scope that is running now is cleaned up, and returns whether one is running. The cleanup is still registered in a `pcall`, so if a later Vide changes `untrack` and the probe is wrong, the cleanup is only slower, never an error.
const function onCleanup(callback: () -> ()): boolean
    if not isInScope() then
        return false
    end

    const registered = pcall(Vide.cleanup, callback)

    return registered
end

return table.freeze({
    isInScope = isInScope,
    onCleanup = onCleanup,
})
