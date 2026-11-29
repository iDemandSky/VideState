const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

const Info = VideState.info

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("rule handlers", function()
    it("updates sources and current state when switching states", function()
        local handler = VideState.dynamicRule(VideState.schemas.new({
            visible = VideState.schemas.boolean(),
        }), { name = "SwitchPanel" }).new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")

        expect(handler.sources.visible()).toBe(false)
        expect(handler.currentState()).toBe("Idle")

        handler.setState("Active")

        expect(handler.sources.visible()).toBe(true)
        expect(handler.currentState()).toBe("Active")
    end)

    it("notifies change listeners with state values and disconnects them", function()
        local handler = VideState.dynamicRule(VideState.schemas.new({
            visible = VideState.schemas.boolean(),
        }), { name = "ChangePanel" }).new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")

        local changes = {}
        local disconnect = handler.onChange(function(from, to)
            table.insert(changes, { from = from.visible, to = to.visible })
        end)

        handler.setState("Active")
        disconnect()
        disconnect()
        handler.setState("Idle")

        expect(#changes).toBe(1)
        expect(changes[1].from).toBe(false)
        expect(changes[1].to).toBe(true)
    end)

    it("runs exit and enter listeners for the states involved, in order", function()
        local handler = VideState.dynamicRule(VideState.schemas.new({
            opacity = VideState.schemas.float(),
        }), { name = "EnterExitPanel" }).new({
            Idle = { opacity = Vide.source(0) },
            Active = { opacity = Vide.source(1) },
            Hidden = { opacity = Vide.source(0) },
        }, "Idle")

        local events: { string } = {}

        handler.onExit("Idle", function(nextState)
            table.insert(events, "exit Idle to " .. nextState)
        end)

        local disconnectEnter = handler.onEnter("Active", function(previousState)
            table.insert(events, "enter Active from " .. previousState)
        end)

        handler.onChange(function()
            table.insert(events, "change")
        end)
        handler.onEnter("Hidden", function()
            table.insert(events, "enter Hidden")
        end)

        handler.setState("Active")

        expect(#events).toBe(3)
        expect(events[1]).toBe("exit Idle to Active")
        expect(events[2]).toBe("enter Active from Idle")
        expect(events[3]).toBe("change")

        -- The same state does not count as entering it again.
        handler.setState("Active")

        expect(#events).toBe(3)

        disconnectEnter()
        handler.setState("Idle")
        handler.setState("Active")

        local hasEnterAfterDisconnect = table.find(events, "enter Active from Idle", 3) ~= nil

        expect(hasEnterAfterDisconnect).toBe(false)

        expect(function()
            handler.onEnter("Missing", function() end)
        end).toThrow(`onEnter state "Missing" is not a state of this handler`)

        expect(function()
            handler.onExit("Idle", 1 :: any)
        end).toThrow("onExit callback must be a function")

        expect(function()
            handler.onEnter(1 :: any, function() end)
        end).toThrow("onEnter state name must be a string, got number")
    end)

    it("keeps state unchanged when switching to an unknown state", function()
        local handler = VideState.dynamicRule(VideState.schemas.new({
            visible = VideState.schemas.boolean(),
        }), { name = "UnknownPanel" }).new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")

        expect(function()
            handler.setState("Missing")
        end).toThrow("unknown state")

        expect(handler.sources.visible()).toBe(false)
        expect(handler.currentState()).toBe("Idle")
    end)

    it("routes sources to the active state", function()
        local idleVisible = Vide.source(false)
        local activeVisible = Vide.source(false)
        local handler = VideState.dynamicRule(VideState.schemas.new({
            visible = VideState.schemas.boolean(),
        }), { name = "RoutePanel" }).new({
            Idle = { visible = idleVisible },
            Active = { visible = activeVisible },
        }, "Idle")

        handler.sources.visible(true)

        expect(idleVisible()).toBe(true)
        expect(activeVisible()).toBe(false)

        handler.setState("Active")

        expect(handler.sources.visible()).toBe(false)
    end)

    it("rejects a state field that is not a Vide source", function()
        expect(function()
            VideState.dynamicRule(VideState.schemas.new({
                visible = VideState.schemas.boolean(),
            }), { name = "NonSourcePanel" }).new({
                Idle = { visible = Vide.source(false) },
                Active = { visible = true },
            }, "Idle")
        end).toThrow('state "Active" field "visible" must be a Vide source')
    end)

    it("names the state whose source does not match the schema", function()
        expect(function()
            VideState.dynamicRule(VideState.schemas.new({
                visible = VideState.schemas.boolean(),
            }), { name = "InvalidPanel" }).new({
                Idle = { visible = Vide.source(false) },
                Active = { visible = Vide.source("yes") },
            }, "Idle")
        end).toThrow('Invalid state "Active"')
    end)

    it("requires every state to provide each field source", function()
        expect(function()
            VideState.dynamicRule(VideState.schemas.new({
                visible = VideState.schemas.boolean(),
            }), { name = "MissingPanel" }).new({
                Idle = { visible = Vide.source(false) },
                Active = {},
            }, "Idle")
        end).toThrow('state "Active" is missing source for field "visible"')
    end)

    it("rejects a rule name that is already registered", function()
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "DuplicatePanel" })

        expect(function()
            VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "DuplicatePanel" })
        end).toThrow("Duplicate rule name: DuplicatePanel")
    end)

    it("stores rule metadata for lookup by name", function()
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "LookupPanel",
            description = "Shows a panel",
            tags = { "ui" },
        })

        local info = Info.get("LookupPanel")
        if not info then
            error("LookupPanel metadata was not registered")
        end
        expect(info.description or nil).toBe("Shows a panel")
        expect(info.tags and info.tags[1]).toBe("ui")
        expect(Info.get("UnregisteredPanel")).toBe(nil)
    end)

    it("finds rules by tags, lists tags, and checks a rule's tags", function()
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "TagPanelA",
            tags = { "infoTagMenu", "infoTagShared" },
        })
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "TagPanelB",
            tags = { "infoTagHud", "infoTagShared" },
        })
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "TagPanelC",
        })

        local shared = Info.getAllRulesWithTags("infoTagShared")
        local sharedNames = {}

        for _, rule in shared do
            table.insert(sharedNames, rule.name)
        end

        expect(table.concat(sharedNames, ",")).toBe("TagPanelA,TagPanelB")

        local both = Info.getAllRulesWithTags("infoTagShared", "infoTagMenu")

        expect(#both).toBe(1)
        expect(both[1].name).toBe("TagPanelA")
        expect(#Info.getAllRulesWithTags("infoTagMissing")).toBe(0)

        local tags = Info.getAllTags()

        expect(table.find(tags, "infoTagMenu") ~= nil).toBe(true)
        expect(table.find(tags, "infoTagHud") ~= nil).toBe(true)
        expect(table.find(tags, "infoTagShared") ~= nil).toBe(true)

        local sharedCount = 0

        for _, tag in tags do
            if tag == "infoTagShared" then
                sharedCount += 1
            end
        end

        expect(sharedCount).toBe(1)

        expect(Info.ruleHasTag("TagPanelA", "infoTagMenu")).toBe(true)
        expect(Info.ruleHasTag("TagPanelA", "infoTagHud")).toBe(false)
        expect(Info.ruleHasTag("TagPanelC", "infoTagMenu")).toBe(false)
        expect(Info.ruleHasTag("UnregisteredTagPanel", "infoTagMenu")).toBe(false)
    end)

    it("compares tags exactly without formatting them", function()
        VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "ExactTagPanel",
            tags = { "ExactTag", " spaced " },
        })

        expect(Info.ruleHasTag("ExactTagPanel", "ExactTag")).toBe(true)
        expect(Info.ruleHasTag("ExactTagPanel", "exacttag")).toBe(false)
        expect(Info.ruleHasTag("ExactTagPanel", "spaced")).toBe(false)
        expect(Info.ruleHasTag("ExactTagPanel", " spaced ")).toBe(true)
    end)

    it("adds and removes tags on a rule and reports whether they changed", function()
        local rule = VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "MutableTagPanel",
            tags = { "mutableOne" },
        })
        local handler = rule.new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")

        expect(table.concat(rule.getTags(), ",")).toBe("mutableOne")
        expect(table.isfrozen(rule.getTags())).toBe(true)

        expect(rule.hasTag("mutableOne")).toBe(true)
        expect(rule.hasTag("mutableTwo")).toBe(false)
        expect(rule.hasTag("mutableone")).toBe(false)

        expect(rule.addTags("mutableOne")).toBe(false)
        expect(rule.addTags("mutableOne", "mutableTwo", "mutableTwo")).toBe(true)
        expect(Info.ruleHasTag("MutableTagPanel", "mutableTwo")).toBe(true)
        expect(rule.hasTag("mutableTwo")).toBe(true)
        expect(table.concat(rule.getTags(), ",")).toBe("mutableOne,mutableTwo")
        expect(#(Info.get("MutableTagPanel") :: any).tags).toBe(2)

        expect(VideState.everyHandler.withTags("mutableTwo").count()).toBe(1)

        expect(rule.removeTags("missingTag")).toBe(false)
        expect(rule.removeTags("mutableOne", "missingTag")).toBe(true)
        expect(Info.ruleHasTag("MutableTagPanel", "mutableOne")).toBe(false)
        expect(VideState.everyHandler.withTags("mutableTwo").count()).toBe(1)

        handler.destroy()
    end)

    it("adds tags to a rule that was created without any", function()
        local rule = VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "UntaggedPanel" })

        expect(#rule.getTags()).toBe(0)
        expect(rule.addTags("lateTag")).toBe(true)
        expect(rule.getTags()[1]).toBe("lateTag")
        expect(Info.ruleHasTag("UntaggedPanel", "lateTag")).toBe(true)
    end)

    it("rejects missing or non-string tags", function()
        local rule = VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "BadTagPanel" })

        expect(function()
            rule.addTags()
        end).toThrow("addTags requires at least one tag")
        expect(function()
            rule.removeTags()
        end).toThrow("removeTags requires at least one tag")
        expect(function()
            rule.hasTag(5 :: any)
        end).toThrow("Tag must be a string, got number")
        expect(function()
            rule.addTags(5 :: any)
        end).toThrow("Tag 1 must be a string, got number")
    end)

    it("rejects invalid arguments for tag lookups", function()
        expect(function()
            Info.getAllRulesWithTags()
        end).toThrow("requires at least one tag")

        expect(function()
            Info.getAllRulesWithTags(1 :: any)
        end).toThrow("must be a string")

        expect(function()
            Info.ruleHasTag(1 :: any, "tag")
        end).toThrow("Rule name must be a string")

        expect(function()
            Info.ruleHasTag("TagPanelA", nil :: any)
        end).toThrow("Tag must be a string")
    end)

    it("rejects states outside allowedStateNames", function()
        local handler = VideState.dynamicRule(VideState.schemas.new({ visible = VideState.schemas.boolean() }), {
            name = "AllowedPanel",
            allowedStateNames = { "Idle", "Active" },
        })

        expect(function()
            handler.new({
                Idle = { visible = Vide.source(false) },
                Missing = { visible = Vide.source(true) },
            }, "Idle")
        end).toThrow('state "Missing" is not in allowedStateNames')
    end)
