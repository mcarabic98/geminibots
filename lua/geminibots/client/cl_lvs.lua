-- Transport policy controls shared by Q-menu and the settings window.
local function L(ru, en, uk, es, pt)
    return GeminiBots.LangStr{ru = ru, en = en, uk = uk, es = es, pt = pt}
end
local function TeamName(team)
    if team == -1 then return L("Общая настройка", "Use global setting", "Загальне налаштування", "Usar ajuste global", "Usar ajuste global") end
    if team == 0 then return L("0 · Нейтральная", "0 · Neutral", "0 · Нейтральна", "0 · Neutral", "0 · Neutra") end
    if team == 3 then return L("3 · Против всех", "3 · Hostile to everyone", "3 · Проти всіх", "3 · Contra todos", "3 · Contra todos") end
    return L("Команда ", "Team ", "Команда ", "Equipo ", "Equipe ") .. team
end
local function PersonalityName(kind)
    local names = {
        balanced = L("Уравновешенный", "Balanced", "Врівноважений", "Equilibrado", "Equilibrado"),
        aggressive = L("Агрессивный", "Aggressive", "Агресивний", "Agresivo", "Agressivo"),
        cautious = L("Осторожный", "Cautious", "Обережний", "Cauteloso", "Cauteloso"),
        defender = L("Защитник", "Defender", "Захисник", "Defensor", "Defensor"),
        kamikaze = L("Камикадзе · таран", "Kamikaze · ramming", "Камікадзе · таран", "Kamikaze · embestida", "Kamikaze · colisão"),
        juggernaut = L("Джаггернаут · команда 3", "Juggernaut · team 3", "Джагернаут · команда 3", "Juggernaut · equipo 3", "Juggernaut · equipe 3"),
        auto = L("Выбрать случайно", "Roll personality", "Обрати випадково", "Elegir al azar", "Escolher aleatoriamente"),
    }
    return names[kind] or kind
end
local function SendPolicy(ply, team, personality)
    if not IsValid(ply) then return end
    net.Start("GeminiBots_LVSBotPolicy")
    net.WriteEntity(ply)
    net.WriteInt(team, 4)
    net.WriteString(personality)
    net.SendToServer()
end

