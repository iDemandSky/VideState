-- The whole VideState API in one table, for the tests: the engine, the schemas, and the core. The published `videstate`
-- package does the same.
-- Instance requires, so the place loads the processed package instead of the bundler reading `src/`.
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const packages = ReplicatedStorage:WaitForChild("packages"):WaitForChild("roblox")
const Engine = require(ReplicatedStorage:WaitForChild("VideStateEngine"))
const Core = require(packages:WaitForChild("Core"))
const Schemas = require(packages:WaitForChild("Schemas"))

export type Easing = Core.Easing
export type DebugSnapshot = Engine.DebugSnapshot

local api: { [string]: any } = {}

for _, module in { Schemas :: any, Core :: any, Engine :: any } do
    for key, value in module do
        if key ~= "internal" then
            api[key] = value
        end
    end
end

return table.freeze(api)
