-- Lua 5.1 regression checks for LVS lifecycle; no Garry's Mod required.
local now = 100
function CurTime() return now end
function IsValid(ent) return type(ent) == "table" and ent.valid == true end
function isfunction(fn) return type(fn) == "function" end
hook = {Add = function() end, Run = function() end}
timer = {Create = function() end}
local stops = 0
GeminiBots = {
    Config = {Enabled = true, LVS = {Enabled = true, AttackVehicles = true}, Targeting = {Mode = "both"}},
    Navigator = {Stop = function() stops = stops + 1 end},
    FSM = {States = {}, RegisterState = function(self, name, state) self.States[name] = state end},
    Vision = {IsValidTarget = function() return true end},
}
dofile("lua/geminibots/server/compat/sv_lvs.lua")
local M = GeminiBots.LVS
local function vehicle()
    local seat = {valid = true}
    function seat:GetDriver() return self.driver end
    local veh = {valid = true, LVS = true, aiTeam = 1}
    function veh:GetDriverSeat() return seat end
    function veh:IsDestroyed() return self.destroyed or false end
    function veh:GetAITEAM() return self.aiTeam end
    function veh:GetAI() return self.ai or false end
    function veh:GetVehicleType() return "car" end
    function veh:IsInitialized() return true end
    function veh:GetlvsLockedStatus() return self.locked or false end
    function veh:GetVelocity() return {Length = function() return 0 end} end
    function veh:IsUseAllowed() return true end
    function veh:GetPassengerSeats() return self.passengers or {} end
    function veh:SetNWGear(gear) self.gear = gear end
    function veh:StopEngine() self.stopped = true end
    return veh, seat
end
local function player()
    local ply = {valid = true, keys = {}}
    function ply:InVehicle() return self.vehicle ~= nil end
    function ply:lvsGetVehicle() return self.vehicle end
    function ply:lvsSetInput(key, value) self.keys[key] = value end
    function ply:lvsGetAITeam() return self.aiTeam or 1 end
    function ply:ExitVehicle() self.vehicle:GetDriverSeat().driver = nil self.vehicle = nil end
    return ply
end

-- A respawn/unregister of a pedestrian must not clear combat or navigation.
local ply = player()
local bot = {ply = ply, target = {}}
local target = bot.target
M:Release(bot, true)
assert(bot.target == target and stops == 0, "pedestrian release changed state")
assert(not M:IsHostile(bot, vehicle()), "LVS absent must be inert")

LVS = {GetVehicles = function() return {} end}
local veh, seat = vehicle()
assert(M:CanEnter(bot, veh))
veh.locked = true
assert(not M:CanEnter(bot, veh))
veh.locked = false
M.Reservations[veh] = {ply = player()}
assert(not M:CanEnter(bot, veh), "another bot's reservation ignored")
M.Reservations[veh] = nil
seat.driver = player()
assert(not M:CanEnter(bot, veh), "occupied driver seat ignored")
seat.driver = nil
ply.vehicle, seat.driver = veh, ply
bot.lvsVehicle, bot.lvsDriving = veh, true
bot.lvsOldGear = 2
bot.lvsRestoreMouseAim = true
ply._lvsMouseAim = false
M.Reservations[veh] = bot
M:Release(bot, true)
assert(not ply:InVehicle() and not bot.lvsVehicle and not bot.lvsDriving)
assert(not M.Reservations[veh] and veh.stopped and veh.gear == 2)
assert(ply._lvsMouseAim == nil, "unset mouse preference was not restored")
assert(ply.keys.ATTACK == false and ply.keys.CAR_THROTTLE == false)
assert(bot.lvsNextAcquire == 120)

-- An interrupted approach preserves the newly acquired combat target.
bot.lvsVehicle, bot.target = veh, target
M.Reservations[veh] = bot
M:Release(bot, true)
assert(bot.target == target)

-- Never stop a human's engine or overwrite their gear after a seat takeover.
local human = player()
seat.driver, veh.stopped, veh.gear = human, nil, 4
bot.lvsVehicle, bot.lvsDriving, bot.lvsOldGear = veh, true, 2
M.Reservations[veh] = bot
M:Release(bot, true)
assert(not veh.stopped and veh.gear == 4)

