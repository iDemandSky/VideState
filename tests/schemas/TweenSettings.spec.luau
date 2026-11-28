const Lest = require("@Lest")
const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local describe, it, expect = Lest.describe, Lest.it, Lest.expect

describe("tweenSettings", function()
    it("returns a frozen copy with the same settings", function()
        local input = { duration = 0.3, easing = "quadOut", delay = 0.1 }
        local settings = VideState.tweenSettings(input)

        expect(settings.duration).toBe(0.3)
        expect(settings.easing).toBe("quadOut")
        expect(settings.delay).toBe(0.1)
        expect(table.isfrozen(settings)).toBe(true)
        expect(settings ~= input).toBe(true)
    end)

    it("accepts sources, custom easings, and an empty table", function()
        local speed = Vide.source(1)
        local settings = VideState.tweenSettings({
            duration = Vide.source(0.2),
            easing = VideState.bezier(0.25, 0.1, 0.25, 1),
            speed = speed,
        })

        expect(settings.speed).toBe(speed)
        expect(next(VideState.tweenSettings({}))).toBe(nil)
    end)

    it("rejects a value that is not a table", function()
        expect(function()
            VideState.tweenSettings(nil :: any)
        end).toThrow("tweenSettings expects a table, got nil")
    end)

    it("rejects an unknown key and invalid settings", function()
        expect(function()
            VideState.tweenSettings({ durtion = 1 } :: any)
        end).toThrow("unknown key durtion")

        expect(function()
            VideState.tweenSettings({ duration = -1 })
        end).toThrow("duration must be a finite non-negative number")

        expect(function()
            VideState.tweenSettings({ easing = "wobble" :: any })
        end).toThrow("easing must be a known easing name")

        expect(function()
            VideState.tweenSettings({ speed = 1 :: any })
        end).toThrow("speed must be a source")
    end)

    it("works as tweenDefault", function()
        local handler = VideState.rule({
            opacity = VideState.float(),
        }, { name = "TweenSettingsPanel" }).new({
            Idle = { opacity = Vide.source(0) },
            Active = { opacity = Vide.source(1) },
        }, "Idle")

        local disconnect = handler.onTransition(function() end, {
            tweenDefault = VideState.tweenSettings({ duration = 0.5, easing = "quadOut" }),
        })

        disconnect()
        handler.destroy()
    end)

    it("merges a preset with changes and checks the result", function()
        local base = VideState.tweenSettings({ duration = 0.15, easing = "quadOut" })
        local merged = VideState.mergeTweenSettings(base, { easing = "backOut", delay = 0.1 })

        expect(merged.duration).toBe(0.15)
        expect(merged.easing).toBe("backOut")
        expect(merged.delay).toBe(0.1)
        expect(table.isfrozen(merged)).toBe(true)
        expect(base.easing).toBe("quadOut")
    end)

    it("rejects a merge with a bad table or a bad setting", function()
        local base = VideState.tweenSettings({ duration = 0.15 })

        expect(function()
            VideState.mergeTweenSettings(nil :: any, {})
        end).toThrow("mergeTweenSettings base must be a table, got nil")

        expect(function()
            VideState.mergeTweenSettings(base, 1 :: any)
        end).toThrow("mergeTweenSettings changes must be a table, got number")

        expect(function()
            VideState.mergeTweenSettings(base, { duration = -1 })
        end).toThrow("duration must be a finite non-negative number")
    end)
end)
