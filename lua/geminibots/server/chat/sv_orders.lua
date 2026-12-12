-- Explicit orders from living allies, independent of social chat settings.
local M = GeminiBots.LVS
local aliases = {["за мной"]="follow", follow="follow", ["следуй"]="follow",
    ["стой"]="hold", ["ждать"]="hold", hold="hold", stop="hold",
    ["ко мне"]="come", come="come", ["сюда"]="come",
    ["атакуй"]="attack", attack="attack", ["огонь"]="attack",
    ["свободен"]="dismiss", dismiss="dismiss", ["отмена"]="dismiss"}

-- Accepted in every language regardless of the commander's menu language.
local phrases = {
    ru = {board={"сесть в транспорт", "в транспорт", "по машинам", "садитесь в машину", "садись"},
        swap={"поменяться местами в транспорте", "поменяться местами", "поменяйся со мной", "смени место"},
        follow={"следовать за игроком", "следуй за мной", "идите за мной", "за мной"},
        guard={"охранять точку", "охраняй точку", "защищайте точку", "держать позицию", "стой тут", "стой здесь"}},
    en = {board={"get in the vehicle", "board vehicle", "get in", "mount up", "board"},
        swap={"swap seats", "switch seats", "trade places", "swap with me"},
        follow={"follow the player", "follow me", "stick with me", "follow"},
        guard={"guard this point", "guard the point", "defend this position", "hold this position", "stay here"}},
    uk = {board={"сісти в транспорт", "у транспорт", "по машинах", "сідайте в машину", "сідай"},
        swap={"помінятися місцями в транспорті", "помінятися місцями", "поміняйся зі мною", "зміни місце"},
        follow={"слідувати за гравцем", "йди за мною", "ідіть за мною", "за мною"},
        guard={"охороняти точку", "охороняй точку", "захищайте точку", "тримати позицію", "стій тут"}},
    es = {board={"subir al vehículo", "sube al vehículo", "al vehículo", "suban al coche"},
        swap={"cambiar de asiento", "cambia de asiento", "intercambiar asientos", "cambia conmigo"},
        follow={"seguir al jugador", "sígueme", "seguidme", "ven conmigo"},
        guard={"vigilar este punto", "defiende este punto", "protejan este punto", "mantén la posición", "quédate aquí"}},
    pt = {board={"entrar no veículo", "entre no veículo", "embarcar", "entrem no carro"},
        swap={"trocar de lugar", "troque de lugar", "trocar de assento", "troca comigo"},
        follow={"seguir o jogador", "siga-me", "me siga", "venham comigo"},
        guard={"guardar este ponto", "defenda este ponto", "protejam este ponto", "mantenha a posição", "fique aqui"}},
}
local prefixes = {"боты", "bots", "боти", "robots", "robôs", "robos"}
local replies = {
    ru = {"Приказ приняли союзники: %d", "Подходящих союзников или свободных мест нет. Проверь транспорт, точку и доступ."},
    en = {"Allies accepting the order: %d", "No eligible allies or free seats. Check the vehicle, point and permissions."},
    uk = {"Наказ прийняли союзники: %d", "Немає відповідних союзників або вільних місць. Перевір транспорт, точку й доступ."},
    es = {"Aliados que aceptaron la orden: %d", "No hay aliados disponibles o asientos libres. Revisa el vehículo, el punto y los permisos."},
    pt = {"Aliados que aceitaram a ordem: %d", "Sem aliados disponíveis ou assentos livres. Confira o veículo, o ponto e as permissões."},
}
local function Normalize(text)
    text = GeminiBots.Utf8Lower(text or "")
    -- UTF-8 cases not covered by the original Russian chat normalizer.
    for upper, lower in pairs({["І"]="і", ["Ї"]="ї", ["Є"]="є", ["Ґ"]="ґ",
        ["Á"]="á", ["É"]="é", ["Í"]="í", ["Ó"]="ó", ["Ú"]="ú", ["Ü"]="ü",
        ["Ñ"]="ñ", ["Ã"]="ã", ["Õ"]="õ", ["Â"]="â", ["Ê"]="ê", ["Ô"]="ô", ["Ç"]="ç"}) do
        text = text:gsub(upper, lower)
    end
    return string.Trim((text:gsub("%s+", " "):gsub("[.!?]+$", "")))
