const Vide = require("@packages/Vide")
const VideState = require("@VideState")

-- A handler without a rule infers its values from the Vide sources of its states, whether the table is written straight into the call or kept in a local.
const inline = VideState.handler({
    Idle = { transparency = Vide.source(0), size = Vide.source(UDim2.fromScale(1, 1)) },
    Hover = { transparency = Vide.source(0.5), size = Vide.source(UDim2.fromScale(1.1, 1.1)) },
}, "Idle")

const _inlineTransparency: Vide.Source<number> = inline.sources.transparency
const _inlineSize: UDim2 = inline.sources.size()

const kept = {
    Idle = { label = Vide.source("Idle"), visible = Vide.source(true) },
    Busy = { label = Vide.source("Busy"), visible = Vide.source(false) },
}
const fromLocal = VideState.handler(kept, "Idle")
const _label: string = fromLocal.sources.label()
const _visible: boolean = fromLocal.sources.visible()

-- `HandlerStates` types the table from the values, so the analyzer says what each source must hold, and with the names every listed state is required.
const typed: VideState.HandlerStates<{ transparency: number, color: Color3 }, "Idle" | "Hover"> = {
    Idle = { transparency = Vide.source(0), color = Vide.source(Color3.new(1, 1, 1)) },
    Hover = { transparency = Vide.source(0.2), color = Vide.source(Color3.new(1, 0, 0)) },
}
const fromTyped = VideState.handler(typed, "Idle")
const _color: Color3 = fromTyped.sources.color()

-- The values type reaches the transition features.
fromTyped.onTransition(function(from, to)
    const _fromColor: Color3 = from.color
    const _toTransparency: number = to.transparency
end)

const animated = fromTyped.animate()
const _animatedColor: Color3 = animated.color()

-- A handler without a rule is a `Handler` like any other.
const _handler: VideState.Handler<{ transparency: number, color: Color3 }> = fromTyped

return nil
