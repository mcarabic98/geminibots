-- Behavioral checks with DRR-shaped entities; run with Lua 5.1.
local now, nextIndex = 100, 0
function CurTime() return now end
function IsValid(v) return type(v) == "table" and v.valid == true end
function istable(v) return type(v) == "table" end
math.Rand = function(a) return a end
local vector = {}
vector.__index = vector
function Vector(x, y, z) return setmetatable({x = x, y = y, z = z}, vector) end
function vector:DistToSqr(v) return (self.x-v.x)^2 + (self.y-v.y)^2 + (self.z-v.z)^2 end
function vector:Distance(v) return math.sqrt(self:DistToSqr(v)) end
vector.__add = function(a,b) return Vector(a.x+b.x,a.y+b.y,a.z+b.z) end
vector.__mul = function(a,b) return Vector(a.x*b,a.y*b,a.z*b) end
function Angle(p,y,r) return {p=p,y=y,r=r} end
local timers, pending, hooks = {}, {}, {}
timer = {Create = function(name, _, _, fn) timers[name] = fn end,
    Simple = function(_, fn) pending[#pending+1] = fn end}
hook = {Add = function(name, _, fn) hooks[name] = fn end}
local blocked = false
util = {TraceLine = function() return {Hit = blocked} end}
DRONES_REWRITE = {Modules = {}}
scripted_ents = {GetStored = function() return {} end}
local drones, bots = {}, {}
local function entity()
    nextIndex = nextIndex + 1
    local e = {valid = true, index = nextIndex, pos = Vector(0,0,0)}
    function e:EntIndex() return self.index end
    function e:GetPos() return self.pos end
    function e:WorldSpaceCenter() return self.pos end
    function e:GetParent() return nil end
    return e
end
local function drone(x)
    local d = entity()
    d.IS_DRR, d.pos, d.ValidWeapons, d.fuel, d.MaxFuel, d.ShouldConsumeFuel = true, Vector(x,0,0), {}, 1, 100, true
    function d:GetClass() return "dronesrewrite_gunner" end
    function d:GetDriver() return self.driver end
    function d:IsDroneDestroyed() return self.destroyed or false end
    function d:SetupOwner(p) self.Owner = p end
    function d:AddModule(name) self[name] = true end
    function d:GetNWInt() return 100 end
    function d:SetHealth(hp) self.hp = hp end
    function d:GetFuel() return self.fuel end
    function d:SetFuel(v) self.fuel = v end
    function d:SetPos(p) self.pos = p end
    function d:SetAngles() end
    function d:Spawn() end
    function d:Activate() end
    drones[#drones+1] = d
    return d
end
ents = {FindInSphere = function() return drones end, FindByClass = function() return drones end,
    Create = function() return drone(0) end}
function SafeRemoveEntity(e) e.valid = false end
GeminiBots = {
    Config = {Enabled = true, Targeting = {Mode = "both"}, Drones = {
        Enabled = true, Steal = true, StealChance = 1, Chance = 0, Max = 3, Maintain = true, RoleTypes = false}},
    Navigator = {Stop = function(_, b) b.path, b.forwardMove = nil, 0 end},
    Vision = {IsValidTarget = function() return true end},
    Debug = function() end,
    GetAllBots = function() return bots end,
    GetBot = function(_, p) return bots[p] end,
    FSM = {SetState = function(_, b, state) b.state = state end},
}
local function bot()
    local p = entity()
    function p:Alive() return not self.dead end
    function p:InVehicle() return self.seated or false end
    function p:IsOnGround() return true end
    function p:EyePos() return self.pos end
    function p:EmitSound() end
    function p:GetForward() return Vector(1,0,0) end
    function p:GetAngles() return Angle(0,0,0) end
    local b = {ply = p, state = "idle"}
    bots[p] = b
    return b
end
local function complete()
    local work = pending
    pending = {}
    for _, fn in ipairs(work) do fn() end
end
dofile("lua/geminibots/server/compat/sv_drones.lua")
local M = GeminiBots.Drones
local b, d = bot(), drone(900)
timers.GeminiBots_Drones_Director()
assert(b.GeminiDroneSteal and b.state == "investigate", "no approach assigned")
assert(not M:UpdateBot(b) and not b.GeminiDroneDeploy, "hacked from afar")
b.ply.pos = Vector(800,0,0)
assert(M:UpdateBot(b) and b.GeminiDroneDeploy, "assigned thief never began hacking")
b.forwardMove = 400
assert(M:UpdateBot(b) and b.forwardMove == 0, "hacker kept walking")
blocked = true
complete()
assert(not b.GeminiDroneEnt and not d.Owner, "hacked through a wall")
blocked = false
timers.GeminiBots_Drones_Director()
b.ply.pos = Vector(0,0,0)
complete()
assert(not b.GeminiDroneEnt, "hack completed out of range")
b.ply.pos = Vector(800,0,0)
timers.GeminiBots_Drones_Director()
GeminiBots.Config.Drones.Enabled = false
complete()
assert(not b.GeminiDroneEnt, "disabled addon completed hacking")
GeminiBots.Config.Drones.Enabled = true
timers.GeminiBots_Drones_Director()
complete()
assert(b.GeminiDroneEnt == d and d.Owner == b.ply, "hack did not transfer ownership")
assert(b.ply.dronesrewrite_friends[1] == b.ply:EntIndex(), "friends delayed until maintenance")
timers.GeminiBots_Drones_Maintain()
assert(d.fuel == 100, "fuel refill failed")
d.Owner = entity()
timers.GeminiBots_Drones_Maintain()
assert(not b.GeminiDroneEnt and not d.GeminiBotOwner, "external ownership change ignored")
drones = {}
now = 200
GeminiBots.Config.Drones.Steal = false
timers.GeminiBots_Drones_Director()
local old = b.GeminiDroneDeploy
assert(old)
M:CancelActions(b)
now = 240
timers.GeminiBots_Drones_Director()
local replacement = b.GeminiDroneDeploy
assert(replacement and replacement ~= old)
table.remove(pending, 1)()
assert(b.GeminiDroneDeploy == replacement, "old timer consumed replacement action")
assert(M:UpdateBot(b), "deployment did not hold bot still")
complete()
assert(IsValid(b.GeminiDroneEnt), "deployment failed")
b.ply.dead = true
timers.GeminiBots_Drones_Maintain()
assert(not b.GeminiDroneEnt, "dead owner retained drone")
local c, spare = bot(), drone(900)
c.GeminiDroneSteal = {drone = spare, deadline = now - 1}
c.investigateKind, c.path, c.forwardMove = "drone", {}, 400
assert(not M:UpdateBot(c) and not c.GeminiDroneSteal and not c.path, "expired approach retained path")
c.GeminiDroneDeploy = {}
hooks.PlayerDeath(c.ply)
assert(not c.GeminiDroneDeploy, "death left pending deployment")
spare.driver = entity()
GeminiBots.Config.Targeting.Mode = "players"
assert(M:IsHostileDrone(c, spare), "players mode rejected piloted drone")
GeminiBots.Config.Targeting.Mode = "npcs"
assert(not M:IsHostileDrone(c, spare), "NPC mode targeted a player-piloted drone")
spare.driver, spare.Buffer = nil, {Enemy = entity()}
assert(M:IsHostileDrone(c, spare), "NPC mode rejected fighting AI drone")
GeminiBots.Config.Targeting.Mode = "players"
assert(not M:IsHostileDrone(c, spare), "players mode targeted autonomous drone")
print("DRR approach, hack, timers, ownership and maintenance checks OK")