local function StyleMenu(menu, defer)
    local T = GeminiBots.Theme
    if not T or not IsValid(menu) then return end
    menu.Paint = function(_, w, h) T.RBox(0, 0, w, h, T.Corner(), T.Colors.card) end
    menu:SetMaxHeight(math.min(T.SZ(260), ScrH() * 0.5))
    T.StyleScroll(menu)
    local children = {}
    if menu.GetChildren then
        for _, option in ipairs(menu:GetChildren() or {}) do children[#children + 1] = option end
    end
    if menu.GetCanvas and IsValid(menu:GetCanvas()) then
        for _, option in ipairs(menu:GetCanvas():GetChildren() or {}) do children[#children + 1] = option end
    end
    for _, option in ipairs(children) do
        if option.SetTextColor then
            option:SetTextColor(T.Colors.text)
            option:SetFont("GeminiSmall")
            option.UpdateColours = function(self) self:SetTextStyleColor(T.Colors.text) end
            option.Paint = function(self, w, h)
                T.RBox(0, 0, w, h, 3, self:IsHovered() and T.Colors.row or T.Colors.card)
            end
        end
        if option.GetSubMenu and IsValid(option:GetSubMenu()) then StyleMenu(option:GetSubMenu(), false) end
    end
    menu:InvalidateLayout(true)
    if defer ~= false and timer and timer.Simple then
        timer.Simple(0, function()
            if IsValid(menu) then StyleMenu(menu, false) end
        end)
    end
end

function GeminiBots.BuildLVSPolicyControls(panel)
    local globalTeam = panel:Button(L("Общая команда LVS", "Global LVS team", "Загальна команда LVS", "Equipo LVS global", "Equipe LVS global"))
    globalTeam.DoClick = function()
        local menu = DermaMenu()
        for team = 0, 3 do
            local value = team
            menu:AddOption(TeamName(value), function()
                net.Start("GeminiBots_LVSGlobalTeam")
                net.WriteUInt(value, 2)
                net.SendToServer()
            end)
        end
        StyleMenu(menu)
        menu:Open()
    end
    local oldThink = globalTeam.Think
    globalTeam.Think = function(self)
        if oldThink then oldThink(self) end
        local cv = GetConVar("geminibots_lvs_team")
        local label = L("Общая команда LVS: ", "Global LVS team: ", "Загальна команда LVS: ", "Equipo LVS global: ", "Equipe LVS global: ") .. TeamName(cv and cv:GetInt() or 1)
        if panel.GeminiThemed then self.btnLabel = label else self:SetText(label) end
    end
    panel:CheckBox(L("Союзники по команде LVS", "Allies by LVS team", "Союзники за командою LVS", "Aliados por equipo LVS", "Aliados por equipe LVS"), "geminibots_lvs_team_allies")
    panel:CheckBox(L("Садиться к дружественному экипажу", "Join friendly crews", "Приєднуватися до дружнього екіпажу", "Unirse a tripulaciones aliadas", "Entrar em tripulações aliadas"), "geminibots_lvs_join_players")
    panel:Help(L(
        "Приказы в чате: !боты в транспорт / поменяться местами / за мной / охраняй точку. Для посадки наведи прицел на LVS или сядь в него; для охраны укажи точку прицелом. Обмен — с одним союзником в той же машине. Отмена: !боты отмена.",
        "Chat orders: !bots get in / swap seats / follow me / guard this point. Aim at an LVS vehicle or sit in it to board; aim at the point to guard. Swap exchanges seats with one ally in your vehicle. Cancel: !bots dismiss.",
        "Накази в чаті: !боти у транспорт / помінятися місцями / за мною / охороняй точку. Для посадки наведи приціл на LVS або сядь у нього; для охорони вкажи точку прицілом. Обмін — з одним союзником у тому ж транспорті. Скасування: !bots dismiss.",
        "Órdenes de chat: !bots al vehículo / cambiar de asiento / sígueme / defiende este punto. Apunta a un LVS o súbete para embarcar; apunta al punto que defender. El cambio intercambia asientos con un aliado de tu vehículo. Cancelar: !bots dismiss.",
        "Ordens no chat: !bots embarcar / trocar de lugar / me siga / defenda este ponto. Mire em um LVS ou entre nele para embarcar; mire no ponto a defender. A troca é com um aliado no mesmo veículo. Cancelar: !bots dismiss."))
    panel:CheckBox(L("Характеры в транспорте", "Vehicle personalities", "Характери в транспорті", "Personalidades en vehículos", "Personalidades nos veículos"), "geminibots_lvs_personalities")
    panel:NumSlider(L("Шанс редкого характера", "Rare personality chance", "Шанс рідкісного характеру", "Probabilidad de personalidad rara", "Chance de personalidade rara"), "geminibots_lvs_rare_chance", 0, 1, 2)
    local bots = panel:Button(L("Команды и характеры отдельных ботов", "Individual bot teams and personalities", "Команди й характери окремих ботів", "Equipos y personalidades de cada bot", "Equipes e personalidades por bot"))
    bots.DoClick = function()
        local menu = DermaMenu()
        local count = 0
        for _, ply in ipairs(player.GetAll()) do
            if ply:IsBot() then
                count = count + 1
                local botPly = ply
                local kind = botPly:GetNWString("GeminiBots_LVSPersonality", "balanced")
                local team = botPly:GetNWInt("GeminiBots_LVSTeamOverride", -1)
                local actualTeam = botPly.lvsGetAITeam and botPly:lvsGetAITeam() or 1
                local submenu = menu:AddSubMenu(botPly:Nick() .. " · " .. TeamName(actualTeam) .. " · " .. PersonalityName(kind))
                local teams = submenu:AddSubMenu(L("Команда LVS", "LVS team", "Команда LVS", "Equipo LVS", "Equipe LVS"))
                for value = -1, 3 do
                    local choice = value
                    teams:AddOption(TeamName(choice), function() SendPolicy(botPly, choice, "keep") end)
                end
                local characters = submenu:AddSubMenu(L("Характер", "Personality", "Характер", "Personalidad", "Personalidade"))
                for _, id in ipairs({"balanced", "aggressive", "cautious", "defender", "kamikaze", "juggernaut", "auto"}) do
                    local choice = id
                    characters:AddOption(PersonalityName(choice), function() SendPolicy(botPly, team, choice) end)
                end
            end
        end
        if count == 0 then menu:AddOption(L("Нет ботов", "No bots", "Немає ботів", "No hay bots", "Sem bots")):SetEnabled(false) end
        StyleMenu(menu)
        menu:Open()
    end
end

-- Sandbox creates a temporary widget frame; the addon uses its existing window.
list.Set("DesktopWindows", "GeminiBots", {
    title = "GeminiBots", icon = "geminibots/lucide/settings.png", width = 1, height = 1,
    init = function(_, window)
        if IsValid(window) then window:Remove() end
        if IsValid(g_ContextMenu) then g_ContextMenu:Close() end
        GeminiBots.OpenSettings()
    end,
})
