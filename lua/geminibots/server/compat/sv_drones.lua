--[[
    GeminiBots - Drones Rewrite Director
    Боты «сами» развертывают дронов Drones Rewrite: директор выбирает спокойного
    бота, тот останавливается, что-то настраивает — и рядом появляется дрон
    с AI-модулями. Тип дрона подбирается по роли бота (снайпер, подрывник,
    штурмовик), и по типу дрона ставится свой набор AI-модулей.

    Кража: боты могут угнать чужой дрон — игрока или брошенный. Если дрон
    далеко, бот идет к нему (investigate), рядом «взламывает» его пару секунд,
    после чего дрон меняет владельца и служит боту. Угоняем не все: ядерное
    и сверхтяжелое боты не трогают.

    Свои не бьют своих: все боты и их дроны прописаны в dronesrewrite_friends,
    поэтому AI дронов игнорирует бот-сквад. Топливо и патроны боты пополняют
    своим дронам сами; если бот-владелец ушел, дрон переписывается на другого
    бота или тихо убирается.

    Без Drones Rewrite спит. В Murder не работает (там боты не воюют со всеми).
]]

GeminiBots = GeminiBots or {}

local DEPLOY_TIME = 2.2 -- бот «настраивает» своего дрона
local HACK_TIME = 1.6 -- взлом чужого дрона
local ASSIGN_COOLDOWN = 20 -- пауза между развертываниями
local STEAL_COOLDOWN = 30 -- пауза между угонами
local HACK_RADIUS = 280 -- ближе этого — можно взламывать
local HACK_SEEK_DIST = 2500 -- дальше этого — не идем вообще
local MAINTAIN_INTERVAL = 5 -- сервис дронов (топливо, патроны, друзья)
local STEAL_TIMEOUT = 30 -- предел времени подхода к выбранному дрону

-- Пулы классов по ролям: берется первый класс, зарегистрированный в DRR
local ROLE_CLASSES = {
    assault = {
        "dronesrewrite_gunner",
        "dronesrewrite_stormtrooper",
        "dronesrewrite_attackdr",
        "dronesrewrite_warriordr",
        "dronesrewrite_helicopter",
        "dronesrewrite_scout",
    },
    sniper = {
        "dronesrewrite_sniper",
        "dronesrewrite_jiedr",
        "dronesrewrite_crucifier",
    },
    bomber = {
        "dronesrewrite_bomb",
        "dronesrewrite_plasmabomb",
        "dronesrewrite_minedr",
    },
    support = {
        "dronesrewrite_healer",
        "dronesrewrite_medic",
        "dronesrewrite_defender",
    },
    recon = {
        "dronesrewrite_camera",
        "dronesrewrite_ardrone",
        "dronesrewrite_bird",
        "dronesrewrite_flower",
    },
}

-- Обратный индекс: класс -> роль (для угона «с учетом типа дрона»)
local CLASS_TO_ROLE = {}
for role, classes in pairs(ROLE_CLASSES) do
    for _, class in ipairs(classes) do
        CLASS_TO_ROLE[class] = role
    end
end

-- AI-модули по роли (слот AI: лимит 5, ставим не больше 3)
local ROLE_MODULES = {
    assault = { "AI Attack", "AI Moving core", "AI Follow owner" },
    sniper = { "AI Attack", "AI Moving core", "AI Follow owner" },
    bomber = { "AI Attack", "AI Moving core", "AI Follow owner" },
    support = { "AI Moving core", "AI Follow owner" },
    recon = { "AI Random moving", "AI Moving core" },
}

-- Что боты не угоняют: ядерное и сверхтяжелое слишком опасно/дорого,
-- служебное (консоли, станции) — не боевые дроны
local STEAL_BLACKLIST = {
    ["dronesrewrite_nukedr"] = true,
    ["dronesrewrite_mothership"] = true,
    ["dronesrewrite_helldrone"] = true,
    ["dronesrewrite_artillerymain"] = true,
    ["dronesrewrite_console"] = true,
    ["dronesrewrite_controller"] = true,
    ["dronesrewrite_fuelstation"] = true,
    ["dronesrewrite_dronebox"] = true,
}

-- Реестр управляемых дронов: [дрон] = бот-владелец (Player)
local Managed = {}

-- Публичный API для восприятия (sv_vision) и будущих расширений
GeminiBots.Drones = GeminiBots.Drones or {}