-- Enabling native AI relinquishes control without shutting its engine down.
seat.driver, veh.ai, veh.stopped = nil, true, nil
bot.lvsVehicle, bot.lvsDriving = veh, true
M:Release(bot, true)
assert(not veh.stopped)

-- Hostility respects AI teams, target mode and the attack toggle.
veh.aiTeam, ply.aiTeam = 2, 1
assert(M:IsHostile(bot, veh))
veh.aiTeam = 1
assert(not M:IsHostile(bot, veh))
ply.aiTeam = 3
assert(M:IsHostile(bot, veh))
GeminiBots.Config.Targeting.Mode = "players"
assert(not M:IsHostile(bot, veh))
GeminiBots.Config.Targeting.Mode = "both"
GeminiBots.Config.LVS.AttackVehicles = false
assert(not M:IsHostile(bot, veh))
-- Autonomous acquisition must work in combat and with an old sound signal.
math.Rand = function(a, b) return (a + b) / 2 end
GeminiBots.Config.LVS.MaxDrivers = 3
GeminiBots.Config.LVS.SearchRadius = 1800
function ply:GetPos() return {DistToSqr = function() return 400 * 400 end} end
function ply:Alive() return true end
function ply:GetVehicle() return self.vehicle and self.vehicle:GetDriverSeat() end
function veh:GetPos() return {} end
veh.ai, veh.aiTeam, ply.aiTeam, seat.driver = false, 1, 1, nil
M.Reservations = {}
LVS.GetVehicles = function() return {veh} end
function GeminiBots.FSM:SetState(b, state)
    local old = self.States[b.state]
    if old then old:Exit(b) end
    b.state, b.stateData = state, {}
    local nextState = self.States[state]
    if nextState then nextState:Enter(b) end
end
bot.state, bot.target, bot.investigatePos = "combat", {valid = true}, {}
bot.lvsNextAcquire = nil
M:TryAcquire(bot)
assert(bot.state == "enter_vehicle" and bot.lvsVehicle == veh, "combat prevented vehicle acquisition")
assert(bot.target.valid and not bot.investigatePos, "acquisition lost target or kept old sound")
assert(M.Reservations[veh] == bot)
M:Release(bot, false)

-- A tool-seated driver must leave idle and initialize our driving lifecycle.
function veh:GetNWGear() return 1 end
function veh:DisableManualTransmission() self.automatic = true end
function veh:StartEngine() self.started = true end
ply.vehicle, seat.driver, bot.state = veh, ply, "idle"
local drive = GeminiBots.FSM.States.drive_vehicle
local update = drive.Update
local updated = false
drive.Update = function(_, b) updated = b.lvsDriving end
assert(M:HandleDriver(bot, 0.015))
assert(updated and bot.state == "drive_vehicle" and veh.started and veh.automatic)
assert(M.Reservations[veh] == bot and bot.lvsRestoreMouseAim)
drive.Update = update
M:Release(bot, true)

-- Sitting outside our FSM must still suppress stale walking/jump commands.
local controller
hook.Add = function(event, _, fn) if event == "StartCommand" then controller = fn end end
function FrameTime() return 0.015 end
function Angle(p, y, r) return {p = p, y = y, r = r} end
function ply:IsBot() return true end
function GeminiBots:GetBot() return bot end
function seat:LocalToWorldAngles(ang) return ang end
local localView = Angle(0, 90, 0)
function seat:WorldToLocalAngles() return localView end
function ply:SetEyeAngles(ang) self.eye = ang end
local cmd = {}
function cmd:SetViewAngles(ang) self.view = ang end
function cmd:ClearMovement() self.movementCleared = true end
function cmd:ClearButtons() self.buttonsCleared = true end
ply.vehicle, seat.driver, bot.state = veh, ply, "idle"
bot.forwardMove, bot.buttons = 400, 2
dofile("lua/geminibots/server/core/sv_cmd_controller.lua")
controller(ply, cmd)
assert(cmd.movementCleared and cmd.buttonsCleared, "seated idle bot retained pedestrian input")
assert(cmd.view == localView and ply.eye == localView, "vehicle view bypassed seat coordinates")
print("LVS lifecycle, acquisition and seated command checks OK")
