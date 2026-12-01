const Types = require("../Types")

-- The functions of a handler that `everyHandler` calls. A handler of any rule has them.
export type Controls = {
    read pause: () -> (),
    read resume: () -> (),
    read finish: () -> (),
    read scaleSpeed: (options: Types.ScaleSpeedOptions) -> (),
    read setState: (stateName: string, options: Types.SetStateOptions?) -> (),
    read destroy: () -> (),
}

-- What the filters of a group read about a handler: the handler's own record. It is read through the functions below, which the handler module installs once, so a handler keeps no functions here.
export type Entry = {
    -- The name of the rule, which the tags of the rule are read from.
    read ruleName: string,
}

-- How the record of a handler is read. Installed once by the handler module, because this module cannot require it.
export type Readers = {
    -- The same snapshot the debug tools use, read each time so it is current.
    read inspect: (entry: Entry) -> Types.DebugSnapshot,
    -- Whether the handler has a state with this name.
    read hasState: (entry: Entry, stateName: string) -> boolean,
    -- Whether the rule of the handler lets it change from its current state to this one.
    read canChangeTo: (entry: Entry, stateName: string) -> boolean,
}

local readers: Readers? = nil

const function setReaders(value: Readers)
    readers = value
end

const function getReaders(): Readers
    return readers :: Readers
end

const function inspect(entry: Entry): Types.DebugSnapshot
    return getReaders().inspect(entry)
end

const function hasState(entry: Entry, stateName: string): boolean
    return getReaders().hasState(entry, stateName)
end

const function canChangeTo(entry: Entry, stateName: string): boolean
    return getReaders().canChangeTo(entry, stateName)
end

-- A handler together with what the filters read about it.
export type Member = {
    handler: Controls,
    entry: Entry,
    -- When the handler was created, compared to the others. The list is sorted by it.
    order: number,
}

-- Every live handler. The keys are weak, so a handler that nothing else holds is collected. An entry must not
-- hold its handler, or the key would stay alive.
const entries: { [Controls]: Entry } = setmetatable({}, { __mode = "k" }) :: any
const orders: { [Controls]: number } = setmetatable({}, { __mode = "k" }) :: any
local nextOrder = 0

const function add(handler: Controls, entry: Entry)
    nextOrder += 1
    entries[handler] = entry
    orders[handler] = nextOrder
end

-- A destroyed handler leaves the list.
const function remove(handler: Controls)
    entries[handler] = nil
    orders[handler] = nil
end

-- A snapshot, so a callback that creates a handler cannot change the list while it is walked. With `matches`,
-- only the handlers it accepts are listed. The list is in the order the handlers were created.
const function list(matches: ((entry: Entry) -> boolean)?): { Member }
    local members: { Member } = {}

    for handler, entry in entries do
        local isListed = matches == nil or matches(entry)

        if isListed then
            table.insert(members, {
                handler = handler,
                entry = entry,
                order = orders[handler] or 0,
            })
        end
    end

    table.sort(members, function(a: Member, b: Member): boolean
        return a.order < b.order
    end)

    return members
end

return table.freeze({
    add = add,
    remove = remove,
    list = list,
    setReaders = setReaders,
    inspect = inspect,
    hasState = hasState,
    canChangeTo = canChangeTo,
})
