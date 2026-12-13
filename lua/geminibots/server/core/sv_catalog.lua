-- Server-authoritative spawn catalog and compatibility inventory.
local S = GeminiBots.Spawner
for _, name in ipairs({"GeminiBots_RequestEntities", "GeminiBots_Entities", "GeminiBots_SetEntity", "GeminiBots_RequestAddons", "GeminiBots_Addons"}) do
    util.AddNetworkString(name)
end
local function Admin(ply) return IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin() or game.SinglePlayer()) end
local function Request(ply, key)
    if not IsValid(ply) then return false end
    ply.GeminiCatalogTimes = ply.GeminiCatalogTimes or {}
    if CurTime() < (ply.GeminiCatalogTimes[key] or 0) then return false end
    ply.GeminiCatalogTimes[key] = CurTime() + 0.5
    return true
end
function S:EntityCatalog()
    local selected, entries = {}, {}
    for id in GetConVar("geminibots_spawn_entity_pool"):GetString():gmatch("[%w_%-]+") do selected[string.lower(id)] = true end
    local function add(id, data)
        if type(id) ~= "string" or #id > 128 or not id:match("^[%w_%-]+$") then return end
        local stored = scripted_ents.GetStored(id)
        if stored then
            if not scripted_ents.GetMember(id, "Spawnable") or scripted_ents.GetMember(id, "AdminOnly")
                or not isfunction(scripted_ents.GetMember(id, "SpawnFunction")) then return end
        elseif data.AdminOnly then return end
        entries[id] = {id=id, name=tostring(data.PrintName or data.Name or id),
            category=tostring(data.Category or "Other"), active=selected[string.lower(id)] == true}
    end
    for id, data in pairs(list.Get("SpawnableEntities") or {}) do add(id, data) end
    for id in pairs(scripted_ents.GetList()) do
        add(id, {PrintName=scripted_ents.GetMember(id,"PrintName"), Category=scripted_ents.GetMember(id,"Category")})
    end
    local out = {}
    for _, entry in pairs(entries) do out[#out+1] = entry end
    table.sort(out, function(a,b) return a.id < b.id end)
    return out
end
local transfer = 0
local function SendEntities(ply)
    local blob = util.Compress(util.TableToJSON(S:EntityCatalog()))
    if not blob or #blob > 30000 * 255 then return end
    transfer = (transfer + 1) % 65536
    local total = math.max(1, math.ceil(#blob / 30000))
    for i=1,total do
        local chunk = blob:sub((i-1)*30000+1,i*30000)
        net.Start("GeminiBots_Entities")
        net.WriteUInt(transfer,16); net.WriteUInt(total,8); net.WriteUInt(i,8)
        net.WriteUInt(#chunk,16); net.WriteData(chunk,#chunk); net.Send(ply)
    end
end
net.Receive("GeminiBots_RequestEntities", function(_,ply)
    if Request(ply,"entities") then SendEntities(ply) end
end)
net.Receive("GeminiBots_SetEntity", function(_,ply)
    if not Admin(ply) or not Request(ply,"set_entity") then return end
    local id, active = net.ReadString(), net.ReadBool()
    if #id > 128 then return end
    local valid = false
    for _, entry in ipairs(S:EntityCatalog()) do if entry.id == id then valid=true break end end
    if not valid then return end
    local pool = {}
    for key in GetConVar("geminibots_spawn_entity_pool"):GetString():gmatch("[%w_%-]+") do pool[string.lower(key)] = true end
    pool[string.lower(id)] = active or nil
    local keys = {}; for key in pairs(pool) do keys[#keys+1]=key end
    table.sort(keys)
    local value = table.concat(keys,",")
    if #value > 60000 then return end
    GetConVar("geminibots_spawn_entity_pool"):SetString(value)
end)
net.Receive("GeminiBots_RequestAddons", function(_,ply)
    if not Request(ply,"addons") then return end
    local out = GeminiBots.WeaponAdapters:GetAdaptersList()
    for _, entry in ipairs(out) do entry.active = entry.detected and entry.active == true end
    local function add(title, detected, convar)
        local cv = convar and GetConVar(convar)
        out[#out+1]={title=title, detected=detected == true, active=detected == true and (not cv or cv:GetBool()), convar=convar}
    end
    add("LVS Framework", LVS ~= nil and scripted_ents.GetStored("lvs_base") ~= nil, "geminibots_lvs_enabled")
    add("Drones Rewrite", DRONES_REWRITE ~= nil and scripted_ents.GetStored("dronesrewrite_base") ~= nil, "geminibots_drones_enabled")
    add("VJ Base", VJ ~= nil or scripted_ents.GetStored("npc_vj_creature_base") ~= nil)
    add("DrGBase", DrGBase ~= nil or scripted_ents.GetStored("drgbase_nextbot") ~= nil)
    add("ULX", ulx ~= nil)
    add("Murder", GeminiBots.MurderActive and GeminiBots.MurderActive() == true)
    add("HL2 Deathmatch", GeminiBots.HL2MPActive and GeminiBots.HL2MPActive() == true)
    net.Start("GeminiBots_Addons"); net.WriteTable(out); net.Send(ply)
end)
