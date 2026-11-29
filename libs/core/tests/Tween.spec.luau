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

    it("merges a preset with changes and checks the result", function()
        local base = Core.tween({ duration = 0.15, easing = "quadOut" })
        local merged = Core.mergeTween(base, { easing = "backOut", delay = 0.1 })

        expect(merged.duration).toBe(0.15)
        expect(merged.easing).toBe("backOut")
        expect(merged.delay).toBe(0.1)
        expect(table.isfrozen(merged)).toBe(true)
        expect(base.easing).toBe("quadOut")
    end)

    it("rejects a merge with a bad table or a bad setting", function()
        local base = Core.tween({ duration = 0.15 })

        expect(function()
            Core.mergeTween(nil :: any, {})
        end).toThrow("mergeTween base must be a table, got nil")

        expect(function()
            Core.mergeTween(base, 1 :: any)
        end).toThrow("mergeTween changes must be a table, got number")

        expect(function()
            Core.mergeTween(base, { duration = -1 })
        end).toThrow("duration must be a finite non-negative number")
    end)
end)
