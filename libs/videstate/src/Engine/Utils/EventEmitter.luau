type Callback<Args...> = (Args...) -> ()


return function <Listener>(name)
    local container = {
        name = name,
        count = 1,
        listeners = {} :: { Listener }
    }

    function container.addListener(listener: Listener): number
        if typeof(listener) ~= "function" then
            error("listener must be a function", 3)
        end

        local id = container.count

        container.count += 1
        container.listeners[id] = listener

        return id
    end

    function container.removeListener(id: number)
        container.listeners[id] = nil
    end

    function container.emit<Args...>(...: Args...)
        local listeners = container.listeners

        if next(listeners) == nil then
            return
        end

        -- A snapshot, so a listener added during the emit waits for the next one, and one removed is skipped.
        local ids: { number } = {}
        local snapshot: { Listener } = {}

        for id, listener in listeners do
            table.insert(ids, id)
            table.insert(snapshot, listener)
        end

        for index, id in ids do
            const listener = snapshot[index]

            if listeners[id] == listener then
                local callback = listener :: Callback<Args...>
                callback(...)
            end
        end
    end

    return container
end
