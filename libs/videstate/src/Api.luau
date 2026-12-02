const Engine = require("../packages/roblox/Engine")
const Core = require("../packages/roblox/Core")
const Schemas = require("../packages/roblox/Schemas")

-- Every field is written out, so the analyzer keeps the type of each function.
return table.freeze({
    -- SCHEMAS --
    -- Every builder and the functions that make a rule's schema. Every field is written out, so the analyzer keeps
    -- the type of each one.
    schemas = table.freeze({
        boolean = Schemas.boolean,
        enum = Schemas.enum,
        float = Schemas.float,
        integer = Schemas.integer,
        optional = Schemas.optional,
        union = Schemas.union,
        withDefault = Schemas.withDefault,
        string = Schemas.string,
        table = Schemas.table,
        record = Schemas.record,
        color3 = Schemas.color3,
        numberRange = Schemas.numberRange,
        numberSequence = Schemas.numberSequence,
        colorSequence = Schemas.colorSequence,
        udim = Schemas.udim,
        udim2 = Schemas.udim2,
        vector2 = Schemas.vector2,
        new = Schemas.new,
        extend = Schemas.extend,
        withDefaults = Schemas.withDefaults,
    }),

    -- RULES --
    -- The functions that make and extend a rule. Every field is written out, so the analyzer keeps the type of each one.
    rules = table.freeze({
        dynamic = Engine.rules.dynamic,
        static = Engine.rules.static,
        extendDynamic = Engine.rules.extendDynamic,
        extendStatic = Engine.rules.extendStatic,
    }),

    -- HANDLERS WITHOUT A RULE --
    handler = Engine.handler,
    staticHandler = Engine.staticHandler,

    -- EASING AND TWEEN --
    bezier = Core.bezier,
    spring = Core.spring,
    bounce = Core.bounce,
    easing = Core.easing,
    tween = Core.tween,

    -- REDUCED MOTION --
    setReducedMotion = Engine.setReducedMotion,
    isReducedMotion = Engine.isReducedMotion,

    -- TESTING --
    setManualClock = Engine.setManualClock,
    isManualClock = Engine.isManualClock,
    advanceClock = Engine.advanceClock,
    advanceClockUntilIdle = Engine.advanceClockUntilIdle,

    -- EVERY HANDLER --
    everyHandler = Engine.everyHandler,

    -- INFO --
    info = Engine.info,

    -- DEBUG --
    debug = Engine.debug,
})
