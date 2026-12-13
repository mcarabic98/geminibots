-- LVS teams, persistent driver personalities and tactical decisions.
local M = GeminiBots.LVS
local function Config() return GeminiBots.Config.LVS or {} end
local function Active()
    return LVS and GeminiBots.Config.Enabled and Config().Enabled
        and not (GeminiBots.MurderActive and GeminiBots.MurderActive())
end

M.Personalities = {balanced = true, aggressive = true, cautious = true,
    defender = true, kamikaze = true, juggernaut = true}

function M:RollPersonality()
    if math.Rand(0, 1) < (Config().RareChance or 0.04) then
        return math.random(2) == 1 and "kamikaze" or "juggernaut"
    end
    return ({"balanced", "aggressive", "cautious", "defender"})[math.random(4)]
end

function M:Personality(bot)
    if Config().Personalities == false then return "balanced" end
    return bot.lvsPersonality or "balanced"
end

function M:InitializeBot(bot)
    if not bot.lvsPersonality then bot.lvsPersonality = self:RollPersonality() end
    if not bot.lvsTeamInitialized and bot.ply.lvsGetAITeam then
        bot.lvsOriginalTeam = bot.ply:lvsGetAITeam()
        bot.lvsTeamInitialized = true
    end
    if not bot.ply.lvsSetAITeam or not bot.lvsTeamInitialized then return end
    local team = bot.lvsTeamOverride
    if team == nil then team = Config().Team or 1 end
    if self:Personality(bot) == "juggernaut" and bot.lvsTeamOverride == nil
        and not bot.lvsTeamExplicit then team = 3 end
    if not Active() then team = bot.lvsOriginalTeam end
    if bot.ply:lvsGetAITeam() ~= team then
        bot.ply:lvsSetAITeam(team)
        local vehicle = self:BaseOf(bot.ply)
        if IsValid(vehicle) then hook.Run("LVS.UpdateRelationship", vehicle) end
        bot.target, bot.lastKnownTargetPos = nil, nil
        bot.nextScanTime = 0
        if bot.lvsDriving then bot.stateData.nextTarget = 0 end
    end
    bot.ply:SetNWInt("GeminiBots_LVSTeamOverride", bot.lvsTeamOverride or -1)
    bot.ply:SetNWString("GeminiBots_LVSPersonality", self:Personality(bot))
end

function M:TeamsFriendly(mine, theirs)
    -- LVS team 0 is friendly to everyone; team 3 is hostile even to itself.
    return mine == 0 or theirs == 0 or (mine == theirs and mine ~= 3)
end

function M:AreAllies(bot, ply)
    if not Active() or Config().TeamAllies == false or not IsValid(ply)
        or not ply:IsPlayer() or not ply.lvsGetAITeam or not bot.ply.lvsGetAITeam then return false end
    return self:TeamsFriendly(bot.ply:lvsGetAITeam(), ply:lvsGetAITeam())
end

function M:CrewFriendly(bot, ply)
    if not IsValid(ply) then return true end
    if not ply.lvsGetAITeam or not bot.ply.lvsGetAITeam then return false end
    local duel = GeminiBots.Duels and GeminiBots.Duels[bot.ply]
    if duel and duel.enemy == ply then return false end
    return self:TeamsFriendly(bot.ply:lvsGetAITeam(), ply:lvsGetAITeam())
end

function M:SetAction(bot, action)
    if bot.lvsAction == action then return end
    bot.lvsAction = action
    if IsValid(bot.ply) then bot.ply:SetNWString("GeminiBots_LVSAction", action or "") end
end

