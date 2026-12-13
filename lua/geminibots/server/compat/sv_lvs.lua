-- GeminiBots - occupied LVS vehicles. Physics and weapons remain under LVS.
GeminiBots.LVS = GeminiBots.LVS or {}
local M = GeminiBots.LVS
M.Reservations = M.Reservations or {}

local INPUTS = {
    "CAR_THROTTLE", "CAR_BRAKE", "CAR_STEER_LEFT", "CAR_STEER_RIGHT",
    "CAR_THROTTLE_MOD", "CAR_HANDBRAKE", "FREELOOK", "ATTACK",
    "HELI_HOVER", "VSPEC",
}
for _, suffix in ipairs({"HELI", "SF"}) do
    for _, axis in ipairs({"THRUST", "PITCH", "YAW", "ROLL"}) do
        INPUTS[#INPUTS + 1] = "+" .. axis .. "_" .. suffix
        INPUTS[#INPUTS + 1] = "-" .. axis .. "_" .. suffix
    end
end
for _, axis in ipairs({"X", "Y", "Z"}) do
    INPUTS[#INPUTS + 1] = "+VTOL_" .. axis .. "_SF"
    INPUTS[#INPUTS + 1] = "-VTOL_" .. axis .. "_SF"
end
for _, axis in ipairs({"THROTTLE", "PITCH", "YAW", "ROLL"}) do
    INPUTS[#INPUTS + 1], INPUTS[#INPUTS + 2] = "+" .. axis, "-" .. axis
end

local PROFILES = {
    car = "ground", tank = "ground", bike = "ground", fakehover = "hover", walker = "hover",
    boat = "water", helicopter = "heli", plane = "plane",
    starfighter = "vtol", repulsorlift = "vtol", LBaseTrailer = "static",
}

function M:Profile(veh)
    return self:IsVehicle(veh) and PROFILES[veh:GetVehicleType()] or nil
end

local function Air(profile)
    return profile == "heli" or profile == "plane" or profile == "vtol"
end

local function Config()
    return GeminiBots.Config and GeminiBots.Config.LVS or {}
end

local function Enabled()
    local cfg = GeminiBots.Config
    return LVS and LVS.GetVehicles and cfg and cfg.Enabled and Config().Enabled
        and not (GeminiBots.MurderActive and GeminiBots.MurderActive())
end

function M:IsVehicle(ent)
    return IsValid(ent) and ent.LVS == true and isfunction(ent.GetDriverSeat)
        and isfunction(ent.IsDestroyed) and isfunction(ent.GetAITEAM)
        and isfunction(ent.GetVehicleType)
end

function M:IsAlive(ent)
    return self:IsVehicle(ent) and not ent:IsDestroyed()
end

function M:BaseOf(ply)
    if not IsValid(ply) or not ply:InVehicle() or not ply.lvsGetVehicle then return nil end
    local veh = ply:lvsGetVehicle()
    if self:IsVehicle(veh) then return veh end
end

function M:BelongsTo(ent, base)
    for _ = 1, 8 do
        if not IsValid(ent) then return false end
        if ent == base or (ent.GetBase and ent:GetBase() == base) then return true end
        ent = ent:GetParent()
    end
    return false
end

function M:CanEnter(bot, veh, requestedSeat, departingPlayer)
    if not self:IsAlive(veh) or not self:Profile(veh) then return false end
    if not veh:IsInitialized() or veh:GetAI() or veh:GetlvsLockedStatus() then return false end
    if veh:GetVelocity():Length() > 80 then return false end
    local seat = requestedSeat or (bot.lvsVehicle == veh and bot.lvsSeat) or veh:GetDriverSeat()
    local gunner = seat ~= veh:GetDriverSeat()
    if not IsValid(seat) or (IsValid(seat:GetDriver()) and seat:GetDriver() ~= departingPlayer) then return false end
    if gunner and seat.GetNWInt and seat:GetNWInt("pPodIndex", 0) == -1 then return false end
    local reserved = self.Reservations[gunner and seat or veh]
    if reserved and reserved ~= bot then return false end
    local myTeam = bot.ply:lvsGetAITeam()
    local hisTeam = veh:GetAITEAM()
    if myTeam ~= 3 and myTeam ~= 0 and hisTeam ~= 0 and myTeam ~= hisTeam then return false end
    if not veh:IsUseAllowed(bot.ply) then return false end
    if not gunner and hook.Run("LVS.CanPlayerDrive", bot.ply, veh) == false then return false end
    if gunner then
        local driver = veh:GetDriverSeat():GetDriver()
        if IsValid(driver) and (Config().JoinPlayers == false
            or (self.CrewFriendly and not self:CrewFriendly(bot, driver))
            or (not self.CrewFriendly and GeminiBots.Vision:IsValidTarget(bot, driver))) then return false end
    end
    -- Never displace a driver; free seats may join a friendly crew.
    for _, pod in pairs(veh:GetPassengerSeats()) do
        if IsValid(pod) and IsValid(pod:GetDriver()) then
            if Config().JoinPlayers == false
                or (self.CrewFriendly and not self:CrewFriendly(bot, pod:GetDriver()))
                or (not self.CrewFriendly and (not gunner or GeminiBots.Vision:IsValidTarget(bot, pod:GetDriver()))) then return false end
        end
    end
    return true
end

-- Explicit boarding uses the same permissions, locks and reservations as acquisition.
function M:OrderBoard(bot, veh)
    local disabled = GeminiBots.Config.DisabledStates or {}
    if not Enabled() or disabled.enter_vehicle or disabled.drive_vehicle
        or bot.ply:InVehicle() or not self:IsAlive(veh) then return false end
    local seats = {veh:GetDriverSeat()}
    for _, seat in pairs(veh:GetPassengerSeats()) do seats[#seats + 1] = seat end
    for _, seat in ipairs(seats) do
        if self:CanEnter(bot, veh, seat) then
            GeminiBots.FSM:SetState(bot, "idle") -- release an earlier approach first
            bot.lvsVehicle, bot.lvsSeat = veh, seat
            bot.lvsGunner = seat ~= veh:GetDriverSeat()
            bot.lvsPassenger = bot.lvsGunner and (not seat.lvsGetWeapon or not IsValid(seat:lvsGetWeapon()))
            self.Reservations[bot.lvsGunner and seat or veh] = bot
            GeminiBots.FSM:SetState(bot, "enter_vehicle")
            return true
        end
    end
    return false
end

function M:OrderSwap(bot, owner)
    local veh = self:BaseOf(owner)
    local disabled = GeminiBots.Config.DisabledStates or {}
    if not Enabled() or disabled.drive_vehicle or not self:IsAlive(veh)
        or self:BaseOf(bot.ply) ~= veh or not self:CanDismount(veh)
        or bot.lvsSwapPending or owner.GeminiSwapPending then return false end
    local botSeat, ownerSeat = bot.ply:GetVehicle(), owner:GetVehicle()
    if botSeat == ownerSeat or not self:CanEnter(bot, veh, ownerSeat, owner)
        or (botSeat == veh:GetDriverSeat() and hook.Run("LVS.CanPlayerDrive", owner, veh) == false)
        or hook.Run("LVS.OnPlayerRequestSeatSwitch", bot.ply, veh, botSeat, ownerSeat) == false
        or hook.Run("LVS.OnPlayerRequestSeatSwitch", owner, veh, ownerSeat, botSeat) == false then return false end
    bot.lvsSwapPending, owner.GeminiSwapPending = true, true
    GeminiBots.FSM:SetState(bot, "idle")
    self:Release(bot, true)
    if bot.ply:InVehicle() then bot.ply:ExitVehicle() end
    owner:ExitVehicle()
    local function enter(ply, seat, old)
        if not IsValid(ply) or ply:InVehicle() or not IsValid(seat) or IsValid(seat:GetDriver()) then return false end
        ply:EnterVehicle(seat)
        if ply:GetVehicle() ~= seat then return false end
        if veh.AlignView then veh:AlignView(ply, seat ~= veh:GetDriverSeat()) end
        if veh.OnSwitchSeat then veh:OnSwitchSeat(ply, old, seat) end
        return true
    end
    timer.Simple(0, function()
        bot.lvsSwapPending, owner.GeminiSwapPending = nil, nil
        local valid = self:IsAlive(veh) and IsValid(owner) and owner:Alive()
            and IsValid(bot.ply) and bot.ply:Alive() and GeminiBots:GetBot(bot.ply) == bot
            and self:AreOrderAllies(bot, owner) and self:CanEnter(bot, veh, ownerSeat)
            and IsValid(botSeat) and not IsValid(botSeat:GetDriver())
            and not owner:InVehicle() and not bot.ply:InVehicle()
            and (botSeat ~= veh:GetDriverSeat() or hook.Run("LVS.CanPlayerDrive", owner, veh) ~= false)
            and hook.Run("LVS.OnPlayerRequestSeatSwitch", bot.ply, veh, botSeat, ownerSeat) ~= false
            and hook.Run("LVS.OnPlayerRequestSeatSwitch", owner, veh, ownerSeat, botSeat) ~= false
        if valid and enter(owner, botSeat, ownerSeat) then
            if enter(bot.ply, ownerSeat, botSeat) then
                hook.Run("LVS.UpdateRelationship", veh)
                return
            end
            owner:ExitVehicle()
        end
        -- If an entry hook refuses the exchange, restore each free original seat.
        if self:IsAlive(veh) then
            enter(owner, ownerSeat, ownerSeat)
            enter(bot.ply, botSeat, botSeat)
        end
    end)
    return true
end

function M:IsHostile(bot, veh)
    if not Enabled() or not Config().AttackVehicles or not self:IsAlive(veh) then return false end
    local infantry = GetConVar and GetConVar("geminibots_attack_vehicles_onfoot")
    if infantry and not infantry:GetBool() and not bot.ply:InVehicle() then return false end
    if veh == bot.lvsVehicle or veh == self:BaseOf(bot.ply) then return false end
    local duel = GeminiBots.Duels and GeminiBots.Duels[bot.ply]
    if duel and veh ~= self:BaseOf(duel.enemy) then return false end
    local driver = veh:GetDriverSeat()
    driver = IsValid(driver) and driver:GetDriver() or nil
    local mode = GeminiBots.Config.Targeting.Mode
    if IsValid(driver) then
        if mode == "npcs" then return false end
        return GeminiBots.Vision:IsValidTarget(bot, driver)
    end
    local occupied, hostile = false, false
    for _, seat in pairs(veh:GetPassengerSeats()) do
        local crew = IsValid(seat) and seat:GetDriver()
        if IsValid(crew) then
            occupied = true
            if mode ~= "npcs" and GeminiBots.Vision:IsValidTarget(bot, crew) then hostile = true end
        end
    end
    if occupied then return hostile end
    if not veh:GetAI() or mode == "players" then return false end
    local mine, theirs = bot.ply:lvsGetAITeam(), veh:GetAITEAM()
    return mine ~= 0 and theirs ~= 0 and (mine ~= theirs or mine == 3 or theirs == 3)
end

function M:AllHostile(bot, pos, range, out)
    if not Enabled() then return end
    for _, veh in pairs(LVS:GetVehicles()) do
        if self:IsHostile(bot, veh) and pos:DistToSqr(veh:GetPos()) <= range * range then
            out[#out + 1] = veh
        end
    end
end

function M:ClearInputs(bot)
    if IsValid(bot.ply) and bot.ply.lvsSetInput then
        for _, key in ipairs(INPUTS) do bot.ply:lvsSetInput(key, false) end
    end
    bot.lvsInputs = nil
    bot.lvsButtons = nil
end

function M:Release(bot, exit)
    if not bot.lvsVehicle and not bot.lvsDriving then return end
    local wasDriving = bot.lvsDriving
    self:FinishRepair(bot)
    self:ClearInputs(bot)
    local veh = bot.lvsVehicle
    if IsValid(bot.ply) and exit and self:BaseOf(bot.ply) == veh then
        bot.ply:ExitVehicle()
    end
    local reservation = bot.lvsGunner and bot.lvsSeat or veh
    if self.Reservations[reservation] == bot then self.Reservations[reservation] = nil end
    -- Restore only our changes; leave a new human driver's settings alone.
    if self:IsVehicle(veh) and bot.lvsDriving and not bot.lvsGunner then
        local seat = veh:GetDriverSeat()
        if IsValid(seat) and not IsValid(seat:GetDriver()) and not veh:GetAI() then
            if bot.lvsOldGear then veh:SetNWGear(bot.lvsOldGear) end
            -- Do not turn off an aircraft's engine in flight during cleanup.
            if not Air(self:Profile(veh)) or self:GroundClearance(veh) < 100 then veh:StopEngine() end
        end
    end
    if bot.lvsRestoreMouseAim and IsValid(bot.ply) then
        bot.ply._lvsMouseAim = bot.lvsOldMouseAim
    end
    bot.lvsVehicle, bot.lvsDriving = nil, nil
    bot.lvsOldGear, bot.lvsOldMouseAim = nil, nil
    bot.lvsRestoreMouseAim = nil
    bot.lvsGunner, bot.lvsSeat = nil, nil
    bot.lvsPassenger, bot.lvsMoveGoal = nil, nil
    if self.SetAction then self:SetAction(bot, nil) end
    bot.lvsNextAcquire = CurTime() + 20
    if wasDriving then bot.target = nil end
    GeminiBots.Navigator:Stop(bot)
end

function M:TryAcquire(bot)
    if not Enabled() or bot.ply:InVehicle() then return end
    if bot.allyOrder then return end
    if self.InitializeBot then self:InitializeBot(bot) end
    if bot.state ~= "idle" and bot.state ~= "wander" and bot.state ~= "combat"
        and bot.state ~= "investigate" then return end
    if bot.GeminiDroneDeploy or bot.GeminiDroneSteal or IsValid(bot.GeminiDroneEnt) then return end
    local disabled = GeminiBots.Config.DisabledStates or {}
    if disabled.enter_vehicle or disabled.drive_vehicle then return end
    if CurTime() < (bot.lvsNextAcquire or 0) then return end
    bot.lvsNextAcquire = CurTime() + math.Rand(4, 7)
    local count = 0
    for _, b in pairs(self.Reservations) do
        if IsValid(b.ply) and b.ply:Alive() then count = count + 1 end
    end
    if count >= Config().MaxDrivers then return end
    local best, bestSeat, distance = nil, nil, Config().SearchRadius ^ 2
    for _, veh in pairs(LVS:GetVehicles()) do
        if self:CanEnter(bot, veh) then
            local d = bot.ply:GetPos():DistToSqr(veh:GetPos())
            if d < distance then best, bestSeat, distance = veh, nil, d end
        elseif self:IsAlive(veh) and self:Profile(veh) then
            for _, pod in pairs(veh:GetPassengerSeats()) do
                if self:CanEnter(bot, veh, pod) then
                    local d = bot.ply:GetPos():DistToSqr(veh:GetPos())
                    if d < distance then best, bestSeat, distance = veh, pod, d end
                end
            end
        end
    end
    if not best then return end
    bot.investigatePos = nil
    bot.investigateTime = 0
    bot.lvsVehicle = best
    bot.lvsSeat, bot.lvsGunner = bestSeat, IsValid(bestSeat)
    bot.lvsPassenger = IsValid(bestSeat) and (not bestSeat.lvsGetWeapon or not IsValid(bestSeat:lvsGetWeapon()))
    self.Reservations[bestSeat or best] = bot
    GeminiBots.FSM:SetState(bot, not bestSeat and not disabled.repair_vehicle and self:NeedsRepair(best)
        and not IsValid(bot.target) and "repair_vehicle" or "enter_vehicle")
end

local Enter = {}
function Enter:Enter(bot)
    bot.stateData.deadline = CurTime() + 25
    bot.stateData.nextPath = 0
    GeminiBots.Navigator:Stop(bot)
end

function Enter:Update(bot)
    local veh = bot.lvsVehicle
    if bot.allyOrder and bot.allyOrder.kind == "board" and M.ValidateOrder and not M:ValidateOrder(bot) then
        GeminiBots.FSM:SetState(bot, "idle")
        return
    end
    if not Enabled() or not M:CanEnter(bot, veh) or CurTime() > bot.stateData.deadline then
        GeminiBots.FSM:SetState(bot, "idle")
        return
    end
    local seat = bot.lvsSeat or veh:GetDriverSeat()
    -- Approach the closest point of the hull rather than the seat inside it.
    local pos = veh:NearestPoint(bot.ply:GetPos())
    if bot.ply:GetPos():DistToSqr(pos) < 150 * 150 then
        local tr = util.TraceLine({start = bot.ply:EyePos(), endpos = seat:GetPos(), filter = bot.ply})
        if not tr.Hit or tr.Entity == veh or tr.Entity == seat
            or (IsValid(tr.Entity) and tr.Entity:GetParent() == veh) then
            if bot.lvsGunner then
                bot.ply:EnterVehicle(seat)
                hook.Run("LVS.UpdateRelationship", veh)
            else
                veh:SetPassenger(bot.ply)
            end
            if bot.ply:GetVehicle() == seat then
                if bot.allyOrder and bot.allyOrder.kind == "board" then
                    bot.allyOrder.kind, bot.allyOrder.pos = "hold", veh:GetPos()
                end
                GeminiBots.FSM:SetState(bot, "drive_vehicle")
            else
                if bot.ply:InVehicle() then bot.ply:ExitVehicle() end
                GeminiBots.FSM:SetState(bot, "idle")
            end
            return
        end
    end
    if CurTime() >= bot.stateData.nextPath then
        bot.stateData.nextPath = CurTime() + 2
        -- Path to a point outside the hull, with normal pedestrian navigation.
        local away = bot.ply:GetPos() - veh:GetPos()
        away.z = 0
        pos = pos + away:GetNormalized() * 60
        if not GeminiBots.Navigator:MoveTo(bot, pos, false, {tolerance = 35}) then
            GeminiBots.FSM:SetState(bot, "idle")
        end
    end
end

function Enter:Exit(bot)
    GeminiBots.Navigator:Stop(bot)
    local veh = bot.lvsVehicle
    if not M:IsVehicle(veh) or bot.ply:GetVehicle() ~= (bot.lvsSeat or veh:GetDriverSeat()) then
        if bot.allyOrder and bot.allyOrder.kind == "board" then bot.allyOrder = nil end
        M:Release(bot, true)
    end
end

local Drive = {}
function Drive:Enter(bot)
    local veh = bot.lvsVehicle
    if not M:IsAlive(veh) then return end
    GeminiBots.Navigator:Stop(bot)
    bot.lvsDriving = true
    bot.lvsOldGear = veh.GetNWGear and veh:GetNWGear() or nil
    bot.lvsOldMouseAim = bot.ply._lvsMouseAim
    bot.lvsRestoreMouseAim = true
    bot.ply._lvsMouseAim = Air(M:Profile(veh)) or bot.lvsGunner == true
    if not bot.lvsGunner and M:Profile(veh) ~= "static" then
        if veh.DisableManualTransmission then veh:DisableManualTransmission() end
        veh:StartEngine()
    end
    local data = bot.stateData
    data.progressPos, data.progressAt = veh:GetPos(), CurTime()
    data.nextSense, data.nextTarget, data.nextEngine = 0, 0, 0
    data.recoveries = 0
    data.started = CurTime()
end

-- Hull-sized probes include clearance for the vehicle and check ground ahead.
function M:Sense(veh, direction, ramTarget)
    local mins, maxs = veh:OBBMins(), veh:OBBMaxs()
    local width = math.Clamp(math.min(maxs.x - mins.x, maxs.y - mins.y) * 0.45, 24, 180)
    local start = veh:WorldSpaceCenter()
    local distance = math.Clamp(veh:GetVelocity():Length() * 1.2 + veh:BoundingRadius(), 250, 1400)
    local filter = veh:GetCrosshairFilterEnts()
    local probes = {}
    for i, yaw in ipairs({0, 40, -40}) do
        local dir = Angle(0, direction:Angle().y + yaw, 0):Forward()
        local endpoint = start + dir * distance
        local tr = util.TraceHull({start = start, endpos = endpoint,
            mins = Vector(-width, -width, -12), maxs = Vector(width, width, 24),
            filter = filter, mask = MASK_SOLID})
        if IsValid(ramTarget) and self:BelongsTo(tr.Entity, ramTarget) then
            tr.Fraction, tr.HitPos = 1, endpoint
        end
        local ground = util.TraceLine({start = tr.HitPos + Vector(0, 0, 40),
            endpos = tr.HitPos - Vector(0, 0, veh:BoundingRadius() + 180),
            filter = filter, mask = MASK_SOLID})
        local water = util.TraceLine({start = start, endpos = tr.HitPos,
            filter = filter, mask = MASK_WATER})
        if self:Profile(veh) == "water" then
            local wet = util.TraceLine({start = tr.HitPos + Vector(0, 0, 80),
                endpos = tr.HitPos - Vector(0, 0, veh:BoundingRadius() + 250), filter = filter, mask = MASK_WATER})
            probes[i] = wet.Hit and tr.Fraction or 0
        elseif self:Profile(veh) == "hover" and veh.GroundTraceHitWater and water.Hit then
            probes[i] = tr.Fraction
        else
            probes[i] = (not ground.Hit or ground.HitNormal.z < 0.55 or water.Hit) and 0 or tr.Fraction
        end
    end
    return probes
end

function M:FindTarget(bot, veh)
    local order = self.ValidateOrder and self:ValidateOrder(bot)
    if order and order.kind == "attack" and IsValid(order.target)
        and GeminiBots.Vision:IsValidTarget(bot, order.target)
        and GeminiBots.Vision:CanTargetClass(bot, order.target) then return order.target end
    local candidates = {}
    local mode = GeminiBots.Config.Targeting.Mode
    if mode ~= "npcs" then
        for _, ply in ipairs(GeminiBots:AllPlayersCached()) do
            local base = self:BaseOf(ply)
            candidates[#candidates + 1] = base or ply
        end
    end
    if mode ~= "players" then
        local npcs = GeminiBots.NPCAdapters and GeminiBots.NPCAdapters:AllNPCs() or ents.FindByClass("npc_*")
        for _, npc in ipairs(npcs) do candidates[#candidates + 1] = npc end
    end
    self:AllHostile(bot, veh:GetPos(), GeminiBots.Config.VisionRange, candidates)
    local best, bestScore = nil, math.huge
    local duel = GeminiBots.Duels and GeminiBots.Duels[bot.ply]
    for _, ent in ipairs(candidates) do
        local allowed = self:IsVehicle(ent) and self:IsHostile(bot, ent)
            or (not self:IsVehicle(ent) and GeminiBots.Vision:IsValidTarget(bot, ent))
        if duel and ent ~= duel.enemy and ent ~= self:BaseOf(duel.enemy) then allowed = false end
        if allowed and GeminiBots.Vision:IsEntAlive(ent) then
            local d = veh:GetPos():DistToSqr(ent:GetPos())
            if d <= GeminiBots.Config.VisionRange ^ 2 then
                local score = d * (self.TargetPriority and self:TargetPriority(bot, ent) or 1)
                if mode == "pve" and not ent:IsPlayer() and not self:IsVehicle(ent) then score = score * 0.1 end
                if ent == bot.target then score = score * 0.75 end
                if score < bestScore then
                    local tr = util.TraceLine({start = veh:WorldSpaceCenter(), endpos = ent:WorldSpaceCenter(),
                        filter = veh:GetCrosshairFilterEnts(), mask = MASK_SHOT})
                    local smoke = swcs and swcs.IsLineBlockedBySmoke
                        and swcs.IsLineBlockedBySmoke(veh:WorldSpaceCenter(), ent:WorldSpaceCenter(), 1)
                    if (self:BelongsTo(tr.Entity, ent) or not tr.Hit) and not smoke then best, bestScore = ent, score end
                end
            end
        end
    end
    return best
end

function M:GroundClearance(veh)
    local tr = util.TraceLine({start = veh:GetPos(), endpos = veh:GetPos() - Vector(0, 0, 16000),
        filter = veh:GetCrosshairFilterEnts(), mask = MASK_SOLID})
    return tr.Hit and veh:GetPos().z - tr.HitPos.z or 16000, tr
end

-- Select through LVS so OnSelect/OnDeselect, ammunition and heat stay native.
function M:SelectArmament(bot, weaponEnt, target)
    if not weaponEnt.SelectWeapon then return end
    local base = bot.lvsVehicle
    local slots = bot.lvsGunner and base.WEAPONS and base.WEAPONS[weaponEnt:GetPodIndex()]
        or weaponEnt.WEAPONS and weaponEnt.WEAPONS[1]
    if not slots then return end
    local selected = weaponEnt:GetSelectedWeapon()
    local best, bestScore
    for id, weapon in pairs(slots) do
        local ammo = weapon._CurAmmo
        if ammo == nil then ammo = weapon.Ammo or -1 end
        local situation = 0
        if self.ArmamentScore then situation = self:ArmamentScore(bot, weapon, target) end
        if situation and weapon.UseableByAI ~= false and ammo ~= 0 and not weapon.Overheated
            and (weapon._CurHeat or 0) < 0.95 then
            local score = (id == selected and 2 or 1) + situation
            -- Match LVS' own AI convention: secondary armament against armor.
            if IsValid(target) and M:IsVehicle(target) and id == 2 then score = score + 2 end
            if not bestScore or score > bestScore or (score == bestScore and id < best) then
                best, bestScore = id, score
            end
        end
    end
    if best and best ~= selected and CurTime() >= (bot.lvsNextWeapon or 0) then
        weaponEnt:SelectWeapon(best)
        bot.lvsNextWeapon = CurTime() + 1
    end
end

function M:AttackInput(bot, weaponEnt, target)
    if not IsValid(target) or CurTime() < (bot.reactionTimer or 0) then return false end
    if bot.lvsPassenger then return false end
    self:SelectArmament(bot, weaponEnt, target)
    if self.WeaponSlots then
        local slots = self:WeaponSlots(bot, weaponEnt)
        local weapon = slots and slots[weaponEnt:GetSelectedWeapon()]
        if not weapon or self:ArmamentScore(bot, weapon, target) == nil then return false end
    end
    if not weaponEnt:AIHasWeapon(weaponEnt:GetSelectedWeapon()) or weaponEnt:GetNWHeat() >= 0.95
        or (weaponEnt.GetNWOverheated and weaponEnt:GetNWOverheated())
        or (weaponEnt.GetMaxAmmo and weaponEnt:GetMaxAmmo() > 0 and weaponEnt:GetAmmo() <= 0) then return false end
    local hit = weaponEnt:GetEyeTrace().Entity
    return self:BelongsTo(hit, target)
end

function M:ApplyInputs(bot, input)
    bot.lvsInputs = input
    for _, key in ipairs(INPUTS) do bot.ply:lvsSetInput(key, input[key] == true) end
end

function M:FlightInput(bot, veh, target)
    local data, profile = bot.stateData, self:Profile(veh)
    local pos, vel = veh:GetPos(), veh:GetVelocity()
    local clearance = self:GroundClearance(veh)
    local radius = math.Clamp(veh:BoundingRadius() * 0.4, 24, 150)
    local forward = veh:LocalToWorldAngles(veh.ForwardAngle or Angle(0, 0, 0)):Forward()
    local desired = bot.lvsMoveGoal and (bot.lvsMoveGoal - pos):GetNormalized()
        or IsValid(target) and (target:WorldSpaceCenter() - pos):GetNormalized() or forward
    local level = Vector(desired.x, desired.y, 0):GetNormalized()
    local distance = math.Clamp(vel:Length() * 2 + veh:BoundingRadius(), 600, 3000)
    if CurTime() >= (data.nextFlightSense or 0) then
        data.nextFlightSense = CurTime() + 0.15
        local best, score
        for _, yaw in ipairs({0, 45, -45, 90, -90}) do
            local dir = Angle(0, level:Angle().y + yaw, 0):Forward()
            local tr = util.TraceHull({start = veh:WorldSpaceCenter(), endpos = veh:WorldSpaceCenter() + dir * distance,
                mins = Vector(-radius, -radius, -radius), maxs = Vector(radius, radius, radius),
                filter = veh:GetCrosshairFilterEnts(), mask = MASK_SOLID})
            if bot.lvsAction == "ram_vehicle" and self:BelongsTo(tr.Entity, target) then tr.Fraction = 1 end
            local rank = tr.Fraction - math.abs(yaw) / 500
            if not score or rank > score then
                best, score = {dir = dir, fraction = tr.Fraction, diverted = yaw ~= 0}, rank
            end
        end
        data.airProbe = best
    end
    local probe = data.airProbe
    local avoidance = probe and (probe.diverted or probe.fraction < 0.8)
    if avoidance then level = probe.dir end
    local cruiseHeight = math.max(350, veh:BoundingRadius() * 2)
    local climb = math.Clamp((cruiseHeight - clearance) / 500 - vel.z / 800, -0.25, 0.65)
    if avoidance then climb = math.max(climb, 0.5) end
    local ceiling = util.TraceHull({start = veh:WorldSpaceCenter(),
        endpos = veh:WorldSpaceCenter() + Vector(0, 0, radius + 250),
        mins = Vector(-radius, -radius, -radius), maxs = Vector(radius, radius, radius),
        filter = veh:GetCrosshairFilterEnts(), mask = MASK_SOLID})
    if clearance > cruiseHeight and not avoidance and IsValid(target) and bot.lvsAction ~= "evade_vehicle" then
        climb = math.Clamp(desired.z, -0.35, 0.5)
    end
    if ceiling.Hit and not ceiling.HitSky then climb = math.min(climb, 0) end
    local heading = Vector(level.x, level.y, climb):Angle()
    if bot.lvsAction == "ram_vehicle" and IsValid(target) and self:Profile(target)
        and (Air(self:Profile(target)) or clearance < cruiseHeight) then
        heading = (target:WorldSpaceCenter() + target:GetVelocity() * 0.3 - pos):Angle()
    end
    -- Keep navigation in control of fixed weapons as well; never dive at a
    -- ground target without enough clearance to recover.
    bot.desiredViewAngles, bot.viewSrc = heading, "lvs_flight"
    local suffix = profile == "heli" and "_HELI" or profile == "plane" and "" or "_SF"
    local input = {FREELOOK = false}
    local throttle = veh.GetThrottle and veh:GetThrottle() or 0
    local speed = vel:Length()
    local wanted = profile == "plane" and math.max(Config().MaxSpeed, (veh.StallVelocity or 150) * 2.5) or Config().MaxSpeed
    if profile == "heli" then
        -- Rotor thrust is vertical: forward motion requires nose-down pitch.
        local cruise = IsValid(target) and bot.lvsAction ~= "evade_vehicle"
            and bot.lvsAction ~= "ram_vehicle" and target:GetPos():DistToSqr(pos) < 700 * 700 and 0 or wanted
        heading.p = math.Clamp((cruise - vel:Length2D()) / math.max(wanted, 1) * 18, -10, 18)
        if clearance < cruiseHeight * 0.6 then heading.p = 0 end
        if avoidance then heading.p = -8 end
        input["+THRUST_HELI"] = climb > 0.08
        input["-THRUST_HELI"] = climb < -0.1 and clearance > cruiseHeight
    else
        local thrust = profile == "plane" and "THROTTLE" or "THRUST_SF"
        input["+" .. thrust] = speed < wanted and throttle < 0.95
        input["-" .. thrust] = speed > wanted + 100 or (avoidance and profile ~= "plane")
    end
    if profile == "vtol" then
        input["+VTOL_Z_SF"] = climb > 0.08
        input["-VTOL_Z_SF"] = climb < -0.1 and clearance > cruiseHeight
    end
    if profile == "plane" and clearance > veh:BoundingRadius() + 120
        and not data.gearRaised and veh.RaiseLandingGear then
        veh:RaiseLandingGear()
        data.gearRaised = true
    end
    -- These keys also steer when the server forces direct-input mode.
    if not bot.ply:lvsMouseAim() then
        local angles = veh:LocalToWorldAngles(veh.ForwardAngle or Angle(0, 0, 0))
        local yaw = math.AngleDifference(heading.y, angles.y)
        local pitch = math.AngleDifference(heading.p, angles.p)
        input["+YAW" .. suffix], input["-YAW" .. suffix] = yaw < -5, yaw > 5
        input["+PITCH" .. suffix], input["-PITCH" .. suffix] = pitch < -4, pitch > 4
        local roll = math.NormalizeAngle(veh:GetAngles().r)
        input["+ROLL" .. suffix], input["-ROLL" .. suffix] = roll < -8, roll > 8
    end
    input.ATTACK = not avoidance and self:AttackInput(bot, veh, target)
    return input
end

function Drive:Update(bot)
    local veh, ply, data = bot.lvsVehicle, bot.ply, bot.stateData
    local now = CurTime()
    if not M:IsAlive(veh) then GeminiBots.FSM:SetState(bot, "idle") return end
    local profile = M:Profile(veh)
    if not bot.lvsGunner and not Air(profile) and (veh:GetUp().z < 0.25
        or (profile ~= "water" and veh:WaterLevel() >
            (profile == "hover" and veh.GroundTraceHitWater and 2 or 1))) then
        GeminiBots.FSM:SetState(bot, "idle") return
    end
    if not bot.lvsGunner and profile ~= "static" and now >= data.nextEngine then
        data.nextEngine = now + 2
        if not veh:GetEngineActive() then veh:StartEngine() end
    end
    if now >= (data.nextRepairCheck or 0) then
        data.nextRepairCheck, data.needsRepair = now + 1, not bot.lvsGunner and M:NeedsRepair(veh)
    end
    if not bot.lvsGunner and profile ~= "static" and not veh:GetEngineActive() and now - data.started > 8
        and not data.needsRepair then
        GeminiBots.FSM:SetState(bot, "idle") return
    end
    local blind = GeminiBots.SWCS_IsBlind and GeminiBots.SWCS_IsBlind(ply)
    if blind then
        M:ClearInputs(bot)
        M:ApplyInputs(bot, {CAR_HANDBRAKE = true, HELI_HOVER = profile == "heli"})
        data.progressAt = now
        return
    end
    if now >= data.nextTarget then
        data.nextTarget = now + math.Rand(0.4, 0.65)
        local target = M:FindTarget(bot, veh)
        if target ~= bot.target then
            bot.reactionTimer = now + math.Rand(GeminiBots.Config.ReactionTimeMin, GeminiBots.Config.ReactionTimeMax)
        end
        bot.target = target
    end
    local target = bot.target
    if not GeminiBots.Vision:IsEntAlive(target) or not GeminiBots.Vision:IsValidTarget(bot, target)
        or not GeminiBots.Vision:CanTargetClass(bot, target) then
        target = nil
        bot.target = nil
    end
    if M.UpdateTactics and M:UpdateTactics(bot, veh, target) then return end
    if bot.lvsPassenger then M:ApplyInputs(bot, {}) return end
    if bot.lvsEmergencyStop and not Air(profile) and not bot.lvsGunner then
        M:ApplyInputs(bot, {CAR_HANDBRAKE = true})
        bot.lvsButtons = 0
        return
    end
    local disabled = GeminiBots.Config.DisabledStates or {}
    if not disabled.repair_vehicle and not IsValid(target) and not bot.lvsGunner and data.needsRepair
        and veh:GetVelocity():Length() < 60
        and (not Air(profile) or (M:GroundClearance(veh) < math.max(20, -veh:OBBMins().z + 20)
            and math.abs(veh:GetVelocity().z) < 30)) then
        M:Release(bot, true)
        bot.lvsVehicle = veh
        M.Reservations[veh] = bot
        bot.lvsRepairTransfer = true
        GeminiBots.FSM:SetState(bot, "repair_vehicle")
        bot.lvsRepairTransfer = nil
        return
    end
    if bot.lvsGunner or profile == "static" then
        local weapon = bot.lvsGunner and ply:lvsGetWeaponHandler() or veh
        if not IsValid(weapon) then GeminiBots.FSM:SetState(bot, "idle") return end
        if IsValid(target) then bot.desiredViewAngles = (target:WorldSpaceCenter() - ply:EyePos()):Angle() end
        M:ApplyInputs(bot, {FREELOOK = true, ATTACK = M:AttackInput(bot, weapon, target)})
        return
    end
    if Air(profile) then
        M:ApplyInputs(bot, M:FlightInput(bot, veh, target))
        return
    end
    local forward = veh:LocalToWorldAngles(veh.ForwardAngle or Angle(0, 0, 0)):Forward()
    forward.z = 0
    forward:Normalize()
    local reverse = now < (data.reverseUntil or 0)
    if reverse ~= data.wasReversing then
        data.wasReversing = reverse
        data.nextSense = 0
    end
    if now >= data.nextSense then
        data.nextSense = now + math.Rand(0.15, 0.23)
        data.probes = M:Sense(veh, reverse and -forward or forward,
            bot.lvsAction == "ram_vehicle" and target or nil)
    end
    local probes = data.probes or {0, 0, 0}
    local direction = forward
    local hold = not IsValid(target) and data.needsRepair and not disabled.repair_vehicle
    if IsValid(target) then
        local delta = target:GetPos() - veh:GetPos()
        delta.z = 0
        -- Only chase a target if the desired heading is locally clear.
        direction = delta:GetNormalized()
        hold = delta:Length() < 900 and veh:AIHasWeapon(veh:GetSelectedWeapon())
        if bot.lvsAction == "ram_vehicle" then hold = false end
        bot.desiredViewAngles = (target:WorldSpaceCenter() - ply:EyePos()):Angle()
        bot.viewSrc = "lvs_combat"
    else
        bot.desiredViewAngles = forward:Angle()
        bot.viewSrc = "lvs_drive"
    end
    if bot.lvsMoveGoal then
        local delta = bot.lvsMoveGoal - veh:GetPos()
        delta.z = 0
        direction = delta:GetNormalized()
        hold = (bot.lvsAction == "escort_vehicle" and delta:Length() < 450)
            or (bot.allyOrder and bot.allyOrder.kind ~= "attack" and delta:Length() < 220)
    end
    -- LVS positive steering turns right; positive world yaw turns left.
    local yaw = -math.AngleDifference(direction:Angle().y, forward:Angle().y)
    if probes[1] < 0.65 then yaw = probes[2] > probes[3] and -55 or 55 end
    if reverse then yaw = probes[2] > probes[3] and 35 or -35 end
    local speed = veh:GetVelocity():Length2D()
    local limit = Config().MaxSpeed * math.Clamp(1 - math.abs(yaw) / 120, 0.25, 1)
    limit = limit * math.Clamp(probes[1], 0.2, 1)
    local blocked = probes[1] < 0.12
    local moving = not hold and not blocked
    if veh:GetPos():DistToSqr(data.progressPos) > 100 * 100 or hold then
        data.progressPos, data.progressAt, data.recoveries = veh:GetPos(), now, 0
    elseif now - data.progressAt > 4 then
        data.recoveries = data.recoveries + 1
        if data.recoveries > 3 then GeminiBots.FSM:SetState(bot, "idle") return end
        data.reverseUntil = now + 1.8
        data.progressAt = now
        data.nextSense = 0
    end
    local input = {
        FREELOOK = true,
        CAR_THROTTLE = moving and not reverse and speed < limit,
        CAR_BRAKE = reverse and not blocked and speed < 180,
        CAR_STEER_LEFT = yaw < -8,
        CAR_STEER_RIGHT = yaw > 8,
        CAR_HANDBRAKE = hold or blocked or (not reverse and speed > limit + 80),
    }
    if profile == "hover" then
        input.FREELOOK = false
        bot.desiredViewAngles = Angle(0, forward:Angle().y - yaw, 0)
        -- Fakehover reads CUserCmd rather than lvsKeyDown for translation.
        bot.lvsButtons = reverse and IN_BACK or (moving and speed < limit and IN_FORWARD or 0)
    end
    input.ATTACK = M:AttackInput(bot, veh, target)
    M:ApplyInputs(bot, input)
end

function Drive:Exit(bot)
    if not bot.lvsRepairTransfer then M:Release(bot, true) end
end

-- Repair only through the actual SWEP; no direct HP/ammunition writes.
function M:RepairParts(veh)
    local parts = {{ent = veh, armor = false}}
    if veh.GetEngine then
        local engine = veh:GetEngine()
        if IsValid(engine) and engine.GetHP then parts[#parts + 1] = {ent = engine, armor = false} end
    end
    for _, parent in pairs(veh:GetCrosshairFilterEnts()) do
        if IsValid(parent) then
            for _, child in pairs(parent:GetChildren()) do
                if child:GetClass() == "lvs_armor" then parts[#parts + 1] = {ent = child, armor = true} end
            end
        end
    end
    return parts
end

function M:NeedsRepair(veh)
    if Config().Repair == false or not self:IsAlive(veh) or not veh.GetHP then return false end
    for _, part in ipairs(self:RepairParts(veh)) do
        local ent = part.ent
        if ent:GetHP() < ent:GetMaxHP() * 0.7 or (ent.GetDestroyed and ent:GetDestroyed()) then return true end
    end
    return false
end

function M:FinishRepair(bot)
    local repair = bot.lvsRepair
    if not repair then return end
    bot.lvsRepair = nil
    bot.buttons = 0
    if IsValid(bot.ply) then
        if repair.given then bot.ply:StripWeapon("weapon_lvsrepair") end
        if IsValid(repair.previous) then bot.ply:SelectWeapon(repair.previous:GetClass()) end
    end
end

local Repair = {}
function Repair:Enter(bot)
    GeminiBots.Navigator:Stop(bot)
    local ply = bot.ply
    bot.lvsRepair = {deadline = CurTime() + 45, nextPath = 0, nextParts = 0,
        previous = ply:GetActiveWeapon(), given = not ply:HasWeapon("weapon_lvsrepair")}
    if bot.lvsRepair.given then ply:Give("weapon_lvsrepair") end
    ply:SelectWeapon("weapon_lvsrepair")
end

function Repair:Update(bot)
    local veh, ply, repair = bot.lvsVehicle, bot.ply, bot.lvsRepair
    if not repair or not Enabled() or Config().Repair == false
        or (GeminiBots.Config.DisabledStates or {}).repair_vehicle or not M:CanEnter(bot, veh)
        or IsValid(bot.target) or CurTime() > repair.deadline then
        GeminiBots.FSM:SetState(bot, IsValid(bot.target) and "combat" or "idle")
        return
    end
    local tool = ply:GetWeapon("weapon_lvsrepair")
    if not IsValid(tool) then GeminiBots.FSM:SetState(bot, "idle") return end
    if CurTime() >= repair.nextParts then
        repair.nextParts = CurTime() + 1
        repair.part = nil
        for _, part in ipairs(M:RepairParts(veh)) do
            local ent = part.ent
            if ent:GetHP() < ent:GetMaxHP() or (ent.GetDestroyed and ent:GetDestroyed()) then
                repair.part = part
                break
            end
        end
    end
    local part = repair.part
    if not part then
        bot.lvsRepairContinue = true
        GeminiBots.FSM:SetState(bot, "enter_vehicle")
        bot.lvsRepairContinue = nil
        return
    end
    local ent = part.ent
    if not IsValid(ent) then repair.nextParts = 0 return end
    local aim = ent == veh and veh:NearestPoint(ply:EyePos())
        or (part.armor and ent:WorldSpaceCenter() or ent:GetPos())
    bot.desiredViewAngles, bot.viewSrc = (aim - ply:EyePos()):Angle(), "lvs_repair"
    local range = math.min(tool.MaxRange or 250, 240)
    if ply:EyePos():DistToSqr(aim) > range * range then
        if CurTime() >= repair.nextPath then
            repair.nextPath = CurTime() + 2
            local away = (ply:GetPos() - veh:GetPos()):GetNormalized()
            if not GeminiBots.Navigator:MoveTo(bot, veh:NearestPoint(ply:GetPos()) + away * 65, false, {tolerance = 35}) then
                GeminiBots.FSM:SetState(bot, "idle")
            end
        end
        return
    end
    GeminiBots.Navigator:Stop(bot)
    ply:SelectWeapon("weapon_lvsrepair")
    local trace = ply:GetEyeTrace()
    if trace.HitPos:DistToSqr(ply:GetShootPos()) > range * range then return end
    local actual = part.armor and tool:FindClosest() or tool:GetLVS()
    if actual ~= ent and not (not part.armor and ent ~= veh and actual == veh) then return end
    if ent ~= veh and not part.armor and ent.GetDoorHandler then
        local door = ent:GetDoorHandler()
        if IsValid(door) and not door:IsOpen() then door:Open(ply) end
    end
    bot.buttons = part.armor and bit.bor(IN_ATTACK, IN_ATTACK2) or IN_ATTACK
end

function Repair:Exit(bot)
    M:FinishRepair(bot)
    GeminiBots.Navigator:Stop(bot)
    if not bot.lvsRepairContinue then M:Release(bot, false) end
end

-- Called before the pedestrian FSM. State changes still use normal Exit cleanup.
function M:HandleDriver(bot, dt)
    if bot.lvsSwapPending then return true end
    -- A bot may be seated by a tool or another addon, without our entry state.
    if bot.state ~= "drive_vehicle" then
        local seated = self:BaseOf(bot.ply)
        local disabled = GeminiBots.Config.DisabledStates or {}
        if Enabled() and not disabled.drive_vehicle and self:IsAlive(seated)
            and M:Profile(seated) and not seated:GetAI() then
            local seat = bot.ply:GetVehicle()
            local gunner = seat ~= seated:GetDriverSeat()
            if bot.lvsVehicle and bot.lvsVehicle ~= seated then self:Release(bot, false) end
            bot.lvsVehicle = seated
            bot.lvsGunner, bot.lvsSeat = gunner, seat
            bot.lvsPassenger = gunner and (not bot.ply.lvsGetWeaponHandler or not IsValid(bot.ply:lvsGetWeaponHandler()))
            self.Reservations[gunner and seat or seated] = bot
            bot.lvsRepairContinue = bot.state == "repair_vehicle"
            GeminiBots.FSM:SetState(bot, "drive_vehicle")
            bot.lvsRepairContinue = nil
        end
    end
    if bot.state ~= "drive_vehicle" then return false end
    local veh = bot.lvsVehicle
    local disabled = GeminiBots.Config.DisabledStates or {}
    if not Enabled() or disabled.drive_vehicle or not self:IsAlive(veh)
        or bot.ply:GetVehicle() ~= (bot.lvsSeat or veh:GetDriverSeat()) or veh:GetAI() then
        GeminiBots.FSM:SetState(bot, "idle")
        return true
    end
    Drive:Update(bot, dt)
    return true
end

GeminiBots.FSM:RegisterState("enter_vehicle", Enter)
GeminiBots.FSM:RegisterState("drive_vehicle", Drive)
GeminiBots.FSM:RegisterState("repair_vehicle", Repair)

-- This also prevents a later LVS key hook from reviving stale input.
hook.Add("LVS.PlayerKeyDown", "GeminiBots_LVS_Input", function(ply, name)
    local bot = GeminiBots:GetBot(ply)
    if not bot or not bot.lvsDriving then return end
    if not Enabled() then return false end
    return bot.lvsInputs and bot.lvsInputs[name] == true or false
end)

-- Cleanup must run even when the main brain is disabled or the bot is dead.
timer.Create("GeminiBots_LVS_Cleanup", 0.5, 0, function()
    for _, bot in pairs(M.Reservations) do
        local veh = bot.lvsVehicle
        if not Enabled() or not IsValid(bot.ply) or not bot.ply:Alive()
            or not M:IsAlive(veh) or (bot.state ~= "enter_vehicle" and bot.state ~= "drive_vehicle" and bot.state ~= "repair_vehicle") then
            M:Release(bot, true)
            if IsValid(bot.ply) and (bot.state == "enter_vehicle" or bot.state == "drive_vehicle" or bot.state == "repair_vehicle") then
                GeminiBots.FSM:SetState(bot, "idle")
            end
        end
    end
end)

hook.Add("PlayerDeath", "GeminiBots_LVS_Death", function(ply)
    local bot = GeminiBots:GetBot(ply)
    if bot and bot.lvsVehicle then M:Release(bot, true) end
end)