-- Занят ли дрон: за штурвалом пилот или его AI ведет бой (Buffer.Enemy
-- ставится самим AI Drones Rewrite на каждый тик стрельбы). Плюс недавний
-- огонь: между очередями Buffer.Enemy мерцает, и бот выпадал из боя
function GeminiBots.Drones:IsBusyDrone(dr)
    if not IsValid(dr) or not dr.IS_DRR then return false end
    if IsValid(dr:GetDriver()) then return true end
    local enemy = dr.Buffer and dr.Buffer.Enemy
    if IsValid(enemy) then return true end
    if dr.GeminiFireTime and CurTime() - dr.GeminiFireTime < 6 then return true end
    return false
end

-- Жив ли дрон с точки зрения боевой логики ботов. DRR держит жизнь
-- в своем HealthAmount (движковое Health у дрона нулевое), поэтому
-- Entity:Alive() для дрона всегда «мертв» — сверяемся с самим DRR
function GeminiBots.Drones:IsAliveDrone(dr)
    if not IsValid(dr) or not dr.IS_DRR then return false end
    local ok, destroyed = pcall(function() return dr:IsDroneDestroyed() end)
    if ok then return not destroyed end
    return true
end

-- Дрон стрелял: держим его «занятым» еще 6 сек после последнего выстрела.
-- Ствол — припарентая часть без IS_DRR, смотрим и на родителя
hook.Add("EntityFireBullets", "GeminiBots_Drones_FireMark", function(ent)
    if not IsValid(ent) then return end
    if ent.IS_DRR then
        ent.GeminiFireTime = CurTime()
        return
    end
    local owner = ent:GetParent()
    if IsValid(owner) and owner.IS_DRR then
        owner.GeminiFireTime = CurTime()
    end
end)

-- Враждебен ли дрон боту: чужой, целый и занятый. Свободные дроны —
-- не цели, их боты крадут (см. FindStealTarget)
function GeminiBots.Drones:IsHostileDrone(bot, dr)
    if not self:IsAliveDrone(dr) then return false end
    if dr.GeminiBotOwner ~= nil then return false end -- свой бот-сквад
    local ok, destroyed = pcall(function() return dr:IsDroneDestroyed() end)
    if ok and destroyed then return false end

    if not self:IsBusyDrone(dr) then return false end

    -- За штурвалом игрок: дрон враждебен ровно тогда, когда мы целились
    -- бы в самого пилота (команды, режимы). Свой бот за штурвалом — не враг
    local driver = dr:GetDriver()
    local mode = GeminiBots.Config.Targeting and GeminiBots.Config.Targeting.Mode or "both"
    if IsValid(driver) then
        if mode == "npcs" then return false end
        if GeminiBots.GetBot and GeminiBots:GetBot(driver) then return false end
        return GeminiBots.Vision:IsValidTarget(bot, driver)
    end

    return mode ~= "players"
end