function M:WeaponRole(weapon)
    if weapon.GeminiBotsRole then return weapon.GeminiBotsRole end
    local icon = weapon.Icon
    local iconName = ""
    local iconType = type(icon)
    if iconType == "string" then
        iconName = icon
    elseif (iconType == "IMaterial" or iconType == "table") and isfunction(icon.GetName) then
        iconName = tostring(icon:GetName() or "")
    end
    local name = string.lower(table.concat({tostring(weapon.Name or ""), tostring(weapon.PrintName or ""),
        tostring(weapon.Projectile or ""), iconName}, " "))
    if name:find("torpedo", 1, true) then return "torpedo" end
    if name:find("bomb", 1, true) then return "bomb" end
    if name:find("missile", 1, true) or name:find("antiair", 1, true)
        or name:find("anti_air", 1, true) then return "anti_air" end
    if name:find("rocket", 1, true) then return "rocket" end
    if name:find("cannon", 1, true) or name:find("shell", 1, true) then return "cannon" end
    if name:find("bullet", 1, true) or name:find("machine", 1, true)
        or name:find("laser", 1, true) or name:find("blaster", 1, true) then return "machinegun" end
    return "generic"
end

function M:ArmamentScore(bot, weapon, target)
    if not IsValid(target) then return 0 end
    local profile = self:Profile(target)
    local air = profile == "plane" or profile == "heli" or profile == "vtol"
    local role = self:WeaponRole(weapon)
    local distance = bot.lvsVehicle:GetPos():DistToSqr(target:GetPos())
    if weapon.GeminiBotsMinRange and distance < weapon.GeminiBotsMinRange ^ 2 then return nil end
    if weapon.GeminiBotsMaxRange and distance > weapon.GeminiBotsMaxRange ^ 2 then return nil end
    if role == "bomb" then
        local delta = bot.lvsVehicle:GetPos() - target:GetPos()
        if air or delta.z < 150 or delta:Length2D() > math.max(600, delta.z * 0.8) then return nil end
        return 14
    end
    if role == "torpedo" then return profile == "water" and 16 or nil end
    if air then
        return ({anti_air = 18, machinegun = 14, cannon = 5, rocket = 2, generic = 0})[role] or 0
    end
    if self:IsVehicle(target) then
        return ({cannon = 15, rocket = 13, anti_air = 6, machinegun = 4, generic = 0})[role] or 0
    end
    return ({machinegun = 14, cannon = 3, rocket = 1, anti_air = 0, generic = 0})[role] or 0
end

function M:WeaponSlots(bot, handler)
    if not IsValid(handler) then return nil end
    local weapons = bot.lvsGunner and bot.lvsVehicle.WEAPONS or handler.WEAPONS
    return weapons and weapons[bot.lvsGunner and handler:GetPodIndex() or 1]
end

function M:HasArmament(bot, handler, target)
    for _, weapon in pairs(self:WeaponSlots(bot, handler) or {}) do
        local ammo = weapon._CurAmmo
        if ammo == nil then ammo = weapon.Ammo or -1 end
        if weapon.UseableByAI ~= false and ammo ~= 0 and self:ArmamentScore(bot, weapon, target) ~= nil then
            return true
        end
    end
    return false
end

function M:Escort(bot)
    if CurTime() < (bot.lvsNextEscort or 0) then return IsValid(bot.lvsEscort) and bot.lvsEscort or nil end
    bot.lvsNextEscort = CurTime() + 0.75
    bot.lvsEscort = nil
    local distance = (Config().SearchRadius or 1800) ^ 2
    for _, ply in ipairs(GeminiBots:AllPlayersCached()) do
        if ply ~= bot.ply and self:AreAllies(bot, ply) and ply:Alive()
            and (not ply:IsBot() or self:BaseOf(ply)) and self:BaseOf(ply) ~= bot.lvsVehicle then
            local d = bot.ply:GetPos():DistToSqr(ply:GetPos())
            if d < distance then bot.lvsEscort, distance = ply, d end
        end
    end
    return bot.lvsEscort
end

function M:TargetPriority(bot, ent)
    local kind = self:Personality(bot)
    if kind == "defender" then
        local ally = self:Escort(bot)
        if IsValid(ally) and ent:GetPos():DistToSqr(ally:GetPos()) < 1200 ^ 2 then return 0.25 end
    end
    if (kind == "aggressive" or kind == "juggernaut") and self:IsVehicle(ent) then return 0.6 end
    return 1
end

