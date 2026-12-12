--[[
    GeminiBots - State: Combat
    Боевое состояние: ведение перестрелки, тактическое маневрирование и преследование.
]]--

local State = {}

function State:Enter(bot)
    GeminiBots.Navigator:Stop(bot)
    bot.stateData.lastCombatUpdate = CurTime()
end

function State:Update(bot, dt)
    local ply = bot.ply
    local cfg = GeminiBots.Config

    -- Murder: безоружный мирный при известном убийце рядом — бежать, а не драться
    if GeminiBots.MurderFleeCheck and GeminiBots.MurderFleeCheck(bot) then return end

    -- 1. Проверка здоровья: если здоровье критически мало, пытаемся отступить.
    -- Кулдаун fleeLockUntil рвет вечную петлю combat->flee->combat при
    -- низком HP (flee не лечит, без кулдауна бот мигает состояниями)
    local fleeThreshold = (cfg and cfg.FleeHealthThreshold) or 0.25
    if (ply:Health() / math.max(1, ply:GetMaxHealth())) <= fleeThreshold
        and CurTime() >= (bot.fleeLockUntil or 0) then
        GeminiBots.FSM:SetState(bot, "flee")
        return
    end

    -- 2. Проверка валидности цели (живость: см. Vision:IsEntAlive —
    -- у дронов DRR движковое Alive() всегда «мертв»)
    local target = bot.target
    if not GeminiBots.Vision:IsEntAlive(target) then
        bot.target = nil
        GeminiBots.FSM:SetState(bot, "idle")
        return
    end

    -- 3. Если цель скрылась из виду, но мы помним ее последнюю позицию:
    -- сначала пробуем прострел (стекло/хрупкое + свежий след), иначе разведка.
    -- Взгляд — на точку потери: иначе бот идет и смотрит в стену
    local hasLOS = GeminiBots.Vision:HasLineOfSight(bot, target)
    local orders = GeminiBots.LVS
    local order = orders and orders.ValidateOrder and orders:ValidateOrder(bot)
    if order and order.kind == "guard" then
        -- Defend the assigned point without chasing enemies across the map.
        if not hasLOS or ply:GetPos():DistToSqr(order.pos) > 350 ^ 2 then
            bot.target = nil
            GeminiBots.FSM:SetState(bot, "ally_order")
            return
        end
        GeminiBots.Combat:Update(bot, dt)
        GeminiBots.Navigator:Stop(bot)
        bot.forwardMove, bot.sideMove = 0, 0
        return
    end
    if not hasLOS and bot.lastKnownTargetPos then
        -- Поисковый взгляд на точку потери — только по горизонтали.
        -- Точка — это НОГИ цели (+45), и когда бот оказывается почти над ней
        -- (спуск вниз, этаж/уступ выше), вектор становится почти вертикальным
        -- и взгляд падал в пол под -89. Оружием целимся только по видимой цели
        local lookPos = bot.lastKnownTargetPos + Vector(0, 0, 45)
        local ld = lookPos - ply:EyePos()
        local lh = math.sqrt(ld.x * ld.x + ld.y * ld.y)
        local lp = math.deg(math.atan2(-ld.z, math.max(lh, 0.0001)))
        local ly = math.deg(math.atan2(ld.y, ld.x))
        bot.desiredViewAngles = Angle(math.Clamp(lp, -20, 20), math.NormalizeAngle(ly), 0)
        bot.viewSrc = "chase"
        if GeminiBots.Combat:TryWallbang(bot, target) then
            return
        end
        local distToLast = ply:GetPos():Distance(bot.lastKnownTargetPos)
        if distToLast > 100 then
            -- Бежим к точке, где враг пропал из виду. Репас не чаще 2 раз
            -- в секунду; три провала подряд — точка недостижима, уходим
            -- проверять дальше по коридору вместо вечной погони
            if CurTime() >= (bot.stateData.nextChaseRepath or 0) then
                bot.stateData.nextChaseRepath = CurTime() + 0.5
                if GeminiBots.Navigator:MoveTo(bot, bot.lastKnownTargetPos) then
                    bot.stateData.chaseFails = 0
                else
                    bot.stateData.chaseFails = (bot.stateData.chaseFails or 0) + 1
                end
            end
            if (bot.stateData.chaseFails or 0) >= 3 then
                bot.stateData.chaseFails = 0
                local chaseDir = (bot.lastKnownTargetPos - ply:GetPos()):GetNormalized()
                bot.investigatePos = bot.lastKnownTargetPos + chaseDir * 400
                bot.investigateTime = CurTime()
                bot.investigateKind = "chase"
                bot.target = nil
                bot.lastKnownTargetPos = nil
                GeminiBots.FSM:SetState(bot, "wander")
                return
            end
            return
        else
            -- На углу: ищем дальше по коридору
            local chaseDir = (bot.lastKnownTargetPos - ply:GetPos()):GetNormalized()
            bot.investigatePos = bot.lastKnownTargetPos + chaseDir * 400
            bot.investigateTime = CurTime()
            bot.investigateKind = "chase"
            bot.target = nil
            bot.lastKnownTargetPos = nil
            GeminiBots.FSM:SetState(bot, "wander")
            return
        end
    end

    -- 4. Передаем управление боевому модулю
    GeminiBots.Combat:Update(bot, dt)
end

function State:Exit(bot)
    GeminiBots.Navigator:Stop(bot)
    bot.forwardMove = 0
    bot.sideMove = 0
    bot.buttons = 0
    bot.stateData = {}
end

GeminiBots.FSM:RegisterState("combat", State)
