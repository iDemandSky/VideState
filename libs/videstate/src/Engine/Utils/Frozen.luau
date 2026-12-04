-- Whether a value and every table inside it are frozen, so it can never change. A frozen table can hold one that is not, so every level is checked.
const function isFrozenAllTheWay(value: unknown): boolean
    if type(value) ~= "table" then
        return true
    end

    if not table.isfrozen(value :: any) then
        return false
    end

    for _, inner in value :: { [unknown]: unknown } do
        if not isFrozenAllTheWay(inner) then
            return false
        end
    end

    return true
end

return table.freeze({
    isFrozenAllTheWay = isFrozenAllTheWay,
})
