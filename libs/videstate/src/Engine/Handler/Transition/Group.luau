const Core = require("../../../Core")

-- The tween group of the core, which steps the values of one transition.
export type Group<T> = Core.Group<T>

return Core.internal.group
