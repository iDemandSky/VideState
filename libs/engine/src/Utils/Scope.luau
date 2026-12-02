const Vide = require("../../packages/roblox/Vide")

-- Runs `callback` when the Vide scope that is running now is cleaned up, and returns whether one is running. Vide raises an error for a cleanup outside a scope and has no other way to ask for the scope, so the error is caught.
const function onCleanup(callback: () -> ()): boolean
    const inScope = pcall(Vide.cleanup, callback)

    return inScope
end

return table.freeze({
    onCleanup = onCleanup,
})