function M:CanDismount(veh)
    local profile = self:Profile(veh)
    if profile == "plane" or profile == "heli" or profile == "vtol" then
        return veh:GetVelocity():Length() < 80 and math.abs(veh:GetVelocity().z) < 30
            and self:GroundClearance(veh) < math.max(30, -veh:OBBMins().z + 30)
    end
    return veh:GetVelocity():Length() < 150
end

function M:Abandon(bot, threat)
    local veh = bot.lvsVehicle
    self:Release(bot, true)
    bot.lvsEvadeFrom = IsValid(threat) and threat or veh
    bot.lvsNextAcquire = CurTime() + 30
    GeminiBots.FSM:SetState(bot, "evade_vehicle")
end

function M:UpdateTactics(bot, veh, target)
    bot.lvsMoveGoal, bot.lvsEmergencyStop = nil, nil
    local kind = self:Personality(bot)
    local health = veh.GetHP and veh:GetHP() / math.max(1, veh:GetMaxHP()) or 1
    local engine = veh.GetEngine and veh:GetEngine()
    local broken = IsValid(engine) and ((engine.GetDestroyed and engine:GetDestroyed())
        or (engine.GetHP and engine:GetHP() <= 0))
    if health <= 0.15 or broken then
        if self:CanDismount(veh) then self:Abandon(bot, target) return true end
        bot.lvsEmergencyStop = true
        if IsValid(target) then
            bot.lvsMoveGoal = veh:GetPos() + (veh:GetPos() - target:GetPos()):GetNormalized() * 2000
        end
        self:SetAction(bot, "evade_vehicle")
        return false
    end
    if bot.lvsPassenger then self:SetAction(bot, "passenger") return false end
    local goal, order
    if self.OrderGoal then goal, order = self:OrderGoal(bot) end
    if goal and order.kind ~= "attack" then
        bot.lvsMoveGoal = goal
        self:SetAction(bot, "order_" .. order.kind)
        return false
    end
    if IsValid(target) then
        if kind == "kamikaze" and self:IsVehicle(target) and not bot.lvsGunner then
            self:SetAction(bot, "ram_vehicle")
            return false
        end
        local handler = bot.lvsGunner and bot.ply:lvsGetWeaponHandler() or veh
        local threshold = kind == "cautious" and 0.6 or kind == "aggressive" and 0.2 or 0.35
        local retreat = kind ~= "juggernaut" and (health < threshold
            or (self:IsVehicle(target) and not self:HasArmament(bot, handler, target)))
        if retreat then
            bot.lvsMoveGoal = veh:GetPos() + (veh:GetPos() - target:GetPos()):GetNormalized() * 2000
            self:SetAction(bot, "evade_vehicle")
        else
            self:SetAction(bot, self:IsVehicle(target) and "attack_vehicle" or "attack")
        end
    else
        local ally = kind == "defender" and self:Escort(bot)
        if IsValid(ally) then
            bot.lvsMoveGoal = ally:GetPos()
            self:SetAction(bot, "escort_vehicle")
        else
            self:SetAction(bot, "patrol")
        end
    end
    return false
end

-- Pedestrians break contact with armor they cannot fight, and clear a broken hull.
function M:ShouldEvadeOnFoot(bot)
    local target = bot.target
    if not Active() or bot.ply:InVehicle() or not self:IsHostile(bot, target)
        or CurTime() < (bot.lvsEvadeCooldown or 0) then return false end
    if bot.ply:GetPos():DistToSqr(target:GetPos()) > 1400 ^ 2 then return false end
    local attack = GetConVar and GetConVar("geminibots_attack_vehicles_onfoot")
    if attack and attack:GetBool() and bot.ply:Health() > bot.ply:GetMaxHealth() * 0.25 then return false end
    local weapon = bot.ply:GetActiveWeapon()
    local class = IsValid(weapon) and string.lower(weapon:GetClass()) or ""
    if class:find("rpg", 1, true) or class:find("launcher", 1, true)
        or class:find("rocket", 1, true) then return false end
    local kind = self:Personality(bot)
    return kind ~= "juggernaut" and kind ~= "kamikaze"
end

