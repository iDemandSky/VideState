const Lest = require("@Lest")
const Core = require("@Core")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("tween", function()
    it("returns a frozen copy with the same settings", function()
        local input = { duration = 0.3, easing = "quadOut", delay = 0.1 }
        local settings = Core.tween(input)

        expect(settings.duration).toBe(0.3)
        expect(settings.easing).toBe("quadOut")
        expect(settings.delay).toBe(0.1)
        expect(table.isfrozen(settings)).toBe(true)
        expect(settings ~= input).toBe(true)
    end)

    it("accepts sources, custom easings, and an empty table", function()
        local speed = function(): number
            return 1
        end
        local settings = Core.tween({
            duration = function(): number
                return 0.2
            end,
            easing = Core.bezier(0.25, 0.1, 0.25, 1),
            speed = speed,
        })

        expect(settings.speed).toBe(speed)
        expect(next(Core.tween({}))).toBe(nil)
    end)

    it("rejects a value that is not a table", function()
        expect(function()
            Core.tween(nil :: any)
        end).toThrow("tween expects a table, got nil")
    end)

    it("rejects an unknown key and invalid settings", function()
        expect(function()
            Core.tween({ durtion = 1 } :: any)
        end).toThrow("unknown key durtion")

        expect(function()
            Core.tween({ duration = -1 })
        end).toThrow("duration must be a finite non-negative number")

        expect(function()
            Core.tween({ easing = "wobble" :: any })
        end).toThrow("easing must be a known easing name")

        expect(function()
            Core.tween({ speed = 1 :: any })
        end).toThrow("speed must be a source")
    end)

    it("marks settings with a source as dynamic, and an override inherits it", function()
        local parse = Core.internal.parseSettings
        local constant = parse({ duration = 1, easing = "quadOut", delay = 0.5 })
        local withSpeed = parse({ speed = function(): number
            return 1
        end })
        local withDuration = parse({ duration = function(): number
            return 1
        end })

        expect(parse(nil).isDynamic).toBe(false)
        expect(constant.isDynamic).toBe(false)
        expect(withSpeed.isDynamic).toBe(true)
        expect(withDuration.isDynamic).toBe(true)
        expect(parse({ duration = 2 }, withSpeed).isDynamic).toBe(true)
        expect(parse({ duration = 2 }, constant).isDynamic).toBe(false)
    end)
end)