-- Дополнить пул кандидатов бота занятыми чужими дронами в радиусе зрения.
-- Свободных сюда не кладем: их боты воруют, а не отстреливают
function GeminiBots.Drones:AllHostileDrones(bot, botPos, range, out)
    local cfg = GeminiBots.Config
    if not (cfg and cfg.Drones and cfg.Drones.AttackBusy) then return end

    for _, dr in ipairs(ents.FindByClass("dronesrewrite_*")) do
        if dr.IS_DRR
            and dr.GeminiBotOwner == nil
            and botPos:DistToSqr(dr:GetPos()) <= range * range
            and self:IsHostileDrone(bot, dr) then
            out[#out + 1] = dr
        end
    end
end

-- Синхронизация движкового здоровья с DRR: часть систем ботов читает
-- обычное Entity:Health, а дрон держит жизнь в своем HealthAmount
-- и NWInt "Health"
function GeminiBots.Drones:SyncEngineHealth(drone)
    pcall(function()
        local hp = drone:GetNWInt("Health")
        if hp and hp > 0 and drone.SetHealth then drone:SetHealth(hp) end
    end)
end

-- Drones Rewrite загружен и база дрона зарегистрирована
local function DRRReady()
    return DRONES_REWRITE ~= nil
        and istable(DRONES_REWRITE.Modules)
        and scripted_ents.GetStored("dronesrewrite_base") ~= nil
end

local function Enabled()
    local cfg = GeminiBots.Config
    return cfg and cfg.Enabled and cfg.Drones and cfg.Drones.Enabled
        and not (GeminiBots.MurderActive and GeminiBots.MurderActive()) and DRRReady()
end

local function CanAct(bot)
    return Enabled() and IsValid(bot.ply) and bot.ply:Alive()
        and GeminiBots:GetBot(bot.ply) == bot and not bot.ply:InVehicle()
        and (bot.state == "idle" or bot.state == "wander" or bot.state == "investigate")
        and not bot.allyOrder and not IsValid(bot.target) and not IsValid(bot.GeminiDroneEnt)
end

local function CountManaged()
    local count = 0
    for drone in pairs(Managed) do
        if GeminiBots.Drones:IsAliveDrone(drone) then count = count + 1 end
    end
    return count
end

local function CanHack(bot, drone)
    if not GeminiBots.Drones:IsAliveDrone(drone) or STEAL_BLACKLIST[drone:GetClass()]
        or drone.GeminiBotOwner ~= nil or Managed[drone]
        or GeminiBots.Drones:IsBusyDrone(drone) then return false end
    if bot.ply:GetPos():DistToSqr(drone:GetPos()) > HACK_RADIUS * HACK_RADIUS then return false end
    local tr = util.TraceLine({start = bot.ply:EyePos(), endpos = drone:WorldSpaceCenter(), filter = bot.ply})
    return not tr.Hit or tr.Entity == drone
        or (IsValid(tr.Entity) and tr.Entity:GetParent() == drone)
end

function GeminiBots.Drones:CancelActions(bot)
    bot.GeminiDroneDeploy = nil
    bot.GeminiDroneSteal = nil
    if bot.investigateKind == "drone" then
        GeminiBots.Navigator:Stop(bot)
        bot.investigateKind = nil
        bot.investigatePos = nil
        bot.investigateTime = 0
    end
end

local function ClassExists(class)
    return scripted_ents.GetStored(class) ~= nil
end

-- Первый живой класс из пула роли
local function ResolveClass(role)
    for _, class in ipairs(ROLE_CLASSES[role] or ROLE_CLASSES.assault) do
        if ClassExists(class) then return class end
    end
    return nil
end

-- Роль по классу дрона; для незнакомых классов — эвристика:
-- есть ствол с патронами -> штурмовик, иначе разведка
local function RoleFromDrone(drone)
    local role = CLASS_TO_ROLE[drone:GetClass()]
    if role then return role end

    local hasGun = false
    pcall(function()
        for _, wep in pairs(drone.ValidWeapons or {}) do
            if IsValid(wep)
                and ((wep.PrimaryAmmoMax or 0) > 0 or (wep.SecondaryAmmoMax or 0) > 0) then
                hasGun = true
                break
            end
        end
    end)
    return hasGun and "assault" or "recon"
end

-- Роль бота по его оружию: какой дрон ему «по руке»
local function DetectBotRole(bot)
    local hasSniper, hasBoom = false, false
    for _, wep in pairs(bot.ply:GetWeapons() or {}) do
        local c = string.lower(IsValid(wep) and wep:GetClass() or "")
        if string.find(c, "sniper", 1, true) or string.find(c, "awp", 1, true)
            or string.find(c, "ssg", 1, true)
            or string.find(c, "marksman", 1, true) then
            hasSniper = true
        end
        if string.find(c, "c4", 1, true) or string.find(c, "grenade", 1, true)
            or string.find(c, "explos", 1, true) or string.find(c, "rpg", 1, true)
            or string.find(c, "launcher", 1, true) or string.find(c, "molotov", 1, true)
            or string.find(c, "incend", 1, true) then
            hasBoom = true
        end
    end

    if hasBoom then return "bomber" end
    if hasSniper then return "sniper" end

    -- Без явной роли — немного разнообразия: разведка, поддержка, штурм
    local r = math.Rand(0, 1)
    if r < 0.12 then return "recon" end
    if r < 0.20 then return "support" end
    return "assault"
end

-- Ставим модули роли (pcall: модуль может отсутствовать в сборке DRR)
local function InstallRoleModules(drone, role)
    for _, name in ipairs(ROLE_MODULES[role] or ROLE_MODULES.assault) do
        pcall(function() drone:AddModule(name) end)
    end
end

-- Точка развертывания: перед ботом и выше, если перед ним стена — над головой
local function FindSpawnPos(ply)
    local base = ply:GetPos()
    local pos = base + ply:GetForward() * 90 + Vector(0, 0, 70)
    local tr = util.TraceLine({
        start = base + Vector(0, 0, 50),
        endpos = pos,
        filter = ply,
    })
    if tr.Hit or tr.StartSolid then
        pos = base + Vector(0, 0, 110)
    end
    return pos
end

-- Спавн дрона с владельцем-ботом и модулями роли
local function SpawnDroneForBot(bot, class, role)
    local ply = bot.ply

    local drone = ents.Create(class)
    if not IsValid(drone) then return nil end

    drone:SetupOwner(ply)
    drone:SetPos(FindSpawnPos(ply))
    drone:SetAngles(Angle(0, ply:GetAngles().y, 0))
    drone:Spawn()
    drone:Activate()

    if not IsValid(drone) then return nil end

    drone.GeminiBotOwner = ply
    InstallRoleModules(drone, role)
    GeminiBots.Drones:SyncEngineHealth(drone)
    return drone
end

-- Сервис одного дрона: движковое HP всегда, топливо и патроны — по тогглу
-- (pcall: поля не у всех дронов)
local function MaintainDrone(drone)
    GeminiBots.Drones:SyncEngineHealth(drone)

    local cfg = GeminiBots.Config
    if not (cfg and cfg.Drones and cfg.Drones.Maintain) then return end

    pcall(function()
        if drone.ShouldConsumeFuel
            and drone.MaxFuel and drone.GetFuel
            and drone:GetFuel() < drone.MaxFuel * 0.6 then
            drone:SetFuel(drone.MaxFuel)
        end
    end)

    pcall(function()
        for _, wep in pairs(drone.ValidWeapons or {}) do
            if IsValid(wep) then
                if wep.SetPrimaryAmmo and (wep.PrimaryAmmoMax or 0) > 0
                    and (wep.PrimaryAmmo or 0) < wep.PrimaryAmmoMax * 0.4 then
                    wep:SetPrimaryAmmo(wep.PrimaryAmmoMax)
                end
                if wep.SetSecondaryAmmo and (wep.SecondaryAmmoMax or 0) > 0
                    and (wep.SecondaryAmmo or 0) < wep.SecondaryAmmoMax * 0.4 then
                    wep:SetSecondaryAmmo(wep.SecondaryAmmoMax)
                end
            end
        end
    end)
end

-- Друзья: все боты и все их дроны не бьют друг друга (dronesrewrite_friends
-- читает сам AI Drones Rewrite). Пересобираем на каждый тик сервиса —
-- список сам подхватывает новых ботов и дронов
local function RefreshFriends()
    local list = {}
    for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
        if IsValid(bot.ply) then list[#list + 1] = bot.ply:EntIndex() end
    end
    for drone in pairs(Managed) do
        if IsValid(drone) then list[#list + 1] = drone:EntIndex() end
    end
    if #list == 0 then return end

    for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
        if IsValid(bot.ply) then bot.ply.dronesrewrite_friends = list end
    end
end

-- Развертывание своего дрона: бот останавливается и «настраивает» железо
local function StartDeploy(bot)
    local cfg = GeminiBots.Config
    local role

    if cfg and cfg.Drones and cfg.Drones.RoleTypes then
        role = DetectBotRole(bot)
    else
        -- Типы выключены: случайная роль из тех, чьи пулы живы на карте
        local pool = {}
        for r in pairs(ROLE_CLASSES) do
            if ResolveClass(r) then pool[#pool + 1] = r end
        end
        if #pool == 0 then return false end
        role = pool[math.random(#pool)]
    end

    local class = ResolveClass(role)
    if not class then return false end

    GeminiBots.FSM:SetState(bot, "idle")
    local dep = {
        deadline = CurTime() + DEPLOY_TIME,
        class = class,
        role = role,
    }
    bot.GeminiDroneDeploy = dep
    bot.ply:EmitSound("npc/turret_floor/deploy.wav", 70, 115)

    timer.Simple(DEPLOY_TIME, function()
        if bot.GeminiDroneDeploy ~= dep then return end
        bot.GeminiDroneDeploy = nil
        if not CanAct(bot) or CountManaged() >= GeminiBots.Config.Drones.Max then return end

        local drone = SpawnDroneForBot(bot, dep.class, dep.role)
        if IsValid(drone) then
            Managed[drone] = bot.ply
            bot.GeminiDroneEnt = drone
            RefreshFriends()
            GeminiBots.NextDroneAssign = CurTime() + ASSIGN_COOLDOWN
            GeminiBots:Debug("Бот развернул дрона %s (роль: %s)", dep.class, dep.role)
        end
    end)

    return true
end

-- Угон: бот подходит и «взламывает» чужой дрон, тот меняет владельца
local function StartSteal(bot, drone)
    if not CanHack(bot, drone) then return false end
    GeminiBots.Drones:CancelActions(bot)
    GeminiBots.FSM:SetState(bot, "idle")
    local dep = {
        deadline = CurTime() + HACK_TIME,
        steal = drone,
    }
    bot.GeminiDroneDeploy = dep
    bot.ply:EmitSound("ambient/machines/keyboard1_clicks.wav", 70, 90)

    timer.Simple(HACK_TIME, function()
        if bot.GeminiDroneDeploy ~= dep then return end
        bot.GeminiDroneDeploy = nil
        if not CanAct(bot) or not GeminiBots.Config.Drones.Steal then return end

        local drone = dep.steal
        if not CanHack(bot, drone) then return end

        -- Пока шли к дрону, лимит могли исчерпать
        local cfg = GeminiBots.Config
        local max = cfg and cfg.Drones and cfg.Drones.Max or 0
        if CountManaged() >= max then return end

        local role = RoleFromDrone(drone)
        drone:SetupOwner(bot.ply)
        drone.GeminiBotOwner = bot.ply
        InstallRoleModules(drone, role)
        GeminiBots.Drones:SyncEngineHealth(drone)
        Managed[drone] = bot.ply
        bot.GeminiDroneEnt = drone
        RefreshFriends()
        GeminiBots.NextDroneSteal = CurTime() + STEAL_COOLDOWN

        GeminiBots:Debug("Бот угнал дрона %s (роль: %s)", drone:GetClass(), role)
    end)
    return true
end

-- Called after perception: combat interrupts work, peaceful work holds the bot
-- still, and an assigned thief is updated even while new thieves are blocked.
function GeminiBots.Drones:UpdateBot(bot)
    local dep, mission = bot.GeminiDroneDeploy, bot.GeminiDroneSteal
    if not dep and not mission then return false end
    if not CanAct(bot) or ((mission or (dep and dep.steal)) and not GeminiBots.Config.Drones.Steal) then
        self:CancelActions(bot)
        return false
    end
    if dep then
        if dep.steal and not CanHack(bot, dep.steal) then
            self:CancelActions(bot)
            return false
        end
        GeminiBots.Navigator:Stop(bot)
        bot.buttons, bot.upMove = 0, 0
        return true
    end
    local drone = mission.drone
    if CurTime() >= mission.deadline or not self:IsAliveDrone(drone)
        or drone.GeminiBotOwner ~= nil or self:IsBusyDrone(drone) then
        self:CancelActions(bot)
        return false
    end
    if CanHack(bot, drone) then return StartSteal(bot, drone) end
    bot.investigatePos, bot.investigateTime, bot.investigateKind = drone:GetPos(), CurTime(), "drone"
    if bot.state ~= "investigate" then GeminiBots.FSM:SetState(bot, "investigate") end
    return false
end

-- Поиск дрона, который можно угнать, поблизости от бота
local function FindStealTarget(bot)
    local bp = bot.ply:GetPos()
    local best, bestDist = nil, HACK_SEEK_DIST

    for _, dr in ipairs(ents.FindInSphere(bp, HACK_SEEK_DIST)) do
        if dr.IS_DRR
            and dr.GeminiBotOwner == nil -- наш собственный не считается
            and not STEAL_BLACKLIST[dr:GetClass()]
            and not dr:IsDroneDestroyed()
            and not GeminiBots.Drones:IsBusyDrone(dr) then
            local d = bp:Distance(dr:GetPos())
            if d < bestDist then
                best, bestDist = dr, d
            end
        end
    end

    return best, bestDist
end

timer.Create("GeminiBots_Drones_Maintain", MAINTAIN_INTERVAL, 0, function()
    if not DRRReady() then
        -- Аддон дронов пропал (смена карты): сбрасываем реестр
        for drone in pairs(Managed) do Managed[drone] = nil end
        return
    end

    -- Чистим протухшее: дрон уничтожен. Ссылки на ушедших хозяев не трогаем —
    -- ими занимается перепривязка ниже
    for drone, owner in pairs(Managed) do
        if not GeminiBots.Drones:IsAliveDrone(drone) or drone.Owner ~= owner then
            Managed[drone] = nil
            if IsValid(drone) then drone.GeminiBotOwner = nil end
        end
    end

    -- Синхронизируем ботов: у мертвых ссылок дрон уже не наш
    for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
        if bot.GeminiDroneEnt and Managed[bot.GeminiDroneEnt] ~= bot.ply then
            bot.GeminiDroneEnt = nil
        end
    end

    -- Хозяин умер или вышел: переписываем дрона на другого, иначе убираем.
    for drone, owner in pairs(Managed) do
        if not IsValid(owner) or not owner:Alive() or not GeminiBots:GetBot(owner) then
            local newBot
            for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
                if CanAct(bot) and not bot.GeminiDroneDeploy and not bot.GeminiDroneSteal then
                    newBot = bot
                    break
                end
            end

            if newBot then
                drone:SetupOwner(newBot.ply)
                drone.GeminiBotOwner = newBot.ply
                Managed[drone] = newBot.ply
                newBot.GeminiDroneEnt = drone
            else
                SafeRemoveEntity(drone)
                Managed[drone] = nil
            end
            local oldBot = GeminiBots:GetBot(owner)
            if oldBot and oldBot.GeminiDroneEnt == drone then oldBot.GeminiDroneEnt = nil end
        end
    end

    if Enabled() then
        for drone in pairs(Managed) do MaintainDrone(drone) end
    end

    RefreshFriends()
end)

timer.Create("GeminiBots_Drones_Director", 8, 0, function()
    local cfg = GeminiBots.Config
    if not Enabled() then return end

    -- Лимит дронов: и развертывание, и угон учитывают общий максимум
    local count = CountManaged()
    for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
        if bot.GeminiDroneDeploy then count = count + 1 end
    end
    if count >= cfg.Drones.Max then return end

    -- 1) Угон: среди спокойных ботов ищем того, кому есть что угнать
    if cfg.Drones.Steal and CurTime() >= (GeminiBots.NextDroneSteal or 0) then
        -- Один «вор» за раз: путь уже назначен — толпу не собираем
        local thiefGoing = false
        for _, b in pairs(GeminiBots:GetAllBots() or {}) do
            if b.GeminiDroneSteal or (b.GeminiDroneDeploy and b.GeminiDroneDeploy.steal) then
                thiefGoing = true
                break
            end
        end

        if not thiefGoing then
            for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
                if CanAct(bot) and (bot.state == "idle" or bot.state == "wander")
                    and not bot.GeminiDroneDeploy and not bot.GeminiDroneSteal then
                    local drone, dist = FindStealTarget(bot)
                    if drone then
                        if dist <= HACK_RADIUS and StartSteal(bot, drone) then return end
                        if math.Rand(0, 1) <= cfg.Drones.StealChance then
                            bot.GeminiDroneSteal = {drone = drone, deadline = CurTime() + STEAL_TIMEOUT}
                            GeminiBots.Drones:UpdateBot(bot)
                            return
                        end
                    end
                end
            end
        end
    end

    -- 2) Развертывание своего дрона
    if CurTime() < (GeminiBots.NextDroneAssign or 0) then return end

    local candidates = {}
    for _, bot in pairs(GeminiBots:GetAllBots() or {}) do
        if CanAct(bot)
            and (bot.state == "idle" or bot.state == "wander")
            and not bot.GeminiDroneDeploy
            and not bot.GeminiDroneSteal
            and bot.ply:IsOnGround() then
            table.insert(candidates, bot)
        end
    end

    if #candidates == 0 then return end
    if math.Rand(0, 1) > cfg.Drones.Chance then return end

    local pick = candidates[math.random(#candidates)]
    if StartDeploy(pick) then
        GeminiBots.NextDroneAssign = CurTime() + ASSIGN_COOLDOWN
    end
end)

hook.Add("PlayerDeath", "GeminiBots_Drones_Cancel", function(ply)
    local bot = GeminiBots:GetBot(ply)
    if bot then GeminiBots.Drones:CancelActions(bot) end
end)
