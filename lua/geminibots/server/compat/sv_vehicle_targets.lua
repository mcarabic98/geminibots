-- Occupied Source vehicles and addon roots with passenger seats.
GeminiBots.VehicleTargets = {}
local V = GeminiBots.VehicleTargets
function V:RootOf(ply)
    if not IsValid(ply) or not ply:InVehicle() then return nil end
    local ent, root = ply:GetVehicle(), nil
    for _=1,8 do
        if not IsValid(ent) then break end
        if self:IsVehicle(ent) then root=ent end
        ent=ent:GetParent()
    end
    return root
end
function V:BelongsTo(ent, root)
    if IsValid(ent) and ent:IsPlayer() then return self:RootOf(ent) == root end
    for _=1,8 do
        if not IsValid(ent) then return false end
        if ent==root then return true end
        ent=ent:GetParent()
    end
    return false
end
function V:IsVehicle(ent)
    return IsValid(ent) and not ent:IsPlayer() and not ent.IS_DRR
        and (ent:IsVehicle() or ent.IsSimfphyscar == true or isfunction(ent.GetDriverSeat))
end
function V:IsHostile(bot, ent)
    local cv = GetConVar("geminibots_attack_vehicles_onfoot")
    if not cv or not cv:GetBool() or bot.ply:InVehicle() or not self:IsVehicle(ent) then return false end
    if GeminiBots.LVS and GeminiBots.LVS:IsVehicle(ent) then return GeminiBots.LVS:IsHostile(bot, ent) end
    if ent.IsDestroyed and ent:IsDestroyed() then return false end
    local seats = {ent}
    if ent.GetDriverSeat then seats[#seats + 1] = ent:GetDriverSeat() end
    if ent.GetPassengerSeats then
        for _, seat in pairs(ent:GetPassengerSeats() or {}) do seats[#seats + 1] = seat end
    end
    for _, child in ipairs(ent:GetChildren()) do seats[#seats + 1] = child end
    local cfg = GeminiBots.Config
    local mode = cfg and cfg.Targeting and cfg.Targeting.Mode or "both"
    if mode == "npcs" then return false end
    for _, seat in pairs(seats) do
        local driver = IsValid(seat) and seat.GetDriver and seat:GetDriver()
        if IsValid(driver) and driver ~= bot.ply then
            local duel = GeminiBots.Duels and GeminiBots.Duels[bot.ply]
            if (not duel or driver == duel.enemy) and GeminiBots.Vision:IsValidTarget(bot, driver) then return true end
        end
    end
    return false
end
function V:AllHostile(bot, pos, range, out)
    if CurTime() >= (self.nextCache or 0) then
        self.nextCache, self.cache = CurTime() + 1, {}
        for _, ent in ipairs(ents.GetAll()) do
            if self:IsVehicle(ent) and not (GeminiBots.LVS and GeminiBots.LVS:IsVehicle(ent)) then
                self.cache[#self.cache + 1] = ent
            end
        end
    end
    for _, ent in ipairs(self.cache or {}) do
        if IsValid(ent) and pos:DistToSqr(ent:GetPos()) <= range * range and self:IsHostile(bot, ent) then
            out[#out + 1] = ent
        end
    end
end
