--[[
    GeminiBots - ESP Renderer (Client)
    Рисует боксы ботов + инфо рядом (состояние, цель, HP, оружие, дистанция)
    и опциональные скелеты. Данные приходят только включившим админам,
    10 раз в секунду. Без developer не зависит ни от чего.
]]--

GeminiBots = GeminiBots or {}
GeminiBots.ESPEnabled = GeminiBots.ESPEnabled or false
GeminiBots.ESPSkeleton = GeminiBots.ESPSkeleton or false
GeminiBots.ESPCache = nil

-- Какие элементы ESP рисовать (клиентские, серверу все равно)
CreateClientConVar("geminibots_esp_boxes", "1", true, false, "ESP: боксы вокруг ботов")
CreateClientConVar("geminibots_esp_hp", "1", true, false, "ESP: полоса HP")
CreateClientConVar("geminibots_esp_info", "1", true, false, "ESP: строки инфо (ник, HP, цель, оружие)")
CreateClientConVar("geminibots_esp_status", "1", true, false, "ESP: статусы (оглушение, огонь, бомба, звук)")

GeminiBots.ConVarDescs = GeminiBots.ConVarDescs or {}
GeminiBots.ConVarDescs["geminibots_esp_boxes"] = "ESP: боксы вокруг ботов (вкл/выкл)"
GeminiBots.ConVarDescs["geminibots_esp_hp"] = "ESP: полоса HP слева от бокса (вкл/выкл)"
GeminiBots.ConVarDescs["geminibots_esp_info"] = "ESP: ник, состояние, HP, цель, оружие (вкл/выкл)"
GeminiBots.ConVarDescs["geminibots_esp_status"] = "ESP: оглушение, огонь, бомба, звук и путь (вкл/выкл)"
GeminiBots.ConVarDescsEN = GeminiBots.ConVarDescsEN or {}
GeminiBots.ConVarDescsEN["geminibots_esp_boxes"] = "ESP: boxes around bots (on/off)"
GeminiBots.ConVarDescsEN["geminibots_esp_hp"] = "ESP: HP bar left of the box (on/off)"
GeminiBots.ConVarDescsEN["geminibots_esp_info"] = "ESP: nick, state, HP, target, weapon (on/off)"
GeminiBots.ConVarDescsEN["geminibots_esp_status"] = "ESP: blind, fire, bomb, sound and path (on/off)"

function GeminiBots.SetESP(on)
    GeminiBots.ESPEnabled = (on == true)
    net.Start("GeminiBots_ESPToggle")
    net.WriteBool(GeminiBots.ESPEnabled)
    net.SendToServer()
    if not GeminiBots.ESPEnabled then
        GeminiBots.ESPCache = nil
    end
end

concommand.Add("geminibots_esp", function()
    GeminiBots.SetESP(not GeminiBots.ESPEnabled)
    chat.AddText(Color(100, 200, 255), "[GeminiBots] ESP: ",
        Color(255, 255, 255), GeminiBots.ESPEnabled and "ВКЛ" or "ВЫКЛ")
end, nil, "Вкл/выкл ESP ботов (только админам)")

net.Receive("GeminiBots_ESPData", function()
    local n = net.ReadUInt(8)
    if n == 0 then
        GeminiBots.ESPCache = nil
        return
    end

    -- Сливаем с кешем: render-позиции живут дальше (сглаживание),
    -- снап — только при первом появлении или телепорте
    local oldByEnt = {}
    if GeminiBots.ESPCache then
        for _, old in ipairs(GeminiBots.ESPCache.bots) do
            if IsValid(old.ent) then oldByEnt[old.ent] = old end
        end
    end

    local list = {}
    for i = 1, n do
        local ent = net.ReadEntity()
        local pos = net.ReadVector()
        local eye = net.ReadVector()
        local entry = {
            ent = ent,
            tpos = pos,
            teye = eye,
            rpos = Vector(pos.x, pos.y, pos.z),
            reye = Vector(eye.x, eye.y, eye.z),
            hp = net.ReadUInt(16),
            maxhp = net.ReadUInt(16),
            state = net.ReadUInt(4),
            target = net.ReadString(),
            weapon = net.ReadString(),
            flags = net.ReadUInt(4),
            snd = net.ReadUInt(3),
            blind = net.ReadUInt(8),
            bomb = net.ReadUInt(3)
        }
        entry.team = math.floor((entry.flags or 0) / 4)
        if net.ReadBool() then
            local iv = net.ReadVector()
            entry.inv = iv
            -- Точку звука опускаем на пол одним трассом: путь рисуем по земле
            local gtr = util.TraceLine({
                start = iv + Vector(0, 0, 32),
                endpos = iv - Vector(0, 0, 256),
                mask = MASK_SOLID_BRUSHONLY
            })
            entry.invG = gtr.Hit and (gtr.HitPos + Vector(0, 0, 4)) or iv
        end
        entry.cheat = net.ReadUInt(3)
        entry.lvsAction = net.ReadString()
        entry.order = net.ReadString()
        local old = IsValid(ent) and oldByEnt[ent] or nil
        if old and old.rpos and old.rpos:Distance(pos) < 400 then
            entry.rpos = old.rpos
            entry.reye = old.reye or entry.reye
        end
        list[i] = entry
    end
    GeminiBots.ESPCache = { bots = list, expire = CurTime() + 0.3 }
end)