local Evade = {}
function Evade:Enter(bot)
    bot.stateData.deadline, bot.stateData.nextPath = CurTime() + 6, 0
    bot.lvsEvadeFrom = bot.lvsEvadeFrom or bot.target
    M:SetAction(bot, "abandon_vehicle")
end
function Evade:Update(bot)
    local source = bot.lvsEvadeFrom
    if not IsValid(source) or CurTime() > bot.stateData.deadline
        or bot.ply:GetPos():DistToSqr(source:GetPos()) > 1800 ^ 2 then
        GeminiBots.FSM:SetState(bot, "idle") return
    end
    if CurTime() >= bot.stateData.nextPath then
        bot.stateData.nextPath = CurTime() + 1.5
        local away = bot.ply:GetPos() - source:GetPos()
        away.z = 0
        if away:Length() < 1 then away = Angle(0, math.random(0, 359), 0):Forward() end
        local destination = bot.ply:GetPos() + away:GetNormalized() * 1200
        local tr = util.TraceLine({start = bot.ply:EyePos(), endpos = destination + Vector(0, 0, 50),
            filter = bot.ply, mask = MASK_SOLID})
        if tr.Hit then destination = tr.HitPos + tr.HitNormal * 70 end
        GeminiBots.Navigator:MoveTo(bot, destination)
    end
    if bot.path and bot.path[bot.pathIndex or 1] then
        bot.desiredViewAngles = (bot.path[bot.pathIndex or 1] - bot.ply:GetPos()):Angle()
    end
end
function Evade:Exit(bot)
    bot.lvsEvadeFrom = nil
    bot.lvsEvadeCooldown = CurTime() + 8
    M:SetAction(bot, nil)
    GeminiBots.Navigator:Stop(bot)
end
GeminiBots.FSM:RegisterState("evade_vehicle", Evade)

util.AddNetworkString("GeminiBots_LVSBotPolicy")
net.Receive("GeminiBots_LVSBotPolicy", function(_, ply)
    if not IsValid(ply) or (not ply:IsAdmin() and not ply:IsSuperAdmin() and not game.SinglePlayer()) then return end
    local ent, team, personality = net.ReadEntity(), net.ReadInt(4), net.ReadString()
    local bot = GeminiBots:GetBot(ent)
    if not bot or not ent:IsBot() or team < -1 or team > 3
        or (personality ~= "keep" and personality ~= "auto" and not M.Personalities[personality]) then return end
    bot.lvsTeamOverride = team ~= -1 and team or nil
    bot.lvsTeamExplicit = true
    if GeminiBots.Duels then GeminiBots.Duels[bot.ply] = nil end
    if personality ~= "keep" then
        bot.lvsPersonality = personality == "auto" and M:RollPersonality() or personality
        bot.lvsTeamExplicit = false
    end
    M:InitializeBot(bot)
    bot.target, bot.lastKnownTargetPos, bot.lvsEscort = nil, nil, nil
    bot.nextScanTime, bot.lvsNextEscort = 0, 0
end)

util.AddNetworkString("GeminiBots_LVSGlobalTeam")
net.Receive("GeminiBots_LVSGlobalTeam", function(_, ply)
    if not IsValid(ply) or (not ply:IsAdmin() and not ply:IsSuperAdmin() and not game.SinglePlayer()) then return end
    local team = net.ReadUInt(2)
    RunConsoleCommand("geminibots_lvs_team", tostring(team))
    Config().Team = team
    for _, bot in pairs(GeminiBots:GetAllBots()) do
        bot.lvsTeamOverride, bot.lvsTeamExplicit = nil, true
        if GeminiBots.Duels then GeminiBots.Duels[bot.ply] = nil end
        M:InitializeBot(bot)
        bot.target, bot.lastKnownTargetPos = nil, nil
        bot.nextScanTime = 0
    end
end)

timer.Create("GeminiBots_LVSTeams", 0.5, 0, function()
    for _, bot in pairs(GeminiBots:GetAllBots()) do
        if IsValid(bot.ply) then M:InitializeBot(bot) end
    end
end)