end
for _, language in pairs(phrases) do
    for kind, variants in pairs(language) do
        for _, phrase in ipairs(variants) do aliases[Normalize(phrase)] = kind end
    end
end
function M:ParseOrder(text)
    local low = Normalize(text)
    local selected, selectedKind, longest, ambiguous = nil, nil, 0, false
    for _, bot in pairs(GeminiBots:GetAllBots()) do
        if IsValid(bot.ply) then
            local name = Normalize(bot.ply:Nick())
            if name ~= "" and low:sub(1, #name) == name then
                local rest = low:sub(#name + 1)
                local command = rest:match("^%s+(.+)$") or rest:match("^,%s*(.+)$")
                    or rest:match("^:%s*(.+)$")
                local kind = command and aliases[command]
                if kind and #name >= longest then
                    if #name == longest then
                        ambiguous = true
                    else
                        selected, selectedKind, longest, ambiguous = bot, kind, #name, false
                    end
                end
            end
        end
    end
    -- Duplicate nicknames cannot safely identify a single recipient.
    if ambiguous then return nil end
    if selected then return selectedKind, selected end
    for _, prefix in ipairs(prefixes) do
        local command = low:match("^!" .. prefix .. "%s+(.+)$")
            or low:match("^" .. prefix .. ",%s*(.+)$")
        if command then return aliases[command] end
    end
end

function M:AreOrderAllies(bot, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if GeminiBots.MurderActive and GeminiBots.MurderActive() then return false end
    if self:AreAllies(bot, ply) then return true end
    if LVS and GeminiBots.Config.LVS and GeminiBots.Config.LVS.Enabled then return false end
    -- In team gamemodes orders also work without the LVS addon.
    if not (GAMEMODE and GAMEMODE.IsSandboxDerived) and bot.ply:Team() == ply:Team() then
        local id = ply:Team()
        if id ~= 0 and id ~= TEAM_SPECTATOR and id ~= TEAM_UNASSIGNED and id ~= TEAM_CONNECTING then
            return not (GeminiBots.HL2MPActive and GeminiBots.HL2MPActive()
                and GeminiBots.Vision:IsValidTarget(bot, ply))
        end
    end
    return false
end

function M:ValidateOrder(bot)
    local order = bot.allyOrder
    if not order then return nil end
    if not IsValid(order.owner) or not order.owner:Alive() or not self:AreOrderAllies(bot, order.owner)
        or (GeminiBots.Duels and GeminiBots.Duels[bot.ply])
        or CurTime() > order.deadline then bot.allyOrder = nil return nil end
    return order
end
function M:OrderGoal(bot)
    local order = self:ValidateOrder(bot)
    if not order then return nil end
    if order.kind == "follow" or order.kind == "come" then
        local goal = order.owner:GetPos()
        if order.kind == "come" and bot.ply:InVehicle() and bot.ply:GetPos():DistToSqr(goal) < 220 ^ 2 then
            order.kind, order.pos = "hold", bot.ply:GetPos()
        end
        return goal, order
    end
    if order.kind == "hold" then return order.pos, order end
    if order.kind == "guard" then return order.pos, order end
    if order.kind == "board" and self:IsAlive(order.target) then return order.target:GetPos(), order end
    if order.kind == "attack" and IsValid(order.target)
        and GeminiBots.Vision:IsEntAlive(order.target)
        and GeminiBots.Vision:IsValidTarget(bot, order.target)
        and GeminiBots.Vision:CanTargetClass(bot, order.target) then return order.target:GetPos(), order end
    bot.allyOrder = nil
end
local State = {}
function State:Enter(bot) bot.stateData.nextPath = 0 end
function State:Update(bot)
    local goal, order = M:OrderGoal(bot)
    if not goal then GeminiBots.FSM:SetState(bot, "idle") return end
    if order.kind == "board" then
        if not M:OrderBoard(bot, order.target) then
            bot.allyOrder = nil
            GeminiBots.FSM:SetState(bot, "idle")
        end
        return
    end
    if order.kind == "attack" then
        bot.target = order.target
        GeminiBots.FSM:SetState(bot, "combat")
        return
    end
    if bot.ply:GetPos():DistToSqr(goal) < (order.kind == "follow" and 220 or 80) ^ 2 then
        GeminiBots.Navigator:Stop(bot)
        if order.kind == "come" then bot.allyOrder = nil GeminiBots.FSM:SetState(bot, "idle") end
        return
    end
    if CurTime() >= bot.stateData.nextPath then
        bot.stateData.nextPath = CurTime() + 1
        GeminiBots.Navigator:MoveTo(bot, goal, false, {tolerance = 65})
    end
    bot.desiredViewAngles = (goal - bot.ply:EyePos()):Angle()
end
function State:Exit(bot) GeminiBots.Navigator:Stop(bot) end
GeminiBots.FSM:RegisterState("ally_order", State)

hook.Add("PlayerSay", "GeminiBots_AllyOrders", function(ply, text)
    if not IsValid(ply) or ply:IsBot() or not ply:Alive() then return end
    local kind, recipient = M:ParseOrder(text)
    if not kind or CurTime() < (ply.GeminiOrderCooldown or 0) then return end
    if not GeminiBots.Config.Enabled or ply.GeminiSwapPending then return end
    ply.GeminiOrderCooldown = CurTime() + 0.5
    local trace = (kind == "attack" or kind == "guard" or kind == "board" or kind == "swap") and ply:GetEyeTrace()
    local vehicle = kind == "board" and M:BaseOf(ply) or nil
    if kind == "board" and not vehicle then
        local ent = trace.Entity
        for _ = 1, 8 do
            if not IsValid(ent) then break end
            if M:IsVehicle(ent) then vehicle = ent break end
            local base = ent.GetBase and ent:GetBase()
            if M:IsVehicle(base) then vehicle = base break end
            ent = ent:GetParent()
        end
    end
    local count = 0
    for _, bot in pairs(GeminiBots:GetAllBots()) do
        if (not recipient or recipient == bot) and IsValid(bot.ply) and bot.ply:Alive() and M:AreOrderAllies(bot, ply)
            and not (GeminiBots.Duels and GeminiBots.Duels[bot.ply]) then
            if kind == "swap" then
                -- Prefer the ally under the crosshair; otherwise only one crew member swaps.
                local aimed = recipient or (trace and GeminiBots:GetBot(trace.Entity))
                if count == 0 and (not aimed or aimed == bot) and M:OrderSwap(bot, ply) then
                    bot.allyOrder = nil
                    count = 1
                end
            else
                local target = trace and trace.Entity
                if kind == "board" then target = vehicle end
                if kind == "attack" and IsValid(target) and target:IsPlayer() then target = M:BaseOf(target) or target end
                local allowed = kind ~= "attack" or (IsValid(target) and GeminiBots.Vision:IsValidTarget(bot, target)
                    and GeminiBots.Vision:CanTargetClass(bot, target))
                if kind == "guard" then allowed = trace.Hit and not trace.HitSky and trace.HitPos ~= nil end
                if kind == "board" then allowed = M:OrderBoard(bot, target) end
                if allowed then
                    count = count + 1
                    bot.allyOrder = kind ~= "dismiss" and {kind=kind, owner=ply, pos=kind == "guard" and trace.HitPos or bot.ply:GetPos(),
                        target=target, deadline=CurTime()+300} or nil
                    if GeminiBots.Drones then GeminiBots.Drones:CancelActions(bot) end
                    if kind ~= "board" and not bot.ply:InVehicle() and bot.state ~= "evade_vehicle" then
                        bot.target = nil
                        GeminiBots.FSM:SetState(bot, kind == "dismiss" and "idle" or "ally_order")
                    end
                end
            end
        end
    end
    local language = ply.GetInfo and ply:GetInfo("geminibots_menu_lang") or "en"
    if not replies[language] then language = ply.GetInfo and ply:GetInfo("gmod_language") or "en" end
    if language == "pt-br" then language = "pt" end
    local reply = replies[language] or replies.en
    ply:ChatPrint("[GeminiBots] " .. (count > 0 and string.format(reply[1], count) or reply[2]))
end)