end)

describe("rule schemas", function()
    it("takes only a schema made with schemas.new", function()
        local fields = { visible = VideState.schemas.boolean() }

        expect(function()
            VideState.dynamicRule(fields :: any, { name = "SchemaPlainDynamic" })
        end).toThrow("dynamicRule expects a schema, not a table of fields")
        expect(function()
            VideState.staticRule(fields :: any, { name = "SchemaPlainStatic" })
        end).toThrow("staticRule expects a schema, not a table of fields")
        -- A table shaped like a schema object is still not one.
        expect(function()
            VideState.dynamicRule({ _fields = fields } :: any, { name = "SchemaLookalike" })
        end).toThrow("not a table of fields")
        expect(function()
            VideState.dynamicRule(nil :: any, { name = "SchemaMissing" })
        end).toThrow("expects a schema made with VideState.schemas.new, got nil")
    end)

    it("shares one schema between several rules", function()
        local schema = VideState.schemas.new({ visible = VideState.schemas.boolean() })
        local first = VideState.dynamicRule(schema, { name = "SchemaSharedFirst" })
        local second = VideState.staticRule(schema, { name = "SchemaSharedSecond" })

        local dynamicHandler = first.new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")
        local staticHandler = second.new({
            Idle = { visible = false },
            Active = { visible = true },
        }, "Active")

        expect(dynamicHandler.sources.visible()).toBe(false)
        expect(staticHandler.sources.visible()).toBe(true)
    end)
end)

describe("deprecated rule", function()
    it("still makes a working rule under the old name", function()
        local handler = VideState.rule({
            visible = VideState.schemas.boolean(),
        }, { name = "DeprecatedRulePanel" }).new({
            Idle = { visible = Vide.source(false) },
            Active = { visible = Vide.source(true) },
        }, "Idle")

        handler.setState("Active")

        expect(handler.sources.visible()).toBe(true)
        expect(VideState.rule ~= VideState.dynamicRule).toBe(true)
    end)

    it("still takes a plain table of fields", function()
        local plain = VideState.rule({ visible = VideState.schemas.boolean() }, { name = "DeprecatedRulePlain" })

        expect(plain.isStatic()).toBe(false)
    end)
end)