-- Порядок ДОЛЖЕН совпадать с STATE_IDS на сервере (+1: Lua-индекс с 1)
local STATE_NAMES = { "idle", "wander", "combat", "flee", "investigate", "plant", "defuse",
    "enter_vehicle", "drive_vehicle", "repair_vehicle", "evade_vehicle", "ally_order" }
local STATE_COLORS = {
    Color(80, 200, 120), -- idle: зеленый
    Color(80, 200, 120), -- wander: зеленый
    Color(255, 80, 80), -- combat: красный
    Color(255, 200, 80), -- flee: желтый
    Color(100, 200, 255), -- investigate: голубой
    Color(255, 150, 50), -- plant: оранжевый
    Color(80, 220, 255), -- defuse: циан
    Color(120, 180, 255), -- enter_vehicle
    Color(100, 200, 255), -- drive_vehicle
    Color(100, 240, 180), -- repair_vehicle
    Color(255, 190, 80), -- evade_vehicle
    Color(160, 200, 255), -- ally_order
}

-- Пары костей для скелета (имена ValveBiped есть у всех playermodel)
local BONE_PAIRS = {
    { "ValveBiped.Bip01_Head1", "ValveBiped.Bip01_Neck1" },
    { "ValveBiped.Bip01_Neck1", "ValveBiped.Bip01_Spine2" },
    { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_Spine" },
    { "ValveBiped.Bip01_Spine", "ValveBiped.Bip01_Pelvis" },
    { "ValveBiped.Bip01_Pelvis", "ValveBiped.Bip01_L_Thigh" },
    { "ValveBiped.Bip01_Pelvis", "ValveBiped.Bip01_R_Thigh" },
    { "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_L_Calf" },
    { "ValveBiped.Bip01_R_Thigh", "ValveBiped.Bip01_R_Calf" },
    { "ValveBiped.Bip01_L_Calf", "ValveBiped.Bip01_L_Foot" },
    { "ValveBiped.Bip01_R_Calf", "ValveBiped.Bip01_R_Foot" },
    { "ValveBiped.Bip01_L_Clavicle", "ValveBiped.Bip01_L_UpperArm" },
    { "ValveBiped.Bip01_R_Clavicle", "ValveBiped.Bip01_R_UpperArm" },
    { "ValveBiped.Bip01_L_UpperArm", "ValveBiped.Bip01_L_Forearm" },
    { "ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_R_Forearm" },
    { "ValveBiped.Bip01_L_Forearm", "ValveBiped.Bip01_L_Hand" },
    { "ValveBiped.Bip01_R_Forearm", "ValveBiped.Bip01_R_Hand" }
}

-- Кеш индексов костей: модель -> { {i1, i2} }. LookupBone один раз на модель.
local boneCache = {}

local function GetSkeletonPairs(ent)
    local model = ent:GetModel()
    if boneCache[model] == nil then
        local pairs = {}
        for _, b in ipairs(BONE_PAIRS) do
            local a = ent:LookupBone(b[1])
            local c = ent:LookupBone(b[2])
            if a and c then table.insert(pairs, { a, c }) end
        end
        boneCache[model] = pairs
    end
    return boneCache[model]
end

local function DrawSkeleton(ent)
    if not IsValid(ent) or not ent:Alive() then return end
    surface.SetDrawColor(255, 255, 255, 220)
    for _, pair in ipairs(GetSkeletonPairs(ent)) do
        local p1 = ent:GetBonePosition(pair[1])
        local p2 = ent:GetBonePosition(pair[2])
        if p1 and p2 then
            local s1, s2 = p1:ToScreen(), p2:ToScreen()
            if s1.visible and s2.visible then
                surface.DrawLine(s1.x, s1.y, s2.x, s2.y)
            end
        end
    end
end

-- Цвета и строки статусов: HUDPaint гоняет их каждый кадр на каждого бота,
-- поэтому аллоцируем один раз (строки — лениво на язык), а не в цикле рисования
local COLOR_OUTLINE = Color(0, 0, 0, 255)
local ESPColors = {
    blind = Color(255, 220, 80),
    fire = Color(255, 140, 40),
    sound = Color(100, 200, 255),
    bomb = Color(255, 150, 50),
    cheat = Color(255, 120, 120),
    teamRebel = Color(255, 130, 60),
    teamCombine = Color(130, 140, 255),
}
local ESPStrings = nil
local ESPStringsLang = nil

local function GetESPStrings()
    local lang = GeminiBots.GetMenuLang()
    if ESPStringsLang ~= lang or not ESPStrings then
        local L = GeminiBots.LangStr
        ESPStringsLang = lang
        ESPStrings = {
            blind = L{
                ru = "ОГЛУШЕН %.1fс", uk = "ОСЛІПЛЕНИЙ %.1fс", es = "CEGADO %.1fs",
                pt = "CEGADO %.1fs", en = "BLINDED %.1fs" },
            fire = L{
                ru = "ОГОНЬ — ОТХОД", uk = "ВОГОНЬ — ВІДХІД", es = "FUEGO — RETIRADA",
                pt = "FOGO — RECUAR", en = "FIRE — BACK" },
            kinds = L{
                ru = { "ищет", "выстрел", "шаги", "декой", "бомба" },
                uk = { "шукає", "постріл", "кроки", "декой", "бомба" },
                es = { "buscando", "disparos", "pasos", "señuelo", "bomba" },
                pt = { "procurando", "tiros", "passos", "isca", "bomba" },
                en = { "searching", "gunfire", "steps", "decoy", "bomb" } },
            bombWord = L{
                ru = "БОМБА", uk = "БОМБА", es = "BOMBA",
                pt = "BOMBA", en = "BOMB" },
            bomb = L{
                ru = { "ставлю", "убегаю", "ищу", "дефужу", "не хватит времени" },
                uk = { "ставлю", "тікаю", "шукаю", "розміновую", "не вистачить часу" },
                es = { "plantando", "huyendo", "buscando", "desactivando", "sin tiempo" },
                pt = { "plantando", "fugindo", "procurando", "desarmando", "sem tempo" },
                en = { "planting", "fleeing", "seeking", "defusing", "no time" } },
            cheatWord = L{
                ru = "ЧИТЕР", uk = "ЧИТЕР", es = "TRAMPOSO",
                pt = "TRAPACEIRO", en = "CHEATER" },
            cheat = L{
                ru = { "легит", "аим", "читак", "хвх" },
                uk = { "легіт", "аім", "читер", "хвх" },
                es = { "legit", "aim", "tramposo", "hvh" },
                pt = { "legit", "aim", "trapaceiro", "hvh" },
                en = { "legit", "aim", "cheater", "hvh" } },
        }
    end
    return ESPStrings
end

hook.Add("HUDPaint", "GeminiBots_DrawESP", function()
    local cache = GeminiBots.ESPCache
    if not cache or CurTime() > cache.expire then return end

    local lpPos = IsValid(LocalPlayer()) and LocalPlayer():GetPos() or Vector(0, 0, 0)

    -- Какие элементы рисуем (тумблеры из админки)
    local function EOn(name)
        local cv = GetConVar(name)
        if not cv then return true end
        return cv:GetBool()
    end
    local showBoxes, showHP = EOn("geminibots_esp_boxes"), EOn("geminibots_esp_hp")
    local showInfo, showStatus = EOn("geminibots_esp_info"), EOn("geminibots_esp_status")

    -- Бокс плавно дотягивается до серверной позиции вместо рывков
    local k = 1 - math.exp(-18 * FrameTime())

    for _, b in ipairs(cache.bots) do
        -- Дотягиваем render-позицию к свежей серверной
        b.rpos.x = Lerp(k, b.rpos.x, b.tpos.x)
        b.rpos.y = Lerp(k, b.rpos.y, b.tpos.y)
        b.rpos.z = Lerp(k, b.rpos.z, b.tpos.z)
        b.reye.x = Lerp(k, b.reye.x, b.teye.x)
        b.reye.y = Lerp(k, b.reye.y, b.teye.y)
        b.reye.z = Lerp(k, b.reye.z, b.teye.z)

        local feet = b.rpos:ToScreen()
        local head = b.reye:ToScreen()
        if (not feet.visible) and (not head.visible) then continue end

        local height = math.abs(feet.y - head.y)
        if height < 4 then continue end

        local col = STATE_COLORS[b.state + 1] or STATE_COLORS[1]
        local w = height * 0.45
        local x, y = feet.x - w / 2, head.y

        -- Бокс
        if showBoxes then
            surface.SetDrawColor(col.r, col.g, col.b, 255)
            surface.DrawOutlinedRect(x, y, w, height)
        end

        -- Полоса HP слева
        if showHP then
            local frac = math.Clamp(b.hp / math.max(1, b.maxhp), 0, 1)
            surface.SetDrawColor(0, 0, 0, 200)
            surface.DrawRect(x - 7, y, 5, height)
            surface.SetDrawColor(255 * (1 - frac), 255 * frac, 60, 255)
            surface.DrawRect(x - 7, y + height * (1 - frac), 5, height * frac)
        end

        -- Инфо справа от бокса
        local nick = (IsValid(b.ent) and b.ent:Nick()) or "?"
        local dist = math.floor(lpPos:Distance(b.rpos))
        local tx = x + w + 5
        local ty = y
        local function text(s)
            draw.SimpleTextOutlined(s, "DermaDefault", tx, ty, col, 0, 0, 1, COLOR_OUTLINE)
            ty = ty + 13
        end
        if showInfo then
            text(nick .. " [" .. (STATE_NAMES[b.state + 1] or "?") .. "]")
            text(string.format("HP %d/%d | %d", b.hp, b.maxhp, dist))
            text("> " .. b.target)
            text(b.weapon)
            -- Команда детматча (только HL2MP присылает ненулевую)
            if (b.team or 0) == 1 then
                draw.SimpleTextOutlined("REBEL", "DermaDefault", tx, ty,
                    ESPColors.teamRebel, 0, 0, 1, COLOR_OUTLINE)
                ty = ty + 13
            elseif (b.team or 0) == 2 then
                draw.SimpleTextOutlined("COMBINE", "DermaDefault", tx, ty,
                    ESPColors.teamCombine, 0, 0, 1, COLOR_OUTLINE)
                ty = ty + 13
            end
        end

        -- Статусы: оглушение, огонь, какой звук проверяет
        if showStatus then
        local st = GetESPStrings()
        local function textc(s, c)
            draw.SimpleTextOutlined(s, "DermaDefault", tx, ty, c, 0, 0, 1, COLOR_OUTLINE)
            ty = ty + 13
        end
        local flags = b.flags or 0
        if b.lvsAction ~= "" then textc("LVS: " .. b.lvsAction, ESPColors.sound) end
        if b.order ~= "" then textc("Приказ: " .. b.order, ESPColors.sound) end
        if bit.band(flags, 1) ~= 0 then
            textc(string.format(st.blind, (b.blind or 0) / 10), ESPColors.blind)
        end
        if bit.band(flags, 2) ~= 0 then
            textc(st.fire, ESPColors.fire)
        end
        if b.state == 4 then
            -- Бомбу показывает отдельная строка, тут не дублируем
            if (b.snd or 0) ~= 4 then
                textc("→ " .. (st.kinds[(b.snd or 0) + 1] or st.kinds[1]), ESPColors.sound)
            end
        end
        -- Статус бомбы: ставлю, убегаю, ищу, дефужу, не хватит времени
        if (b.bomb or 0) > 0 then
            textc(st.bombWord .. ": " .. (st.bomb[b.bomb] or "?"), ESPColors.bomb)
        end
        -- Читер: тир из команды спавна
        if (b.cheat or 0) > 0 then
            textc(st.cheatWord .. ": " .. (st.cheat[b.cheat] or "?"), ESPColors.cheat)
        end

        -- Путь до звука стелим по полу: сегменты между ног бота
        -- и землей под звуком. Источник помечаем кругом.
        if b.state == 4 and b.invG then
            surface.SetDrawColor(ESPColors.sound.r, ESPColors.sound.g, ESPColors.sound.b, 200)
            local prev = nil
            for i = 0, 10 do
                local t = i / 10
                local p = Vector(
                    Lerp(t, b.rpos.x, b.invG.x),
                    Lerp(t, b.rpos.y, b.invG.y),
                    Lerp(t, b.rpos.z, b.invG.z))
                local s = p:ToScreen()
                if s.visible then
                    if prev then surface.DrawLine(prev.x, prev.y, s.x, s.y) end
                    prev = s
                else
                    prev = nil
                end
            end
            local ip = b.invG:ToScreen()
            if ip.visible then
                local r = math.Clamp(1400 / math.max(1, dist), 6, 24)
                local sc = ESPColors.sound
                surface.DrawCircle(ip.x, ip.y, r, sc.r, sc.g, sc.b, 220)
            end
        end
        end -- showStatus

        -- Скелет рисуем только в PVS: вне его кости замирают на старом месте
        if GeminiBots.ESPSkeleton and IsValid(b.ent) and not b.ent:IsDormant() then
            DrawSkeleton(b.ent)
        end
    end
end)
