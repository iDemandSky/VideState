const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

-- An error for a mistake in the user's code has to point at the user's line, not at a line inside VideState. Each case below makes one mistake, and its error must start with this script and a line number. The settings of a tween and the batched error of `everyHandler.setState` have no location on purpose, so they are not listed.
describe("errors blame the caller", function()
    it("for every mistake in a call", function()
        const here = debug.info(1, "s")
        local schema = VideState.schemas.new({ alpha = VideState.schemas.float({ min = 0, max = 1 }) })
        local rule = VideState.rules.dynamic(schema, { name = "ErrorBlameDynamic", allowedTransitions = { Idle = { "A" } } })
        local static = VideState.rules.static(schema, { name = "ErrorBlameStatic" })
        local function states()
            return { Idle = { alpha = Vide.source(0) }, A = { alpha = Vide.source(1) }, B = { alpha = Vide.source(1) } }
        end
        local handler = rule.new(states(), "Idle")
        local cases: { { any } } = {
            { "setState unknown state", function() handler.setState("Missing") end },
            { "setState not a string", function() (handler :: any).setState(5) end },
            { "setState blocked change", function() handler.setState("B") end },
            { "setState bad options", function() (handler :: any).setState("A", { nope = true }) end },
            { "onChange not a function", function() (handler :: any).onChange(5) end },
            { "onEnter unknown state", function() handler.onEnter("Missing", function() end) end },
            { "onTransition not a function", function() (handler :: any).onTransition(5) end },
            { "onPause not a function", function() (handler :: any).onPause(5) end },
            { "onFinish not a function", function() (handler :: any).onFinish(5) end },
            { "playSequence bad steps", function() (handler :: any).playSequence({}) end },
            { "new unknown initial", function() rule.new(states(), "Missing") end },
            { "new invalid value", function() rule.new({ Idle = { alpha = Vide.source(5) }, A = { alpha = Vide.source(1) } }, "Idle") end },
            { "new not a source", function() (rule :: any).new({ Idle = { alpha = 0 }, A = { alpha = Vide.source(1) } }, "Idle") end },
            { "new one state", function() rule.new({ Idle = { alpha = Vide.source(0) } }, "Idle") end },
            { "new third argument", function() (rule :: any).new(states(), "Idle", {}) end },
            { "handler not a table", function() (VideState :: any).handler(5, "Idle") end },
            { "handler not a source", function() (VideState :: any).handler({ Idle = { alpha = Vide.source(0) }, A = { alpha = 1 } }, "Idle") end },
            { "handler unknown initial", function() VideState.handler(states(), "Missing") end },
            { "handler one state", function() VideState.handler({ Idle = { alpha = Vide.source(0) } }, "Idle") end },
            { "handler bad state name", function() (VideState :: any).handler({ [5] = { alpha = Vide.source(0) }, A = { alpha = Vide.source(1) } }, "A") end },
            { "handler setState unknown state", function() VideState.handler(states(), "Idle").setState("Missing") end },
            { "staticHandler not a table", function() (VideState :: any).staticHandler(5, "Idle") end },
            { "staticHandler state not a table", function() (VideState :: any).staticHandler({ Idle = { alpha = 0 }, A = 5 }, "Idle") end },
            { "staticHandler a source", function() (VideState :: any).staticHandler({ Idle = { alpha = 0 }, A = { alpha = Vide.source(1) } }, "Idle") end },
            { "staticHandler unknown initial", function() VideState.staticHandler({ Idle = { alpha = 0 }, A = { alpha = 1 } }, "Missing") end },
            { "staticHandler one state", function() VideState.staticHandler({ Idle = { alpha = 0 } }, "Idle") end },
            { "staticHandler bad state name", function() (VideState :: any).staticHandler({ [5] = { alpha = 0 }, A = { alpha = 1 } }, "A") end },
            { "staticHandler third argument", function() (VideState :: any).staticHandler({ Idle = { alpha = 0 }, A = { alpha = 1 } }, "Idle", {}) end },
            { "staticHandler write to source", function() local h = VideState.staticHandler({ Idle = { alpha = 0 }, A = { alpha = 1 } }, "Idle"); (h.sources :: any).alpha(1) end },
            { "static new invalid value", function() static.new({ Idle = { alpha = 5 }, A = { alpha = 1 } }, "Idle") end },
            { "static new unknown initial", function() static.new({ Idle = { alpha = 0 }, A = { alpha = 1 } }, "Missing") end },
            { "static write to source", function() local h = static.new({ Idle = { alpha = 0 }, A = { alpha = 1 } }, "Idle"); (h.sources :: any).alpha(1) end },
            { "rules.dynamic plain table", function() (VideState.rules :: any).dynamic({ alpha = VideState.schemas.float() }, { name = "ErrorBlamePlain" }) end },
            { "rules.dynamic duplicate", function() VideState.rules.dynamic(schema, { name = "ErrorBlameDynamic" }) end },
            { "schemas.float bad option", function() VideState.schemas.float({ min = 2, max = 1 }) end },
            { "withDefault bad default", function() VideState.schemas.withDefault(VideState.schemas.float({ max = 1 }), 5) end },
            { "schemas.integer bad option", function() (VideState.schemas :: any).integer({ min = 1.5 }) end },
            { "schemas.float bad step", function() (VideState.schemas :: any).float({ step = -1 }) end },
            { "schemas.string bad truncate", function() (VideState.schemas :: any).string({ truncate = 1 }) end },
            { "schemas.enum no values", function() (VideState.schemas :: any).enum() end },
            { "schemas.enum bad value", function() (VideState.schemas :: any).enum(5) end },
            { "schemas.optional not a schema", function() (VideState.schemas :: any).optional(5) end },
            { "schemas.union not a schema", function() (VideState.schemas :: any).union(5, 6) end },
            { "schemas.withDefault not a schema", function() (VideState.schemas :: any).withDefault(5, 6) end },
            { "schemas.table not a table", function() (VideState.schemas :: any).table(5) end },
            { "schemas.record bad field", function() (VideState.schemas :: any).record({ a = 5 }) end },
            { "schemas.new bad field", function() (VideState.schemas :: any).new({ a = 5 }) end },
            { "schemas.extend redefine", function() VideState.schemas.extend(schema, { alpha = VideState.schemas.float() }) end },
            { "schemas.withDefaults unknown", function() (VideState.schemas :: any).withDefaults(schema, { nope = 1 }) end },
            { "extendDynamic duplicate", function() VideState.rules.extendDynamic(rule, VideState.schemas.new({ extra = VideState.schemas.float() }), { name = "ErrorBlameDynamic" }) end },
            { "extendDynamic static base", function() (VideState.rules :: any).extendDynamic(static, VideState.schemas.new({ extra = VideState.schemas.float() }), { name = "ErrorBlameX" }) end },
            { "rules.static duplicate", function() VideState.rules.static(schema, { name = "ErrorBlameStatic" }) end },
            { "new state not allowed", function() VideState.rules.dynamic(schema, { name = "ErrorBlameAllowed", allowedStateNames = { "Idle", "A" } }).new({ Idle = { alpha = Vide.source(0) }, Z = { alpha = Vide.source(1) } }, "Idle") end },
            { "new missing source", function() VideState.rules.dynamic(VideState.schemas.new({ alpha = VideState.schemas.float(), beta = VideState.schemas.float() }), { name = "ErrorBlameMissing" }).new({ Idle = { alpha = Vide.source(0), beta = Vide.source(0) }, A = { alpha = Vide.source(1) } }, "Idle") end },
            { "everyHandler.setState not a string", function() (VideState.everyHandler :: any).setState(5) end },
            { "setState invalid value", function() local h = rule.new(states(), "Idle"); (h.sources :: any).alpha(1); local s2 = states(); local h2 = rule.new(s2, "Idle"); (s2.A.alpha :: any)(9); h2.setState("A") end },
            { "info.register duplicate", function() VideState.info.register({ name = "ErrorBlameDynamic" }) end },
        }

        local wrong: { string } = {}

        for _, case in cases do
            local ok, message = pcall(case[2])
            local text = if ok then "no error" else tostring(message)
            local blamesCaller = string.sub(text, 1, #here + 1) == `{here}:`

            if not blamesCaller then
                -- Only the first line of the message, so the list stays readable.
                const firstLine = string.match(text, "^[^\n]*") or text

                table.insert(wrong, `{case[1]}: {firstLine}`)
            end
        end

        handler.setState("A")
        handler.destroy()

        local ok, message = pcall(function()
            handler.setState("Idle")
        end)

        expect(ok).toBe(false)

        if string.sub(tostring(message), 1, #here + 1) ~= `{here}:` then
            table.insert(wrong, `setState after destroy: {tostring(message)}`)
        end

        if #wrong > 0 then
            error(`{#wrong} errors do not blame the caller:\n{table.concat(wrong, "\n")}`, 0)
        end
    end)
end)
