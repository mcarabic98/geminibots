-- Sandbox spawning uses the same factories, permissions and addon SpawnFunctions as Q-menu.
GeminiBots.Spawner = GeminiBots.Spawner or {}
local S = GeminiBots.Spawner
local managed = {}

local ammoItems = {
    Pistol = "item_ammo_pistol", SMG1 = "item_ammo_smg1", AR2 = "item_ammo_ar2",
    Buckshot = "item_box_buckshot", ["357"] = "item_ammo_357", XBowBolt = "item_ammo_crossbow",
    RPG_Round = "item_rpg_round", SMG1_Grenade = "item_ammo_smg1_grenade", AR2AltFire = "item_ammo_ar2_altfire",
    ["9mmRound"] = "ammo_9mmbox", MP5_Grenade = "ammo_mp5grenades", RPG_Rocket = "ammo_rpgclip",
    BuckshotHL1 = "ammo_buckshot", ["357Round"] = "ammo_357", Uranium = "ammo_gaussclip", XBoxBoltHL1 = "ammo_crossbow",
}

local function CV(key) return GetConVar("geminibots_spawn_" .. key) end
local function Number(key, low, high) return math.Clamp(CV(key):GetFloat(), low, high) end
local function Pool(key)
    local out = {}
    for id in string.gmatch(string.lower(CV(key):GetString()), "[%w_%-]+") do out[#out + 1] = id end
    return out
end

function S:Enabled()
    return GeminiBots.Config and GeminiBots.Config.Enabled and GAMEMODE and GAMEMODE.IsSandboxDerived
        and isfunction(Spawn_SENT) and isfunction(Spawn_Vehicle)
end

function S:Count(kind, owner)
    local count = 0
    for ent, info in pairs(managed) do
        if not IsValid(ent) then managed[ent] = nil
        elseif info.kind == kind and (not owner or info.owner == owner) then count = count + 1 end
    end
    return count
end

local function AllowedSENT(id)
    if scripted_ents.GetStored(id) then
        return scripted_ents.GetMember(id, "Spawnable") == true
            and not scripted_ents.GetMember(id, "AdminOnly")
            and isfunction(scripted_ents.GetMember(id, "SpawnFunction"))
    end
    local entry = list.GetEntry("SpawnableEntities", id)
    return entry ~= nil and not entry.AdminOnly
end

local function IsTransport(id)
    local category = string.lower(tostring(scripted_ents.GetMember(id, "Category") or ""))
    return scripted_ents.GetMember(id, "LVS") == true
        or scripted_ents.GetMember(id, "IsSimfphyscar") == true
        or string.find(id, "lvs_", 1, true) == 1
        or string.find(id, "sim_fphys_", 1, true) == 1
        or string.find(category, "vehicle", 1, true) ~= nil
        or string.find(category, "transport", 1, true) ~= nil
end

function S:Vehicles()
    local out, selected = {}, Pool("vehicle_pool")
    local function add(id)
        -- Vehicle menu IDs such as Jeep are case-sensitive, unlike entity classes.
        for key in pairs(list.Get("Vehicles") or {}) do
            if string.lower(key) == string.lower(id) then id = key break end
        end
        local entry = list.GetEntry("Vehicles", id)
        if entry and not entry.AdminOnly then
            out[#out + 1] = {id = id, native = true}
        elseif AllowedSENT(id) then
            out[#out + 1] = {id = id}
        end
    end
    if #selected > 0 then
        for _, id in ipairs(selected) do add(id) end
    else
        for id, entry in pairs(list.Get("Vehicles") or {}) do
            -- Seats are not independent vehicles.
            if entry.Class ~= "prop_vehicle_prisoner_pod" then add(id) end
        end
        for id in pairs(scripted_ents.GetList()) do
            if IsTransport(id) then add(id) end
        end
    end
    return out
end

-- Ground, line of sight and volume checks keep spawns out of walls and other players.
function S:SpawnTrace(bot, vehicle)
    local ply, origin = bot.ply, bot.ply:GetPos()
    for attempt = 1, 8 do
        local yaw = ply:EyeAngles().y + (attempt - 1) * 45
        local direction = Angle(0, yaw, 0):Forward()
        local point = origin + direction * (vehicle and 400 or 80)
        local tr = util.TraceLine({start = point + Vector(0, 0, 160),
            endpos = point - Vector(0, 0, 160), filter = ply, mask = MASK_SOLID})
        if tr.HitWorld and not tr.HitSky and not tr.StartSolid and tr.HitNormal.z > 0.85 then
            local clear = self:ClearTrace(ply, tr, vehicle)
            if clear then return clear end
        end
    end
end

function S:ClearTrace(ply, tr, vehicle)
    local base = tr.HitPos + Vector(0, 0, 4)
    local sight = util.TraceLine({start = ply:EyePos(), endpos = base + Vector(0, 0, 24), filter = ply, mask = MASK_SOLID})
    if sight.Hit then return nil end
    local radius = vehicle and 110 or 18
    local hull = util.TraceHull({start = base, endpos = base, mins = Vector(-radius, -radius, 0),
        maxs = Vector(radius, radius, vehicle and 160 or 40), filter = ply, mask = MASK_SOLID})
    if not hull.Hit and not hull.StartSolid then return tr end
end

function S:Spawn(bot, id, kind, native)
    if not self:Enabled() or not bot or not IsValid(bot.ply) or not bot.ply:Alive() then return nil end
    local vehicle = kind == "vehicle"
    if not CV(vehicle and "vehicles" or "entities"):GetBool() then return nil end
    local max = Number(vehicle and "vehicle_max" or "entity_max", 0, 100)
    if self:Count(kind) >= max or self:Count(kind, bot.ply) >= (vehicle and 1 or 2) then
        if GeminiBots.TraceBot then GeminiBots.TraceBot("spawning", bot, "%s: limit reached", id) end
        return nil
    end
    if native then
        local entry = list.GetEntry("Vehicles", id)
        if not entry or entry.AdminOnly then return nil end
    elseif not AllowedSENT(id) then return nil end
    local tr = self:SpawnTrace(bot, vehicle)
    if not tr then
        if GeminiBots.TraceBot then GeminiBots.TraceBot("spawning", bot, "%s: no clear ground", id) end
        return nil
    end
    local ok, ent = pcall(native and Spawn_Vehicle or Spawn_SENT, bot.ply, id, tr)
    if not ok then
        GeminiBots:Warn("Spawn failed (%s): %s", id, tostring(ent))
        return nil
    end
    if not IsValid(ent) then
        if GeminiBots.TraceBot then GeminiBots.TraceBot("spawning", bot, "%s: factory rejected spawn", id) end
        return nil
    end
    local filter = {ent}
    for _, child in ipairs(ent:GetChildren()) do filter[#filter + 1] = child end
    local mins, maxs = ent:WorldSpaceAABB()
    local test = util.TraceHull({start = (mins + maxs) * 0.5, endpos = (mins + maxs) * 0.5,
        mins = (mins - maxs) * 0.5 + Vector(2, 2, 2), maxs = (maxs - mins) * 0.5 - Vector(2, 2, 2),
        filter = filter, mask = MASK_SOLID})
    if test.StartSolid or test.Hit or not util.IsInWorld(ent:GetPos()) then
        SafeRemoveEntity(ent)
        return nil
    end
    ent:SetCreator(bot.ply)
    if ent.CPPISetOwner then ent:CPPISetOwner(bot.ply) end
    managed[ent] = {owner = bot.ply, kind = kind, expires = CurTime() + (vehicle and 600 or 90)}
    if GeminiBots.TraceBot then GeminiBots.TraceBot("spawning", bot, "%s: created %s", kind, id) end
    if GeminiBots.Scavenger then GeminiBots.Scavenger.ItemCacheAt = -99 end
    return ent
end

function S:Supply(bot)
    local ply = bot.ply
    if ply:Health() < ply:GetMaxHealth() * 0.85 then return "item_healthkit" end
    if ply:Armor() < ply:GetMaxArmor() * 0.5 then return "item_battery" end
    for name in pairs(GeminiBots.Scavenger:MissingAmmo(bot)) do
        if ammoItems[name] then return ammoItems[name] end
    end
end

function S:UpdateBot(bot)
    if not self:Enabled() or bot.allyOrder or IsValid(bot.target) or bot.ply:InVehicle()
        or (bot.state ~= "idle" and bot.state ~= "wander") or bot.investigatePos
        or (GeminiBots.Duels and GeminiBots.Duels[bot.ply]) or bot.ply.ZPH_Duel then return end
    local now = CurTime()
    if now < (bot.nextSpawnCheck or 0) then return end
    bot.nextSpawnCheck = now + math.Rand(3, 6)
    if CV("entities"):GetBool() and now >= (bot.nextEntitySpawn or 0) then
        bot.nextEntitySpawn = now + Number("entity_interval", 5, 600)
        local id = self:Supply(bot)
        local existing = GeminiBots.Scavenger:FindSupply(bot, false)
        if id and not existing then
            local ent = self:Spawn(bot, id, "entity")
            if IsValid(ent) and bot.state == "wander" then
                if GeminiBots.Navigator:MoveTo(bot, ent:GetPos()) then
                    bot.stateData.pickupEnt, bot.stateData.pickupClass = ent, nil
                    bot.stateData.timeout = now + 15
                end
            end
        elseif not id then
            local pool = Pool("entity_pool")
            if #pool > 0 then self:Spawn(bot, pool[math.random(#pool)], "entity") end
        end
    end
    if not bot.nextVehicleSpawn then
        bot.nextVehicleSpawn = now + math.Rand(20, Number("vehicle_interval", 20, 1800))
    elseif CV("vehicles"):GetBool() and now >= bot.nextVehicleSpawn then
        bot.nextVehicleSpawn = now + Number("vehicle_interval", 20, 1800)
        if math.Rand(0, 1) < Number("vehicle_chance", 0, 1) then
            local pool = self:Vehicles()
            if #pool > 0 then
                local entry = pool[math.random(#pool)]
                self:Spawn(bot, entry.id, "vehicle", entry.native)
            end
        end
    end
end

timer.Create("GeminiBots_SpawnCleanup", 10, 0, function()
    for ent, info in pairs(managed) do
        if not IsValid(ent) then managed[ent] = nil
        elseif not IsValid(info.owner) or CurTime() >= info.expires then
            -- Keep occupied vehicles until their users leave.
            local occupied = isfunction(ent.GetDriver) and IsValid(ent:GetDriver())
            for _, child in ipairs(ent:GetChildren()) do
                if isfunction(child.GetDriver) and IsValid(child:GetDriver()) then occupied = true end
            end
            if not occupied then SafeRemoveEntity(ent) managed[ent] = nil end
        end
    end
end)
