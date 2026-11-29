-- The opt-in warning for a setting source that returns an invalid value. The transition keeps running with a
-- default, because an error inside the frame loop would stop it, so a typo would otherwise go unnoticed.
-- `VideState.debug.setFallbackWarnings` turns it on.
local enabled = false

const function setEnabled(value: boolean)
    enabled = value
end

const function isEnabled(): boolean
    return enabled
end

-- Warns that a source returned `received`, so the transition used `used` instead.
const function report(setting: string, received: unknown, used: unknown)
    warn(`VideState: the {setting} source returned {tostring(received)}, so the transition used {tostring(used)}`)
end

return table.freeze({
    setEnabled = setEnabled,
    isEnabled = isEnabled,
    report = report,
})
