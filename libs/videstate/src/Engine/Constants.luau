-- Keys allowed in the options of `onTransition` and `animate`.
const OPTION_KEYS: { [string]: boolean } = {
    tweenDefault = true,
    tweenOverrides = true,
}

return table.freeze({
    MIN_STATES = 2,
    OPTION_KEYS = table.freeze(OPTION_KEYS),
})
