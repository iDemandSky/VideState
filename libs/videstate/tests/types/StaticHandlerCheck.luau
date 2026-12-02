const VideState = require("@VideState")

-- A static handler infers its values from the plain values of its states, whether the table is written straight into the call or kept in a local. Literals are widened, so a state can hold any string.
const inline = VideState.staticHandler({
    Idle = { transparency = 0, size = UDim2.fromScale(1, 1), label = "Play" },
    Hover = { transparency = 0.5, size = UDim2.fromScale(1.1, 1.1), label = "Play" },
}, "Idle")

const _inlineTransparency: number = inline.sources.transparency()
const _inlineSize: UDim2 = inline.sources.size()
const _inlineLabel: string = inline.sources.label()

const kept = table.freeze({
    Idle = table.freeze({ color = Color3.new(1, 1, 1), visible = true }),
    Busy = table.freeze({ color = Color3.new(1, 0, 0), visible = false }),
})
const fromLocal = VideState.staticHandler(kept, "Idle")
const _keptColor: Color3 = fromLocal.sources.color()
const _keptVisible: boolean = fromLocal.sources.visible()

-- `StaticHandlerStates` types the table from the values, and with the names every listed state is required.
const typed: VideState.StaticHandlerStates<{ transparency: number, color: Color3 }, "Idle" | "Hover"> = {
    Idle = { transparency = 0, color = Color3.new(1, 1, 1) },
    Hover = { transparency = 0.2, color = Color3.new(1, 0, 0) },
}
const fromTyped = VideState.staticHandler(typed, "Idle")

fromTyped.onTransition(function(from, to)
    const _fromColor: Color3 = from.color
    const _toTransparency: number = to.transparency
end)

const animated = fromTyped.animate()
const _animatedColor: Color3 = animated.color()

-- A static handler is a `Handler` like any other.
const _handler: VideState.Handler<{ transparency: number, color: Color3 }> = fromTyped

return nil
