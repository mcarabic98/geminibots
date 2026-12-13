--[[
    GeminiBots - UI Theme (Client)
    Общая темная тема отдельного окна настроек и Арсенала:
    палитра, шрифты (extended = true для кириллицы), конструкторы
    строк-тоглов, слайдеров, кнопок, стилизация скролла и полей ввода.
    Q-меню (spawnmenu) не трогаем — там нативный вид.
]]

GeminiBots = GeminiBots or {}
GeminiBots.Theme = GeminiBots.Theme or {}

local T = GeminiBots.Theme
local RNDX = GeminiBots.RNDX

RNDX.SetLegacyGamma(true)

-- Палитры в стиле HL2: темная по умолчанию, светлая на выбор.
-- Все Paint читают T.Colors вживую, поэтому смена темы мгновенная.
T.Themes = {
    dark = {
        bg       = Color(36, 36, 36),    -- #242424 фон
        card     = Color(46, 46, 46),    -- #2E2E2E панели
        row      = Color(52, 52, 52),    -- #343434 подсветка строк
        header   = Color(42, 42, 42),    -- #2A2A2A шапка
        accent   = Color(227, 155, 45),  -- #E39B2D HL2-оранжевый
        accentDk = Color(159, 108, 31),  -- 0.7 акцента
        green    = Color(103, 163, 98),
        red      = Color(196, 74, 62),
        text     = Color(228, 228, 228), -- #E4E4E4
        muted    = Color(150, 150, 150), -- #969696
        input    = Color(32, 32, 32),
        border   = Color(58, 58, 58),    -- тонкие разделители
    },
    light = {
        bg       = Color(222, 222, 222),
        card     = Color(240, 240, 240),
        row      = Color(232, 232, 232),
        header   = Color(212, 212, 212),
        accent   = Color(227, 155, 45),
        accentDk = Color(176, 120, 35),
        green    = Color(92, 152, 88),
        red      = Color(180, 58, 48),
        text     = Color(36, 36, 36),
        muted    = Color(120, 120, 120),
        input    = Color(228, 228, 228),
        border   = Color(190, 190, 190),
    },
}

T.Colors = {}
for k, v in pairs(T.Themes.dark) do T.Colors[k] = v end

CreateClientConVar("geminibots_menu_theme", "dark", true, false,
    "Тема меню GeminiBots: dark / light")
CreateClientConVar("geminibots_menu_fade", "1", true, false,
    "Анимации открытия/закрытия окон GeminiBots (1 = Вкл, 0 = Выкл)")
CreateClientConVar("geminibots_menu_blur", "0", true, false,
    "Блюр фона под окнами GeminiBots: число проходов 0-3 (0 = Выкл)")
CreateClientConVar("geminibots_menu_accent", "E39B2D", true, false,
    "Акцентный цвет меню GeminiBots (hex без #, напр. E39B2D)")
CreateClientConVar("geminibots_menu_corner", "8", true, false,
    "Радиус скругления меню GeminiBots (0-16)")
CreateClientConVar("geminibots_menu_scale", "1.0", true, false,
    "Масштаб интерфейса меню GeminiBots (0.85-1.15)")
CreateClientConVar("geminibots_menu_sounds", "1", true, false,
    "Звуки кликов в меню GeminiBots (1 = Вкл, 0 = Выкл)")
CreateClientConVar("geminibots_menu_font", "Roboto", true, false,
    "Шрифт меню GeminiBots: Roboto / Segoe UI / Tahoma / Verdana / Arial")
CreateClientConVar("geminibots_menu_tab", "main", true, false,
    "Последняя открытая вкладка меню GeminiBots")
CreateClientConVar("geminibots_menu_particles", "stars", true, false,
    "Частицы на фоне меню GeminiBots: off/stars/snow/rain/embers")
CreateClientConVar("geminibots_menu_particles_accent", "1", true, false,
    "Частицы в цвете акцента меню (1 = Вкл, 0 = белые)")
CreateClientConVar("geminibots_menu_lang", "auto", true, false,
    "Язык меню GeminiBots: auto/ru/uk/es/pt-br/en (auto = как в GMod)")
CreateClientConVar("geminibots_menu_logo", "0", true, false,
    "Лого GeminiBots в шапке: силуэт пользователя Lucide")

-- Описания клиентских конваров для тултипов
GeminiBots.ConVarDescs = GeminiBots.ConVarDescs or {}
GeminiBots.ConVarDescs["geminibots_menu_theme"] = "Тема меню GeminiBots: dark / light"
GeminiBots.ConVarDescs["geminibots_menu_fade"] = "Анимации открытия/закрытия окон GeminiBots (вкл/выкл)"
GeminiBots.ConVarDescs["geminibots_menu_blur"] = "Размытие фона под окнами GeminiBots: уровень 0-3 (0 = Выкл)"
GeminiBots.ConVarDescs["geminibots_menu_accent"] = "Акцентный цвет меню GeminiBots (hex без #, напр. E39B2D)"
GeminiBots.ConVarDescs["geminibots_menu_corner"] = "Радиус скругления меню GeminiBots (0-16)"
GeminiBots.ConVarDescs["geminibots_menu_scale"] = "Масштаб интерфейса меню GeminiBots (85-115%)"
GeminiBots.ConVarDescs["geminibots_menu_sounds"] = "Звуки кликов в меню GeminiBots (вкл/выкл)"
GeminiBots.ConVarDescs["geminibots_menu_particles"] = "Частицы на фоне меню GeminiBots: выкл/созвездие/снег/дождь/искры"
GeminiBots.ConVarDescs["geminibots_menu_particles_accent"] = "Частицы в цвете акцента (выкл = белые)"
GeminiBots.ConVarDescs["geminibots_menu_lang"] = "Язык меню: авто (как в GMod) / русский / українська / español / português / english"
GeminiBots.ConVarDescs["geminibots_menu_logo"] = "Лого в шапке меню: силуэт пользователя Lucide"
GeminiBots.ConVarDescs["geminibots_menu_font"] = "Шрифт меню GeminiBots (Roboto и похожие)"

-- Масштаб и скругление (читаются вживую каждым Paint)
function T.Scale()
    local cv = GetConVar("geminibots_menu_scale")
    local v = cv and cv:GetFloat() or 1.0
    return math.Clamp(v, 0.85, 1.15)
end

function T.SZ(n)
    return math.max(1, math.Round(n * T.Scale()))
end

function T.Corner()
    local cv = GetConVar("geminibots_menu_corner")
    local v = cv and cv:GetInt() or 8
    return math.Clamp(v, 0, 16)
end

-- Шрифты с нормальным кириллическим хинтингом, похожие на Roboto
T.FontFaces = { "Roboto", "Segoe UI", "Tahoma", "Verdana", "Arial" }

function T.FontFace()
    local cv = GetConVar("geminibots_menu_font")
    local v = cv and cv:GetString() or "Roboto"
    for _, f in ipairs(T.FontFaces) do
        if v == f then return v end
    end
    return "Roboto"
end

-- Рисуем текст по буквам с ровным шагом: движок трекинга не умеет,
-- а Roboto Bold в мелком кегле слипает пары букв
function T.DrawSpaced(text, font, x, y, color, ax, ay, track)
    track = track or 1
    text = tostring(text or "")
    if text == "" then return 0 end
    if not utf8 or not utf8.codes then
        draw.SimpleText(text, font, x, y, color, ax, ay)
        return 0
    end
    surface.SetFont(font)
    local chars, widths, total = {}, {}, 0
    for _, code in utf8.codes(text) do
        local ch = utf8.char(code)
        chars[#chars + 1] = ch
        local w = surface.GetTextSize(ch)
        widths[#widths + 1] = w
        total = total + w
    end
    total = total + track * (#chars - 1)
    local sx = x
    if ax == TEXT_ALIGN_CENTER then
        sx = x - total / 2
    elseif ax == TEXT_ALIGN_RIGHT then
        sx = x - total
    end
    for i, ch in ipairs(chars) do
        draw.SimpleText(ch, font, sx, y, color, TEXT_ALIGN_LEFT, ay)
        sx = sx + widths[i] + track
    end
    return total
end

-- Подпись с ровными отступами (замена DLabel там, где текст наш)
function T.SpacedLabel(parent, tall)
    local l = vgui.Create("DPanel", parent)
    l:Dock(TOP)
    l:SetTall(tall or T.SZ(20))
    l.Paint = function(self, w, h)
        local ax = self.GeminiAX or TEXT_ALIGN_CENTER
        local px = w / 2
        if ax == TEXT_ALIGN_LEFT then px = self.GeminiX or 0 end
        if ax == TEXT_ALIGN_RIGHT then px = w - (self.GeminiX or 0) end
        T.DrawSpaced(self.GeminiText or "", self.GeminiFont or "GeminiText",
            px, h / 2, self.GeminiColor or T.Colors.text, ax, TEXT_ALIGN_CENTER, 1)
    end
    return l
end
-- Шрифты пересоздаются тем же именем (движок позволяет) при смене масштаба.
-- Семейство берет из выбора (по умолчанию Roboto)
function T.BuildFonts()
    local face = T.FontFace()
    local s = T.Scale()
    surface.CreateFont("GeminiTitle", { font = face, size = math.Round(24 * s), weight = 700, extended = true, antialias = true })
    surface.CreateFont("GeminiHeader", { font = face, size = math.Round(19 * s), weight = 700, extended = true, antialias = true })
    surface.CreateFont("GeminiText", { font = face, size = math.Round(17 * s), weight = 500, extended = true, antialias = true })
    surface.CreateFont("GeminiSmall", { font = face, size = math.Round(15 * s), weight = 500, extended = true, antialias = true })
    surface.CreateFont("GeminiLogo", { font = face, size = math.Round(15 * s), weight = 800, extended = true, antialias = true })
end

T.BuildFonts()

-- Акцент из hex ("E39B2D" или "#E39B2D")
function T.ApplyAccent(hex, quiet)
    hex = tostring(hex or ""):upper():gsub("#", "")
    if not string.match(hex, "^%x%x%x%x%x%x$") then
        if not quiet then print("[GeminiBots] Плохой hex акцента: " .. tostring(hex)) end
        return false
    end
    local n = tonumber(hex, 16)
    local r = math.floor(n / 65536) % 256
    local g = math.floor(n / 256) % 256
    local b = n % 256
    T.Colors.accent = Color(r, g, b)
    T.Colors.accentDk = Color(math.Round(r * 0.7), math.Round(g * 0.7), math.Round(b * 0.7))
    return true
end

function T.CurrentAccent()
    local cv = GetConVar("geminibots_menu_accent")
    return (cv and cv:GetString()) or "E39B2D"
end

-- Готовые пресеты оформления: акцент + углы + блюр (HL2-тона)
T.Presets = {
    hl2     = { accent = "E39B2D", corner = "4", blur = "0" },
    minimal = { accent = "8A9BA8", corner = "2", blur = "0" },
    amber   = { accent = "F0C24B", corner = "8", blur = "1" },
}

function T.ApplyPreset(id)
    local p = T.Presets[id]
    if not p then return end
    T.WriteConVar("geminibots_menu_accent", p.accent)
    T.WriteConVar("geminibots_menu_corner", p.corner)
    T.WriteConVar("geminibots_menu_blur", p.blur)
    T.ApplyAccent(p.accent, true)
    if GeminiBots.RefreshOpenWindows then
        GeminiBots.RefreshOpenWindows()
    end
end

function T.ApplyTheme(name)
    local pal = T.Themes[name] or T.Themes.dark
    for k, v in pairs(pal) do T.Colors[k] = v end
    -- Акцент поверх палитры (кастомный цвет живет отдельно от темы)
    T.ApplyAccent(T.CurrentAccent(), true)
end

function T.CurrentTheme()
    local cv = GetConVar("geminibots_menu_theme")
    local v = cv and cv:GetString() or "dark"
    if v ~= "light" and v ~= "dark" then v = "dark" end
    return v
end

T.ApplyTheme(T.CurrentTheme())

cvars.AddChangeCallback("geminibots_menu_theme", function(_, _, newVal)
    T.ApplyTheme(newVal)
    -- Пересобрать открытые окна, чтобы обновить статичные цвета подписей
    if GeminiBots.RefreshOpenWindows then
        GeminiBots.RefreshOpenWindows()
    end
end)

cvars.AddChangeCallback("geminibots_menu_accent", function(_, _, newVal)
    if T.ApplyAccent(newVal, true) and GeminiBots.RefreshOpenWindows then
        GeminiBots.RefreshOpenWindows()
    end
end)

local function RefreshLayout()
    T.BuildFonts()
    -- Слайдер масштаба не удаляем из-под курсора во время перетаскивания.
    timer.Create("GeminiBots_MenuRelayout", 0.05, 0, function()
        if input.IsMouseDown(MOUSE_LEFT) then return end
        timer.Remove("GeminiBots_MenuRelayout")
        if GeminiBots.RefreshOpenWindows then
            GeminiBots.RefreshOpenWindows(true)
        end
        local ask = GeminiBots.AskFrame
        if IsValid(ask) and ask.Relayout then ask:Relayout() end
    end)
end

cvars.AddChangeCallback("geminibots_menu_scale", RefreshLayout, "GeminiBots_MenuScale")
cvars.AddChangeCallback("geminibots_menu_font", RefreshLayout, "GeminiBots_MenuFont")

-- Запись конвара с учетом репликации: серверные только через сервер,
-- клиентские напрямую (иначе "Unknown command" и тишина)
function T.WriteConVar(name, strVal)
    local cv = GetConVar(name)
    if not cv then return end
    if cv:IsFlagSet(FCVAR_REPLICATED) then
        RunConsoleCommand(name, tostring(strVal))
    else
        cv:SetString(tostring(strVal))
    end
end

function T.ClickSound()
    local cv = GetConVar("geminibots_menu_sounds")
    if cv and not cv:GetBool() then return end
    surface.PlaySound("garrysmod/ui_click.wav")
end

-- Общая отрисовка RNDX; вызовы темы сохраняют прежний порядок аргументов.
function T.RBox(x, y, w, h, r, color)
    if w <= 0 or h <= 0 then return end
    r = math.Clamp(r or 0, 0, math.min(w, h) / 2)
    RNDX.Rect(x, y, w, h):Rad(r):Color(color):Draw()
end

function T.RBoxEx(r, x, y, w, h, color, tl, tr, bl, br)
    if w <= 0 or h <= 0 then return end
    r = math.Clamp(r or 0, 0, math.min(w, h) / 2)
    RNDX.Rect(x, y, w, h)
        :Radii(tl ~= false and r or 0, tr ~= false and r or 0,
            bl ~= false and r or 0, br ~= false and r or 0)
        :Color(color):Draw()
end

-- Режимы частиц фона меню
T.ParticleModes = { "off", "stars", "snow", "rain", "embers" }

function T.ParticleMode()
    local cv = GetConVar("geminibots_menu_particles")
    local v = cv and string.lower(cv:GetString() or "") or "stars"
    if v == "1" or v == "true" then v = "stars" end
    if v == "0" or v == "false" or v == "" then v = "off" end
    for _, m in ipairs(T.ParticleModes) do
        if v == m then return v end
    end
    return "off"
end

function T.ParticleModeName(mode)
    local names = GeminiBots.LangStr{
        ru = { off = "Выкл", stars = "Созвездие", snow = "Снег", rain = "Дождь", embers = "Искры" },
        uk = { off = "Викл", stars = "Зорі", snow = "Сніг", rain = "Дощ", embers = "Іскри" },
        es = { off = "No", stars = "Estrellas", snow = "Nieve", rain = "Lluvia", embers = "Chispas" },
        pt = { off = "Desligado", stars = "Estrelas", snow = "Neve", rain = "Chuva", embers = "Faíscas" },
        en = { off = "Off", stars = "Stars", snow = "Snow", rain = "Rain", embers = "Embers" },
    }
    return names[mode] or mode
end

-- Цвет частиц: акцент (вкл) либо цвет текста темы (выкл).
-- Текст темный на светлой теме и светлый на темной — баг
-- "белые частицы на светлой теме" закрыт структурно
function T.ParticleColor()
    local cv = GetConVar("geminibots_menu_particles_accent")
    if cv and cv:GetBool() then return T.Colors.accent end
    return T.Colors.text
end

-- Смешать два цвета (для ховера: заливка меняет цвет целиком,
-- без полупрозрачных оверлеев и их швов)
function T.Mix(a, b, t)
    t = math.Clamp(t or 0, 0, 1)
    return Color(
        math.Round(Lerp(t, a.r, b.r)),
        math.Round(Lerp(t, a.g, b.g)),
        math.Round(Lerp(t, a.b, b.b)),
        math.Round(Lerp(t, a.a or 255, b.a or 255)))
end

-- Выбираем читаемый цвет надписей для любого пользовательского акцента.
local contrastDark, contrastLight = Color(24, 24, 24), Color(255, 255, 255)
local function LinearChannel(v)
    v = v / 255
    if v <= 0.04045 then return v / 12.92 end
    return ((v + 0.055) / 1.055) ^ 2.4
end

function T.ContrastColor(bg)
    local luminance = 0.2126 * LinearChannel(bg.r)
        + 0.7152 * LinearChannel(bg.g) + 0.0722 * LinearChannel(bg.b)
    local darkContrast = (luminance + 0.05) / (LinearChannel(24) + 0.05)
    local lightContrast = 1.05 / (luminance + 0.05)
    return darkContrast >= lightContrast and contrastDark or contrastLight
end

--------------------------------------------------------------------------------
-- Тематические тултипы: темная плашка с акцентной рамкой вместо
-- желтого бокса движка. Показ с задержкой 0.5 сек у курсора.
--------------------------------------------------------------------------------
T.TipPanels = T.TipPanels or {}

function T.Tooltip(panel, text)
    if not IsValid(panel) or not text or text == "" then return end
    panel.GeminiTipText = text
    T.TipPanels[panel] = true
end

local TipFrame = nil
local TipFor, TipSince = nil, 0
local TipMX, TipMY = nil, nil

-- Считаем строки сами: движковый замер высоты врет на первом показе
local function TipLineCount(txt)
    local total = 0
    for _, para in ipairs(string.Split(txt or "", "\n")) do
        local cur, lines = 0, 1
        for word in string.gmatch(para, "%S+") do
            local ok, wl = pcall(utf8.len, word)
            if not ok or not wl then wl = math.ceil(#word / 2) end
            if cur == 0 then
                cur = wl
            elseif cur + 1 + wl > 48 then
                lines = lines + 1
                cur = wl
            else
                cur = cur + 1 + wl
            end
        end
        total = total + lines
    end
    return math.Clamp(total, 1, 6)
end

local function RefreshTipText(tip, txt)
    tip.GeminiText = txt
    local lbl = tip.GeminiLabel
    lbl:SetText(txt)
    -- Строка мелкого шрифта с запасом сверху/снизу, иначе режет
    local h = TipLineCount(txt) * 20
    lbl:SetSize(260, h)
    lbl:SetPos(10, 9)
    tip:SetSize(280, h + 18)
end

local function GetTipFrame()
    if IsValid(TipFrame) then return TipFrame end
    TipFrame = vgui.Create("DPanel")
    TipFrame:SetSize(280, 30)
    TipFrame:SetMouseInputEnabled(false)
    TipFrame:SetKeyboardInputEnabled(false)
    TipFrame:SetVisible(false)
    TipFrame.Paint = function(self, w, h)
        local c = T.Corner()
        T.RBox(0, 0, w, h, c, T.Colors.accent)
        T.RBox(1, 1, w - 2, h - 2, math.max(0, c - 1), T.Colors.card)
    end
    local lbl = vgui.Create("DLabel", TipFrame)
    lbl:SetPos(10, 9)
    lbl:SetSize(260, 20)
    lbl:SetFont("GeminiSmall")
    lbl:SetTextColor(T.Colors.text)
    lbl:SetWrap(true)
    TipFrame.GeminiLabel = lbl
    return TipFrame
end

hook.Add("Think", "GeminiBots_TipThink", function()
    local tip = GetTipFrame()
    if not IsValid(tip) then return end
    -- Цвет текста вживую: фрейм переживает смену темы, SetTextColor
    -- один раз скопировал бы старое (белое на светлой и не видно)
    if IsValid(tip.GeminiLabel) then
        tip.GeminiLabel:SetTextColor(T.Colors.text)
    end
    local mx, my = gui.MouseX(), gui.MouseY()
    -- Курсор заметно дернулся: прячем и ждем заново, старость не показываем.
    -- Мелкое дрожание руки (пара пикселей) игнорим, иначе не покажется никогда
    if TipMX == nil or math.abs(mx - TipMX) > 6 or math.abs(my - TipMY) > 6 then
        TipMX, TipMY = mx, my
        TipSince = CurTime()
        tip:SetVisible(false)
        TipFor = nil
    end
    -- Видимость по всей цепочке родителей: IsVisible сам по себе
    -- скрытые вкладки не отсекает, и тултип брался с них
    local function ChainVisible(p)
        local cur = p
        while IsValid(cur) do
            if not cur:IsVisible() then return false end
            cur = cur:GetParent()
        end
        return true
    end
    -- Чистим мертвые панели, ищем панель под курсором
    local found = nil
    for p in pairs(T.TipPanels) do
        if not IsValid(p) then
            T.TipPanels[p] = nil
        elseif ChainVisible(p) then
            local lx, ly = p:ScreenToLocal(mx, my)
            if lx >= 0 and ly >= 0 and lx <= p:GetWide() and ly <= p:GetTall() then
                found = p
                break
            end
        end
    end
    if found ~= TipFor then
        TipFor = found
        TipSince = CurTime()
        tip:SetVisible(false)
    end
    if not found then return end
    if CurTime() - TipSince < 0.5 then return end
    local txt = found.GeminiTipText or ""
    if found.GeminiLocked then
        txt = GeminiBots.LangStr{ru="Доступно только администратору.", uk="Доступно лише адміністратору.",
            es="Solo disponible para administradores.", pt="Disponível apenas para administradores.",
            en="Available to administrators only."} .. " " .. txt
    end
    if string.Trim(txt) == "" then return end
    local fresh = (not tip:IsVisible()) or (tip.GeminiText ~= txt)
    if tip.GeminiText ~= txt then
        RefreshTipText(tip, txt)
    end
    -- Появление fade'ом как у меню (если анимации не выключены)
    if fresh then
        local fadeCv = GetConVar("geminibots_menu_fade")
        if not fadeCv or fadeCv:GetBool() then
            tip:SetAlpha(0)
            tip:AlphaTo(255, 0.12, 0)
        else
            tip:SetAlpha(255)
        end
    end
    tip:SetPos(math.min(mx + 16, ScrW() - 290), math.min(my + 18, ScrH() - tip:GetTall() - 10))
    -- Не закрываем строку, на которую наведены: уезжаем под нее
    if IsValid(found) then
        local fx, fy = found:LocalToScreen(0, found:GetTall())
        tip:SetPos(math.Clamp(fx, 0, ScrW() - 290), math.min(fy + 6, ScrH() - tip:GetTall() - 10))
    end
    tip:MoveToFront()
    tip:SetVisible(true)
end)

-- Скругленная карточка-фон
function T.PaintCard(_, w, h)
    T.RBox(0, 0, w, h, T.Corner(), T.Colors.card)
end

-- Слайдеры-шансы: показываем процентами, храним дробью
T.PctConVars = {
    ["geminibots_lvs_rare_chance"] = true,
    ["geminibots_menu_scale"] = true,
    ["geminibots_chat_kill_chance"] = true,
    ["geminibots_chat_death_chance"] = true,
    ["geminibots_chat_comeback_chance"] = true,
    ["geminibots_chat_taunt_chance"] = true,
    ["geminibots_aim_headshot_chance"] = true,
    ["geminibots_bhop_chance"] = true,
    ["geminibots_swcs_decoy_chance"] = true,
}

-- Английские описания для тултипов в EN-режиме
GeminiBots.ConVarDescsEN = {
    ["geminibots_lvs_enabled"] = "Bots operate unoccupied LVS vehicles",
    ["geminibots_lvs_repair"] = "Repair stopped LVS vehicles using the repair torch",
    ["geminibots_lvs_radius"] = "Search radius for unoccupied vehicles (200-5000 Source units)",
    ["geminibots_lvs_max"] = "Maximum drivers, including bots approaching vehicles (0-16; 0 prevents new drivers)",
    ["geminibots_lvs_speed"] = "Target speed in Source units per second; reduced near obstacles and on turns",
    ["geminibots_lvs_attack"] = "Allow attacking hostile occupied or AI-controlled LVS vehicles",
    ["geminibots_enabled"] = "Enable GeminiBots bot AI (on/off)",
    ["geminibots_custom_names"] = "Unique custom nicknames for bots (on/off)",
    ["geminibots_preserve_bots"] = "Restore bots on map change (on/off)",
    ["geminibots_debug"] = "Bot debug output in console (on/off)",
    ["geminibots_debug_draw"] = "World debug drawing, grenade trajectories and paths (on/off)",
    ["geminibots_appearance_enabled"] = "Random bot appearance on spawn (on/off)",
    ["geminibots_appearance_model"] = "Random player models (on/off)",
    ["geminibots_appearance_skin"] = "Random model skins (on/off)",
    ["geminibots_appearance_bodygroups"] = "Random bodygroups (on/off)",
    ["geminibots_appearance_color"] = "Random player color (on/off)",
    ["geminibots_appearance_respawn"] = "Change appearance on every respawn (on/off)",
    ["geminibots_loadout_enabled"] = "Random weapons on spawn (on/off)",
    ["geminibots_loadout_min"] = "Min weapons given (1-5)",
    ["geminibots_loadout_max"] = "Max weapons given (1-5)",
    ["geminibots_loadout_ammo"] = "Reserve ammo per weapon",
    ["geminibots_loadout_strip"] = "Strip default weapons before giving out (on/off)",
    ["geminibots_chat_enabled"] = "Let bots write in chat (on/off)",
    ["geminibots_chat_smart_context"] = "Smart phrase context with K/D and streaks (on/off)",
    ["geminibots_chat_kill_chance"] = "Chat message chance after a kill (0-100%)",
    ["geminibots_chat_death_chance"] = "Chat message chance after own death (0-100%)",
    ["geminibots_chat_comeback_chance"] = "Bot comeback chance on accusation (0-100%)",
    ["geminibots_chat_taunt_chance"] = "Combat taunt chance, aim and hiding (0-100%)",
    ["geminibots_file_log"] = "Verbose log to data/geminibots/logs/debug.log (on/off)",
    ["geminibots_vision_fov"] = "Bot field of view, degrees (30-180)",
    ["geminibots_vision_range"] = "Max enemy detection distance, units",
    ["geminibots_hearing_range"] = "Footstep hearing distance through walls, units",
    ["geminibots_gun_hearing_range"] = "Gunshot hearing distance, units",
    ["geminibots_memory_duration"] = "How long a bot remembers a target behind cover, sec",
    ["geminibots_target_mode"] = "Target mode: both / pve / players / npcs",
    ["geminibots_reaction_min"] = "Min reaction delay before firing, sec",
    ["geminibots_reaction_max"] = "Max reaction delay before firing, sec",
    ["geminibots_aim_speed"] = "Aim turn speed, degrees per second",
    ["geminibots_aim_smoothing"] = "Aim smoothing factor (0.05-1.0)",
    ["geminibots_aim_prediction"] = "Lead moving targets when firing (on/off)",
    ["geminibots_aim_spread"] = "Bot aim error, degrees (0.0-5.0)",
    ["geminibots_aim_headshot_chance"] = "Chance to aim for the head (0-100%)",
    ["geminibots_combat_min_dist"] = "Min combat distance before falling back, units",
    ["geminibots_combat_max_dist"] = "Max combat distance before closing in, units",
    ["geminibots_flee_health"] = "Health fraction to retreat at (0.0-0.8)",
    ["geminibots_wallbang"] = "Shoot through glass/breakables on a fresh trail (on/off)",
    ["geminibots_c4_enabled"] = "Bots plant and defuse SWCS C4 (on/off)",
    ["geminibots_drones_enabled"] = "Bots deploy and hijack Drones Rewrite drones (on/off)",
    ["geminibots_drones_max"] = "Max drones controlled by bots at once (0-10)",
    ["geminibots_drones_chance"] = "Chance to deploy a drone per director tick (0.0-1.0)",
    ["geminibots_drones_steal"] = "Allow bots to steal foreign drones (on/off)",
    ["geminibots_drones_steal_chance"] = "Steal chance when a suitable drone is nearby (0.0-1.0)",
    ["geminibots_drones_attack_busy"] = "Attack busy foreign drones: piloted or AI fighting; free ones get stolen instead (on/off)",
    ["geminibots_drones_maintain"] = "Bot drones upkeep: fuel and ammo refills (on/off)",
    ["geminibots_drones_role_types"] = "Pick drone type by bot role, off = random (on/off)",
    ["geminibots_swcs_decoy_chance"] = "Chance to check an SWCS decoy sound (0-100%)",
    ["geminibots_swcs_fire_avoid"] = "Back away from SWCS molotov fire (on/off)",
    ["geminibots_swcs_fire_radius"] = "SWCS fire reaction distance, units",
    ["geminibots_bhop_enabled"] = "Bunny-hop while moving (on/off)",
    ["geminibots_bhop_chance"] = "Hop chance per landing (0-100%)",
    ["geminibots_menu_theme"] = "GeminiBots menu theme: dark / light",
    ["geminibots_menu_fade"] = "GeminiBots window open/close animations (on/off)",
    ["geminibots_menu_blur"] = "Background blur under GeminiBots windows: level 0-3 (0 = Off)",
    ["geminibots_menu_accent"] = "GeminiBots menu accent color (hex without #, e.g. E39B2D)",
    ["geminibots_menu_corner"] = "GeminiBots menu corner radius (0-16)",
    ["geminibots_menu_scale"] = "GeminiBots menu UI scale (85-115%)",
    ["geminibots_menu_sounds"] = "Click sounds in GeminiBots menu (on/off)",
    ["geminibots_menu_particles"] = "Menu background particles: off/stars/snow/rain/embers",
    ["geminibots_menu_particles_accent"] = "Particles in accent color (off = white)",
    ["geminibots_menu_lang"] = "Menu language: auto (same as GMod) / Russian / Ukrainian / Spanish / Brazilian Portuguese / English",
    ["geminibots_menu_font"] = "GeminiBots menu font (Roboto and lookalikes)",
}

-- Украинские описания для тултипов
GeminiBots.ConVarDescsUK = {
    ["geminibots_enabled"] = "Увімкнути ІІ ботів GeminiBots (вкл/викл)",
    ["geminibots_custom_names"] = "Унікальні кастомні ніки ботів (вкл/викл)",
    ["geminibots_preserve_bots"] = "Відновлювати ботів при зміні карти (вкл/викл)",
    ["geminibots_debug"] = "Вивід налагодження ботів у консоль (вкл/викл)",
    ["geminibots_debug_draw"] = "Візуалізація налагодження у світі: траєкторії та шляхи (вкл/викл)",
    ["geminibots_appearance_enabled"] = "Випадкова зовнішність ботів при спавні (вкл/викл)",
    ["geminibots_appearance_model"] = "Випадкові моделі гравців (вкл/викл)",
    ["geminibots_appearance_skin"] = "Випадкові скіни моделей (вкл/викл)",
    ["geminibots_appearance_bodygroups"] = "Випадкові бодігрупи (вкл/викл)",
    ["geminibots_appearance_color"] = "Випадковий колір гравця (вкл/викл)",
    ["geminibots_appearance_respawn"] = "Змінювати зовнішність при кожному відродженні (вкл/викл)",
    ["geminibots_loadout_enabled"] = "Випадкова видача зброї при спавні (вкл/викл)",
    ["geminibots_loadout_min"] = "Мін. кількість стволів (1-5)",
    ["geminibots_loadout_max"] = "Макс. кількість стволів (1-5)",
    ["geminibots_loadout_ammo"] = "Запасні набої на кожну зброю",
    ["geminibots_loadout_strip"] = "Очищати дефолтну зброю перед видачею (вкл/викл)",
    ["geminibots_chat_enabled"] = "Дозволити ботам писати в чат (вкл/викл)",
    ["geminibots_chat_smart_context"] = "Розумний контекст фраз з K/D і стріками (вкл/викл)",
    ["geminibots_chat_kill_chance"] = "Шанс повідомлення в чат після фрага (0-100%)",
    ["geminibots_chat_death_chance"] = "Шанс повідомлення після власної смерті (0-100%)",
    ["geminibots_chat_comeback_chance"] = "Шанс відповіді бота на звинувачення (0-100%)",
    ["geminibots_chat_taunt_chance"] = "Шанс бойової насмішки (0-100%)",
    ["geminibots_file_log"] = "Докладний лог у файл data/geminibots/logs/debug.log (вкл/викл)",
    ["geminibots_vision_fov"] = "Кут огляду ботів у градусах (30-180)",
    ["geminibots_vision_range"] = "Макс. дальність виявлення ворогів (юніти)",
    ["geminibots_hearing_range"] = "Дальність слуху кроків крізь стіни (юніти)",
    ["geminibots_gun_hearing_range"] = "Дальність слуху пострілів (юніти)",
    ["geminibots_memory_duration"] = "Скільки секунд бот пам'ятає ціль за укриттям",
    ["geminibots_target_mode"] = "Режим цілей: both / pve / players / npcs",
    ["geminibots_reaction_min"] = "Мін. затримка реакції перед вогнем (сек)",
    ["geminibots_reaction_max"] = "Макс. затримка реакції перед вогнем (сек)",
    ["geminibots_aim_speed"] = "Швидкість доводки прицілу (градусів/сек)",
    ["geminibots_aim_smoothing"] = "Плавність наведення (0.05-1.0)",
    ["geminibots_aim_prediction"] = "Випередження руху цілі при стрільбі (вкл/викл)",
    ["geminibots_aim_spread"] = "Розкид/помилка прицілювання в градусах (0.0-5.0)",
    ["geminibots_aim_headshot_chance"] = "Ймовірність целитися в голову (0-100%)",
    ["geminibots_combat_min_dist"] = "Мін. дистанція бою перед відходом (юніти)",
    ["geminibots_combat_max_dist"] = "Макс. дистанція бою перед зближенням (юніти)",
    ["geminibots_flee_health"] = "Поріг здоров'я для втечі (0.0-0.8)",
    ["geminibots_wallbang"] = "Простріл скла/крихкого по свіжому сліду (вкл/викл)",
    ["geminibots_c4_enabled"] = "Боти ставлять і розміновують C4 зі SWCS (вкл/викл)",
    ["geminibots_drones_enabled"] = "Боти розгортають і викрадають дронів Drones Rewrite (вкл/викл)",
    ["geminibots_drones_max"] = "Максимум дронів під контролем ботів одночасно (0-10)",
    ["geminibots_drones_chance"] = "Шанс розгорнути дрона за тик директора (0.0-1.0)",
    ["geminibots_drones_steal"] = "Дозволити ботам викрадати чужих дронів (вкл/викл)",
    ["geminibots_drones_steal_chance"] = "Шанс викрадення, коли поруч підходящий дрон (0.0-1.0)",
    ["geminibots_drones_attack_busy"] = "Атакувати зайняті чужі дрони: з пілотом або AI у бою; вільних викрадають (вкл/викл)",
    ["geminibots_drones_maintain"] = "Обслуговування дронів ботами: пальне і патрони (вкл/викл)",
    ["geminibots_drones_role_types"] = "Обирати тип дрона за роллю бота, викл = випадково (вкл/викл)",
    ["geminibots_swcs_decoy_chance"] = "Шанс піти перевіряти звук декоя SWCS (0-100%)",
    ["geminibots_swcs_fire_avoid"] = "Відходити від вогню молотова SWCS (вкл/викл)",
    ["geminibots_swcs_fire_radius"] = "Дистанція реакції на вогонь SWCS (юніти)",
    ["geminibots_bhop_enabled"] = "Банніхоп ботів на ходу (вкл/викл)",
    ["geminibots_bhop_chance"] = "Шанс стрибка на кожне приземлення (0-100%)",
    ["geminibots_menu_theme"] = "Тема меню GeminiBots: dark / light",
    ["geminibots_menu_fade"] = "Анімації відкриття/закриття вікон GeminiBots (вкл/викл)",
    ["geminibots_menu_blur"] = "Розмиття фону під вікнами GeminiBots: рівень 0-3 (0 = Викл)",
    ["geminibots_menu_accent"] = "Акцентний колір меню GeminiBots (hex без #, напр. E39B2D)",
    ["geminibots_menu_corner"] = "Радіус заокруглення меню GeminiBots (0-16)",
    ["geminibots_menu_scale"] = "Масштаб інтерфейсу меню GeminiBots (85-115%)",
    ["geminibots_menu_sounds"] = "Звуки кліків у меню GeminiBots (вкл/викл)",
    ["geminibots_menu_particles"] = "Частинки на фоні меню GeminiBots: вимкнено/зорі/сніг/дощ/іскри",
    ["geminibots_menu_particles_accent"] = "Частинки в кольорі акценту (викл = білі)",
    ["geminibots_menu_lang"] = "Мова меню: авто (як у GMod) / русский / українська / español / português / english",
    ["geminibots_menu_font"] = "Шрифт меню GeminiBots (Roboto та схожі)",
    -- ESP-тултипы: без них uk/es/pt падали в английский фолбэк
    ["geminibots_esp_boxes"] = "ESP: бокси навколо ботів (вкл/викл)",
    ["geminibots_esp_hp"] = "ESP: смуга HP ліворуч від бокса (вкл/викл)",
    ["geminibots_esp_info"] = "ESP: нік, стан, HP, ціль, зброя (вкл/викл)",
    ["geminibots_esp_status"] = "ESP: сліпота, вогонь, бомба, звук і шлях (вкл/викл)",
}

-- Испанские описания для тултипов
GeminiBots.ConVarDescsES = {
    ["geminibots_enabled"] = "Activar la IA de los bots GeminiBots (sí/no)",
    ["geminibots_custom_names"] = "Apodos personalizados únicos para bots (sí/no)",
    ["geminibots_preserve_bots"] = "Restaurar bots al cambiar de mapa (sí/no)",
    ["geminibots_debug"] = "Salida de depuración de bots en consola (sí/no)",
    ["geminibots_debug_draw"] = "Dibujo de depuración en el mundo: trayectorias y rutas (sí/no)",
    ["geminibots_appearance_enabled"] = "Apariencia aleatoria de bots al aparecer (sí/no)",
    ["geminibots_appearance_model"] = "Modelos de jugador aleatorios (sí/no)",
    ["geminibots_appearance_skin"] = "Skins de modelo aleatorios (sí/no)",
    ["geminibots_appearance_bodygroups"] = "Bodygroups aleatorios (sí/no)",
    ["geminibots_appearance_color"] = "Color de jugador aleatorio (sí/no)",
    ["geminibots_appearance_respawn"] = "Cambiar apariencia en cada reaparición (sí/no)",
    ["geminibots_loadout_enabled"] = "Armas aleatorias al aparecer (sí/no)",
    ["geminibots_loadout_min"] = "Nº mínimo de armas (1-5)",
    ["geminibots_loadout_max"] = "Nº máximo de armas (1-5)",
    ["geminibots_loadout_ammo"] = "Munición de reserva por arma",
    ["geminibots_loadout_strip"] = "Quitar armas predeterminadas antes de repartir (sí/no)",
    ["geminibots_chat_enabled"] = "Dejar que los bots escriban en el chat (sí/no)",
    ["geminibots_chat_smart_context"] = "Contexto inteligente de frases con K/D y rachas (sí/no)",
    ["geminibots_chat_kill_chance"] = "Probabilidad de mensaje tras una baja (0-100%)",
    ["geminibots_chat_death_chance"] = "Probabilidad de mensaje tras morir (0-100%)",
    ["geminibots_chat_comeback_chance"] = "Probabilidad de respuesta del bot a una acusación (0-100%)",
    ["geminibots_chat_taunt_chance"] = "Probabilidad de provocación en combate (0-100%)",
    ["geminibots_file_log"] = "Registro detallado en data/geminibots/logs/debug.log (sí/no)",
    ["geminibots_vision_fov"] = "Campo de visión de los bots en grados (30-180)",
    ["geminibots_vision_range"] = "Distancia máxima de detección de enemigos (unidades)",
    ["geminibots_hearing_range"] = "Alcance auditivo de pasos a través de muros (unidades)",
    ["geminibots_gun_hearing_range"] = "Alcance auditivo de disparos (unidades)",
    ["geminibots_memory_duration"] = "Cuánto tiempo recuerda el bot un objetivo tras una cobertura",
    ["geminibots_target_mode"] = "Modo de objetivos: both / pve / players / npcs",
    ["geminibots_reaction_min"] = "Retardo mínimo de reacción antes de disparar (seg)",
    ["geminibots_reaction_max"] = "Retardo máximo de reacción antes de disparar (seg)",
    ["geminibots_aim_speed"] = "Velocidad de giro de la mira (grados/seg)",
    ["geminibots_aim_smoothing"] = "Suavizado del apuntado (0.05-1.0)",
    ["geminibots_aim_prediction"] = "Anticipar el movimiento del objetivo al disparar (sí/no)",
    ["geminibots_aim_spread"] = "Dispersión/error de puntería en grados (0.0-5.0)",
    ["geminibots_aim_headshot_chance"] = "Probabilidad de apuntar a la cabeza (0-100%)",
    ["geminibots_combat_min_dist"] = "Distancia mínima de combate antes de retroceder (unidades)",
    ["geminibots_combat_max_dist"] = "Distancia máxima de combate antes de acercarse (unidades)",
    ["geminibots_flee_health"] = "Umbral de vida para huir (0.0-0.8)",
    ["geminibots_wallbang"] = "Disparar a través de cristal/frágil con rastro fresco (sí/no)",
    ["geminibots_c4_enabled"] = "Los bots colocan y desactivan C4 de SWCS (sí/no)",
    ["geminibots_drones_enabled"] = "Los bots despliegan y secuestran drones de Drones Rewrite (sí/no)",
    ["geminibots_drones_max"] = "Máximo de drones bajo control de los bots a la vez (0-10)",
    ["geminibots_drones_chance"] = "Probabilidad de desplegar un dron por tick del director (0.0-1.0)",
    ["geminibots_drones_steal"] = "Permitir a los bots robar drones ajenos (sí/no)",
    ["geminibots_drones_steal_chance"] = "Probabilidad de robo cuando hay un dron adecuado cerca (0.0-1.0)",
    ["geminibots_drones_attack_busy"] = "Atacar drones ajenos ocupados: con piloto o IA peleando; los libres se roban (sí/no)",
    ["geminibots_drones_maintain"] = "Mantenimiento de drones por bots: combustible y munición (sí/no)",
    ["geminibots_drones_role_types"] = "Elegir tipo de dron por rol del bot, no = aleatorio (sí/no)",
    ["geminibots_swcs_decoy_chance"] = "Probabilidad de investigar un señuelo SWCS (0-100%)",
    ["geminibots_swcs_fire_avoid"] = "Apartarse del fuego de molotov de SWCS (sí/no)",
    ["geminibots_swcs_fire_radius"] = "Distancia de reacción al fuego SWCS (unidades)",
    ["geminibots_bhop_enabled"] = "Bunny-hop de los bots al moverse (sí/no)",
    ["geminibots_bhop_chance"] = "Probabilidad de salto en cada aterrizaje (0-100%)",
    ["geminibots_menu_theme"] = "Tema del menú GeminiBots: dark / light",
    ["geminibots_menu_fade"] = "Animaciones de abrir/cerrar ventanas GeminiBots (sí/no)",
    ["geminibots_menu_blur"] = "Desenfoque de fondo bajo ventanas GeminiBots: nivel 0-3 (0 = No)",
    ["geminibots_menu_accent"] = "Color de acento del menú GeminiBots (hex sin #, p. ej. E39B2D)",
    ["geminibots_menu_corner"] = "Radio de esquinas del menú GeminiBots (0-16)",
    ["geminibots_menu_scale"] = "Escala de la interfaz del menú GeminiBots (85-115%)",
    ["geminibots_menu_sounds"] = "Sonidos de clic en el menú GeminiBots (sí/no)",
    ["geminibots_menu_particles"] = "Partículas de fondo del menú GeminiBots: off/estrellas/nieve/lluvia/chispas",
    ["geminibots_menu_particles_accent"] = "Partículas en color de acento (no = blancas)",
    ["geminibots_menu_lang"] = "Idioma del menú: auto (como GMod) / русский / українська / español / português / english",
    ["geminibots_menu_font"] = "Fuente del menú GeminiBots (Roboto y similares)",
    -- ESP-тултипы: без них uk/es/pt падали в английский фолбэк
    ["geminibots_esp_boxes"] = "ESP: cajas alrededor de los bots (sí/no)",
    ["geminibots_esp_hp"] = "ESP: barra de vida a la izquierda de la caja (sí/no)",
    ["geminibots_esp_info"] = "ESP: apodo, estado, vida, objetivo, arma (sí/no)",
    ["geminibots_esp_status"] = "ESP: ceguera, fuego, bomba, sonido y ruta (sí/no)",
}

-- Бразильские описания для тултипов (португальский)
GeminiBots.ConVarDescsPT = {
    ["geminibots_enabled"] = "Ativar a IA dos bots GeminiBots (liga/desliga)",
    ["geminibots_custom_names"] = "Apelidos personalizados únicos para bots (liga/desliga)",
    ["geminibots_preserve_bots"] = "Restaurar bots ao trocar de mapa (liga/desliga)",
    ["geminibots_debug"] = "Saída de depuração dos bots no console (liga/desliga)",
    ["geminibots_debug_draw"] = "Desenho de depuração no mundo: trajetórias e caminhos (liga/desliga)",
    ["geminibots_appearance_enabled"] = "Aparência aleatória dos bots ao nascer (liga/desliga)",
    ["geminibots_appearance_model"] = "Modelos de jogador aleatórios (liga/desliga)",
    ["geminibots_appearance_skin"] = "Skins de modelo aleatórias (liga/desliga)",
    ["geminibots_appearance_bodygroups"] = "Bodygroups aleatórios (liga/desliga)",
    ["geminibots_appearance_color"] = "Cor de jogador aleatória (liga/desliga)",
    ["geminibots_appearance_respawn"] = "Mudar aparência a cada renascimento (liga/desliga)",
    ["geminibots_loadout_enabled"] = "Armas aleatórias ao nascer (liga/desliga)",
    ["geminibots_loadout_min"] = "Nº mínimo de armas (1-5)",
    ["geminibots_loadout_max"] = "Nº máximo de armas (1-5)",
    ["geminibots_loadout_ammo"] = "Munição de reserva por arma",
    ["geminibots_loadout_strip"] = "Remover armas padrão antes de distribuir (liga/desliga)",
    ["geminibots_chat_enabled"] = "Deixar os bots escreverem no chat (liga/desliga)",
    ["geminibots_chat_smart_context"] = "Contexto inteligente de frases com K/D e sequências (liga/desliga)",
    ["geminibots_chat_kill_chance"] = "Chance de mensagem no chat após eliminação (0-100%)",
    ["geminibots_chat_death_chance"] = "Chance de mensagem após a própria morte (0-100%)",
    ["geminibots_chat_comeback_chance"] = "Chance de resposta do bot a uma acusação (0-100%)",
    ["geminibots_chat_taunt_chance"] = "Chance de provocação em combate (0-100%)",
    ["geminibots_file_log"] = "Log detalhado em data/geminibots/logs/debug.log (liga/desliga)",
    ["geminibots_vision_fov"] = "Campo de visão dos bots em graus (30-180)",
    ["geminibots_vision_range"] = "Distância máxima de detecção de inimigos (unidades)",
    ["geminibots_hearing_range"] = "Alcance auditivo de passos através de paredes (unidades)",
    ["geminibots_gun_hearing_range"] = "Alcance auditivo de tiros (unidades)",
    ["geminibots_memory_duration"] = "Por quanto tempo o bot lembra de um alvo atrás de cobertura",
    ["geminibots_target_mode"] = "Modo de alvos: both / pve / players / npcs",
    ["geminibots_reaction_min"] = "Atraso mínimo de reação antes de atirar (seg)",
    ["geminibots_reaction_max"] = "Atraso máximo de reação antes de atirar (seg)",
    ["geminibots_aim_speed"] = "Velocidade de giro da mira (graus/seg)",
    ["geminibots_aim_smoothing"] = "Suavização da mira (0.05-1.0)",
    ["geminibots_aim_prediction"] = "Antecipar o movimento do alvo ao atirar (liga/desliga)",
    ["geminibots_aim_spread"] = "Dispersão/erro de mira em graus (0.0-5.0)",
    ["geminibots_aim_headshot_chance"] = "Chance de mirar na cabeça (0-100%)",
    ["geminibots_combat_min_dist"] = "Distância mínima de combate antes de recuar (unidades)",
    ["geminibots_combat_max_dist"] = "Distância máxima de combate antes de aproximar (unidades)",
    ["geminibots_flee_health"] = "Limiar de vida para fugir (0.0-0.8)",
    ["geminibots_wallbang"] = "Atirar através de vidro/frágil com rastro fresco (liga/desliga)",
    ["geminibots_c4_enabled"] = "Bots plantam e desarmam C4 do SWCS (liga/desliga)",
    ["geminibots_drones_enabled"] = "Bots implantam e sequestram drones do Drones Rewrite (liga/desliga)",
    ["geminibots_drones_max"] = "Máximo de drones sob controle dos bots ao mesmo tempo (0-10)",
    ["geminibots_drones_chance"] = "Chance de implantar um drone por tick do diretor (0.0-1.0)",
    ["geminibots_drones_steal"] = "Permitir que bots roubem drones alheios (liga/desliga)",
    ["geminibots_drones_steal_chance"] = "Chance de roubo quando há um drone adequado por perto (0.0-1.0)",
    ["geminibots_drones_attack_busy"] = "Atacar drones alheios ocupados: com piloto ou IA lutando; os livres são roubados (liga/desliga)",
    ["geminibots_drones_maintain"] = "Manutenção de drones por bots: combustível e munição (liga/desliga)",
    ["geminibots_drones_role_types"] = "Escolher tipo de drone pelo papel do bot, desl. = aleatório (liga/desliga)",
    ["geminibots_swcs_decoy_chance"] = "Chance de investigar uma isca do SWCS (0-100%)",
    ["geminibots_swcs_fire_avoid"] = "Afastar-se do fogo de molotov do SWCS (liga/desliga)",
    ["geminibots_swcs_fire_radius"] = "Distância de reação ao fogo do SWCS (unidades)",
    ["geminibots_bhop_enabled"] = "Bunny-hop dos bots ao andar (liga/desliga)",
    ["geminibots_bhop_chance"] = "Chance de pulo a cada aterrissagem (0-100%)",
    ["geminibots_menu_theme"] = "Tema do menu GeminiBots: dark / light",
    ["geminibots_menu_fade"] = "Animações de abrir/fechar janelas GeminiBots (liga/desliga)",
    ["geminibots_menu_blur"] = "Desfoque de fundo sob janelas GeminiBots: nível 0-3 (0 = Desligado)",
    ["geminibots_menu_accent"] = "Cor de destaque do menu GeminiBots (hex sem #, ex.: E39B2D)",
    ["geminibots_menu_corner"] = "Raio dos cantos do menu GeminiBots (0-16)",
    ["geminibots_menu_scale"] = "Escala da interface do menu GeminiBots (85-115%)",
    ["geminibots_menu_sounds"] = "Sons de clique no menu GeminiBots (liga/desliga)",
    ["geminibots_menu_particles"] = "Partículas de fundo do menu GeminiBots: off/estrelas/neve/chuva/faíscas",
    ["geminibots_menu_particles_accent"] = "Partículas na cor de destaque (desligado = brancas)",
    ["geminibots_menu_lang"] = "Idioma do menu: auto (como o GMod) / русский / українська / español / português / english",
    ["geminibots_menu_font"] = "Fonte do menu GeminiBots (Roboto e similares)",
    -- ESP-тултипы: без них uk/es/pt падали в английский фолбэк
    ["geminibots_esp_boxes"] = "ESP: caixas ao redor dos bots (liga/desliga)",
    ["geminibots_esp_hp"] = "ESP: barra de HP à esquerda da caixa (liga/desliga)",
    ["geminibots_esp_info"] = "ESP: apelido, estado, vida, alvo, arma (liga/desliga)",
    ["geminibots_esp_status"] = "ESP: cegueira, fogo, bomba, som e caminho (liga/desliga)",
}

-- Текст тултипа на языке меню + скобки из подписи
function T.CvarTip(convarName, extra)
    local lang = GeminiBots.GetMenuLang()
    local byLang = {
        ru = GeminiBots.ConVarDescs,
        uk = GeminiBots.ConVarDescsUK,
        es = GeminiBots.ConVarDescsES,
        pt = GeminiBots.ConVarDescsPT,
        en = GeminiBots.ConVarDescsEN,
    }
    local d = byLang[lang] or GeminiBots.ConVarDescsEN
    local tip = (d and d[convarName])
        or (GeminiBots.ConVarDescsEN and GeminiBots.ConVarDescsEN[convarName])
        or (GeminiBots.ConVarDescs and GeminiBots.ConVarDescs[convarName]) or ""
    if extra and extra ~= "" then tip = tip .. "\n" .. extra end
    return tip
end

-- Описание начинается с текста подписи: подпись не дублируем
function T.ShortTip(label, tip)
    tip = tostring(tip or "")
    label = tostring(label or "")
    if label ~= "" and tip:sub(1, #label) == label then
        tip = string.gsub(tip:sub(#label + 1), "^%s+", "")
    end
    return tip
end

-- Секция-заголовок: слева, белым (серый для второстепенного не делаем —
-- цвет одинаковый для всех секций), шрифт тот же, что у подписей, крупнее
function T.SectionHeader(parent, text)
    text = string.gsub(string.gsub(text, "^[%s=%-]+", ""), "[%s=%-]+$", "")
    local l = T.SpacedLabel(parent, T.SZ(22))
    l:DockMargin(0, T.SZ(#parent:GetChildren() == 1 and 4 or 18), 0, T.SZ(4))
    l.GeminiText = text
    l.GeminiFont = "GeminiHeader"
    l.GeminiAX = TEXT_ALIGN_LEFT
    l.GeminiX = 0
    l.GeminiColor = T.Colors.text
    l.GeminiSearchText = text
    return l
end

-- Availability is visual guidance; the server still enforces permissions.
local dependencies = {
    geminibots_menu_particles_accent = "geminibots_menu_particles",
    geminibots_appearance_model = "geminibots_appearance_enabled",
    geminibots_appearance_skin = "geminibots_appearance_enabled",
    geminibots_appearance_bodygroups = "geminibots_appearance_enabled",
    geminibots_appearance_color = "geminibots_appearance_enabled",
    geminibots_appearance_respawn = "geminibots_appearance_enabled",
    geminibots_loadout_strip = "geminibots_loadout_enabled",
    geminibots_chat_smart_context = "geminibots_chat_enabled",
    geminibots_drones_steal = "geminibots_drones_enabled",
    geminibots_drones_attack_busy = "geminibots_drones_enabled",
    geminibots_drones_role_types = "geminibots_drones_enabled",
    geminibots_drones_maintain = "geminibots_drones_enabled",
    geminibots_lvs_attack = "geminibots_lvs_enabled",
    geminibots_lvs_repair = "geminibots_lvs_enabled",
    geminibots_bhop_chance = "geminibots_bhop_enabled",
    geminibots_swcs_fire_radius = "geminibots_swcs_fire_avoid",
}
for _, name in ipairs({"min", "max", "ammo", "smart"}) do
    dependencies["geminibots_loadout_" .. name] = "geminibots_loadout_enabled"
end
for _, name in ipairs({"kill_chance", "death_chance", "comeback_chance", "taunt_chance"}) do
    dependencies["geminibots_chat_" .. name] = "geminibots_chat_enabled"
end
for _, name in ipairs({"max", "chance", "steal_chance"}) do
    dependencies["geminibots_drones_" .. name] = "geminibots_drones_enabled"
end
for _, name in ipairs({"radius", "max", "speed", "team_allies", "join_players", "personalities", "rare_chance"}) do
    dependencies["geminibots_lvs_" .. name] = "geminibots_lvs_enabled"
end
dependencies.geminibots_drones_steal_chance = "geminibots_drones_steal"
dependencies.geminibots_lvs_rare_chance = "geminibots_lvs_personalities"
function T.BindAvailability(panel, convarName)
    panel.GeminiAvailabilityConVar = convarName
    T.Tooltip(panel, panel.GeminiTipText or " ")
    local oldThink = panel.Think
    panel.Think = function(self)
        local adminOnly = false
        local parent = self
        while IsValid(parent) do
            adminOnly = adminOnly or parent.GeminiAdminOnly == true
                or (not convarName and parent.GeminiServerControls == true)
            parent = parent:GetParent()
        end
        local cv = convarName and GetConVar(convarName)
        adminOnly = adminOnly or (cv and cv:IsFlagSet(FCVAR_REPLICATED))
        local ply = LocalPlayer()
        self.GeminiLocked = adminOnly and not game.SinglePlayer()
            and not (IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin()))
        local dependency = dependencies[convarName]
        local available = not self.GeminiLocked
        while dependency do
            local master = GetConVar(dependency)
            if master and ((dependency == "geminibots_menu_particles" and master:GetString() == "off")
                or (dependency ~= "geminibots_menu_particles" and not master:GetBool())) then
                available = false
            end
            dependency = dependencies[dependency]
        end
        self:SetEnabled(available)
        self:SetAlpha(available and 255 or 102)
        if oldThink then oldThink(self) end
    end
    panel.GeminiAvailabilityThink = panel.Think
    if not panel.GeminiAvailabilityBound then panel.GeminiAvailabilityPaint = panel.PaintOver end
    panel.GeminiAvailabilityBound = true
    local oldPaint = panel.GeminiAvailabilityPaint
    panel.PaintOver = function(self, w, h)
        if oldPaint then oldPaint(self, w, h) end
        if self.GeminiLocked then
            -- Draw the lock without relying on an emoji glyph in the selected font.
            surface.SetDrawColor(T.Colors.text)
            surface.DrawOutlinedRect(w - 14, 5, 8, 7)
            surface.DrawRect(w - 16, 10, 12, 8)
        end
    end
end

-- Приглушенная подпись
function T.MutedLabel(parent, text)
    local l = vgui.Create("DLabel", parent)
    l:Dock(TOP)
    l:DockMargin(0, 2, 0, 2)
    l:SetText(text)
    l:SetFont("GeminiSmall")
    l:SetTextColor(T.Colors.muted)
    l:SetWrap(true)
    l:SetAutoStretchVertical(true)
    l.GeminiSearchText = tostring(text or "")
    return l
end

-- Строка-тогл. Возвращает объект с SetValue(0/1) и полем OnChange(self, bool).
-- С конваром: клик пишет в конвар + Think-синхронизация снаружи.
-- Без конвара: ручное состояние (паки чата, адаптеры, ESP).
function T.ToggleRow(parent, label, convarName)
    -- Все скобки из подписи долой (их может быть несколько подряд)
    label = tostring(label or "")
    while label:match("%s*%([^()]*%)%s*$") do
        label = string.gsub(label, "%s*%([^()]*%)%s*$", "")
    end
    local row = vgui.Create("DButton", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 6)
    row:SetTall(T.SZ(34))
    row:SetText("")
    row.state = false
    row.convar = convarName
    row.GeminiSearchText = label .. " " .. tostring(convarName or "")
    row.hover = 0
    row.knob = 0

    if convarName then
        local cv = GetConVar(convarName)
        if cv then
            row.state = cv:GetBool()
            row.knob = row.state and 1 or 0
        end
    end

    function row:SetValue(v)
        self.state = (v == 1 or v == true)
    end

    function row:Think()
        if self.convar then
            local cv = GetConVar(self.convar)
            if cv then self.state = cv:GetBool() end
        end
    end

    function row:Paint(w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        -- Плоская строка: включенность показывает только цветной тумблер
        -- справа, строку акцентом не заливаем. Ховер — легкая подсветка
        if (self.hover or 0) > 0.01 then
            local a = math.Round(255 * (self.hover or 0))
            surface.SetDrawColor(T.Colors.row.r, T.Colors.row.g, T.Colors.row.b, a)
            surface.DrawRect(0, 0, w, h)
        end
        -- Тонкий разделитель снизу: список вместо карточек
        surface.SetDrawColor(T.Colors.border)
        surface.DrawRect(0, h - 1, w, 1)
        -- Переключатель справа: кружок ездит, трек красится акцентом
        local kw = math.min(44, w * 0.14)
        local kh = math.min(22, h - 12)
        local kx = w - 10 - kw
        local ky = h / 2 - kh / 2
        self.knob = Lerp(FrameTime() * 14, self.knob or 0, self.state and 1 or 0)
        local track = self.state and T.Colors.accent or T.Colors.input
        T.RBox(kx, ky, kw, kh, kh / 2, track)
        local kd = kh - 4
        local nx = kx + 2 + (kw - kd - 4) * (self.knob or 0)
        T.RBox(nx, ky + 2, kd, kd, kd / 2, Color(255, 255, 255))
        T.DrawSpaced(label, "GeminiText", 0, h / 2,
            T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1)
    end

    row.DoClick = function(self)
        if not self:IsEnabled() then return end
        T.ClickSound()
        local nv = not self.state
        if self.convar then
            T.WriteConVar(self.convar, nv and "1" or "0")
            self.state = nv
        else
            self.state = nv
        end
        if self.OnChange then self.OnChange(self, nv) end
    end

    if convarName and (GeminiBots.ConVarDescs or GeminiBots.ConVarDescsEN) then
        -- Скобки ушли из подписи: описание и так все говорит
        local tip = T.ShortTip(label, T.CvarTip(convarName))
        if tip ~= "" then T.Tooltip(row, tip) end
    end

    T.BindAvailability(row, convarName)
    return row
end

-- Строка-слайдер с боксом значения, привязка к конвару.
-- Диапазоны вида "(0-16)" из подписи режем (min/max и так на дорожке).
-- Масштаб показываем в процентах.
function T.SliderRow(parent, label, convarName, min, max, decimals)
    decimals = decimals or 0
    -- Шансы (0-1) и масштаб показываем в процентах, храним дробью
    local isPct = T.PctConVars[convarName] == true
    -- Все скобки из подписи долой (их может быть несколько подряд)
    label = tostring(label or "")
    while label:match("%s*%([^()]*%)%s*$") do
        label = string.gsub(label, "%s*%([^()]*%)%s*$", "")
    end
    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 6)
    row:SetTall(T.SZ(52))
    row.GeminiSearchText = label .. " " .. tostring(convarName or "")
    -- Плоская строка без карточки: только тонкий разделитель снизу
    row.Paint = function(_, w, h)
        surface.SetDrawColor(T.Colors.border)
        surface.DrawRect(0, h - 1, w, 1)
    end
    if convarName and (GeminiBots.ConVarDescs or GeminiBots.ConVarDescsEN) then
        -- Скобки ушли из подписи: описание и так все говорит
        local tip = T.ShortTip(label, T.CvarTip(convarName))
        if tip ~= "" then T.Tooltip(row, tip) end
    end

    -- Верхняя строка: подпись слева, значение справа.
    -- Нижняя: дорожка во всю ширину, ровно от края до края
    local top = vgui.Create("DPanel", row)
    top:Dock(TOP)
    top:SetTall(T.SZ(22))
    top:DockMargin(0, 4, 0, 0)
    top.Paint = function() end

    local name = vgui.Create("DLabel", top)
    name:SetText(label)
    name:SetFont("GeminiText")
    name:SetTextColor(T.Colors.text)
    name:SetMouseInputEnabled(false)
    name:Dock(LEFT)
    name:DockMargin(0, 0, 0, 0)
    name:SetWide(10)
    name:SizeToContentsX()

    local bar = vgui.Create("DPanel", row)
    bar:Dock(FILL)
    bar:DockMargin(0, 0, 0, 6)
    bar.Paint = function() end
    bar.frac = 0
    bar.drag = false

    local function ConVarValue()
        local cv = GetConVar(convarName)
        if not cv then return min end
        if decimals == 0 then return cv:GetInt() end
        return cv:GetFloat()
    end

    local pending
    local function ApplyFrac(f, commit)
        f = math.Clamp(f or 0, 0, 1)
        local v = min + f * (max - min)
        local mult = 10 ^ decimals
        v = math.Round(v * mult) / mult
        -- Как тоглы: серверные через сервер, клиентские напрямую
        if convarName == "geminibots_menu_scale" and bar.drag and not commit then
            pending = v
        elseif decimals == 0 then
            T.WriteConVar(convarName, tostring(math.Round(v)))
        else
            T.WriteConVar(convarName, tostring(v))
        end
        bar.frac = (v - min) / math.max(1e-9, max - min)
        return v
    end

    bar.OnMousePressed = function(self, code)
        if not row:IsEnabled() then return end
        if code == MOUSE_RIGHT then
            pending = nil
            self.drag = false
            self:MouseCapture(false)
            local cv = GetConVar(convarName)
            local default = cv and tonumber(cv:GetDefault())
            if default then ApplyFrac((default - min) / math.max(1e-9, max - min), true) end
            return
        end
        if code ~= MOUSE_LEFT then return end
        self.drag = true
        self:MouseCapture(true)
        local x = self:CursorPos()
        ApplyFrac(x / math.max(1, self:GetWide()))
    end
    bar.OnMouseReleased = function(self)
        self.drag = false
        self:MouseCapture(false)
        if pending then
            local value = pending
            pending = nil
            ApplyFrac((value - min) / math.max(1e-9, max - min), true)
        end
    end
    bar.OnMouseDoublePressed = function(self) self:OnMousePressed(MOUSE_RIGHT) end
    bar.OnMouseWheeled = function(_, delta)
        if not row:IsEnabled() then return false end
        ApplyFrac((ConVarValue() + delta * 10 ^ -decimals - min) / math.max(1e-9, max - min), true)
        return true
    end
    row.OnMouseWheeled = bar.OnMouseWheeled
    bar.OnCursorMoved = function(self)
        if not self.drag then return end
        local x = self:CursorPos()
        ApplyFrac(x / math.max(1, self:GetWide()))
    end
    -- Начальная позиция сразу из конвара (не ждем первый Think)
    do
        local v0 = ConVarValue()
        bar.frac = (v0 - min) / math.max(1e-9, max - min)
    end
    bar.Think = function(self)
        if not self.drag then
            local v = ConVarValue()
            self.frac = (v - min) / math.max(1e-9, max - min)
        end
    end
    bar.Paint = function(self, w, h)
        local cy = h / 2
        -- Плавная заливка: отображаемое догоняет целевое
        self.dfrac = Lerp(FrameTime() * 14, self.dfrac or self.frac or 0, self.frac or 0)
        T.RBox(0, cy - 2, w, 4, 2, T.Mix(T.Colors.input, T.Colors.text, 0.3))
        local kd = T.SZ(12)
        -- Кружок не выезжает за края дорожки
        local fx = math.Clamp((self.dfrac or 0) * w, kd / 2, math.max(kd / 2, w - kd / 2))
        T.RBox(0, cy - 2, fx, 4, 2, T.Colors.accent)
        T.RBox(fx - kd / 2, cy - kd / 2, kd, kd, kd / 2, T.Colors.text)
    end

    local function ApplyText(t)
        local raw = string.gsub(t or "", "%%", "")
        local v = tonumber(raw)
        if not v then return end
        if isPct then v = v / 100 end
        v = math.Clamp(v, min, max)
        ApplyFrac((v - min) / math.max(1e-9, max - min))
    end

    -- Кнопка-значение вместо поля: клик открывает диалог ввода.
    -- Сидит в верхней строке справа, дорожка внизу во всю ширину
    local vbox = vgui.Create("DButton", top)
    vbox:SetText("")
    vbox.Paint = function(self, w, h)
        draw.SimpleText(self.btnLabel or "", "GeminiText", w, h / 2,
            self:IsHovered() and T.Colors.accent or T.Colors.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    vbox:Dock(RIGHT)
    vbox:SetWide(T.SZ(76))
    vbox:DockMargin(0, 0, 0, 0)
    vbox.btnFont = "GeminiText"
    vbox.Think = function(self)
        local cur
        if isPct then
            cur = string.format("%d%%", math.Round((pending or ConVarValue()) * 100))
        else
            local fmt = "%." .. decimals .. "f"
            cur = string.format(fmt, ConVarValue())
        end
        self.btnLabel = cur
    end
    vbox.DoClick = function()
        if not row:IsEnabled() then return end
        local initial = ConVarValue()
        if isPct then initial = initial * 100 end
        T.AskText(label, initial, true, nil, function(v)
            ApplyText(v)
        end)
    end
    vbox.DoRightClick = function() bar:OnMousePressed(MOUSE_RIGHT) end
    vbox.DoDoubleClick = vbox.DoRightClick

    T.BindAvailability(row, convarName)
    return row
end

-- Акцентная кнопка (возвращает кнопку, DoClick назначает построитель)
function T.AccentButton(parent, label)
    local b = vgui.Create("DButton", parent)
    b:Dock(TOP)
    b:DockMargin(0, 0, 0, 6)
    b:SetTall(T.SZ(32))
    b:SetText("")
    b.hover = 0
    b.btnLabel = label
    b.GeminiSearchText = tostring(label or "")
    b.btnFont = "GeminiText"
    -- Outlined: белая скругленная рамка поверх (активный выбор темы)
    function b:Paint(w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        local c = T.Corner()
        -- Плавный переход цвета, а не резкий скачок
        local bgc = self.Secondary and T.Mix(T.Colors.row, T.Colors.red, (self.hover or 0) * 0.35)
            or T.Mix(T.Colors.accentDk, T.Colors.accent, self.hover or 0)
        if self.Outlined then
            T.RBox(0, 0, w, h, c, T.Colors.text)
            local ic = math.max(0, c - 2)
            T.RBox(2, 2, w - 4, h - 4, ic, bgc)
        else
            T.RBox(0, 0, w, h, c, bgc)
        end
        T.DrawSpaced(self.btnLabel, self.btnFont or "GeminiText", w / 2, h / 2,
            T.ContrastColor(bgc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1)
    end
    -- Звук клика уже играет в OnMousePressed: дефолтный DoClick со звуком
    -- давал бы второй звук на кнопках без своего обработчика
    local OldPress = b.OnMousePressed
    function b:OnMousePressed(code)
        if code == MOUSE_LEFT then T.ClickSound() end
        if OldPress then return OldPress(self, code) end
    end
    T.BindAvailability(b)
    return b
end

-- string.lower в Lua 5.1 не меняет регистр букв UTF-8.
function T.SearchLower(text)
    text = string.lower(tostring(text or ""))
    local upper = {"А","Б","В","Г","Д","Е","Ё","Ж","З","И","Й","К","Л","М","Н","О","П","Р","С","Т","У","Ф","Х","Ц","Ч","Ш","Щ","Ъ","Ы","Ь","Э","Ю","Я","І","Ї","Є","Ґ","Á","À","Â","Ã","É","Ê","Í","Ó","Ô","Õ","Ú","Ü","Ñ","Ç"}
    local lower = {"а","б","в","г","д","е","ё","ж","з","и","й","к","л","м","н","о","п","р","с","т","у","ф","х","ц","ч","ш","щ","ъ","ы","ь","э","ю","я","і","ї","є","ґ","á","à","â","ã","é","ê","í","ó","ô","õ","ú","ü","ñ","ç"}
    for i, letter in ipairs(upper) do text = string.gsub(text, letter, lower[i]) end
    return text
end

-- Темное поле ввода
function T.StyleTextEntry(entry)
    entry:SetTextColor(T.Colors.text)
    entry:SetCursorColor(T.Colors.text)
    entry:SetHighlightColor(T.Colors.accent)
    entry:SetPaintBackground(false)
    local OldPaint = entry.Paint
    entry.Paint = function(self, w, h)
        T.RBox(0, 0, w, h, math.min(T.Corner(), math.floor(h / 2)), T.Colors.input)
        self:DrawTextEntryText(T.Colors.text, T.Colors.accent, T.Colors.text)
    end
end

-- Шапка и выпадающий список используют цвета темы вместо Derma skin.
function T.StyleComboFace(box)
    box:SetTextColor(T.Colors.text)
    box:SetFont("GeminiText")
    box.UpdateColours = function(self) self:SetTextStyleColor(T.Colors.text) end
    if IsValid(box.DropButton) then box.DropButton.Paint = function() end end
    function box:Paint(w, h)
        T.RBox(0, 0, w, h, math.min(T.Corner(), math.floor(h / 2)), T.Colors.input)
    end
    function box:PaintOver(w, h)
        draw.SimpleText("▾", "GeminiText", w - 8, h / 2,
            T.Colors.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    -- Выпадающий список тоже темный, а не белая дерма. В разных версиях
    -- GMod пункты лежат либо прямо в меню, либо в его Canvas.
    local function StyleMenu(menu)
        if not IsValid(menu) then return end
        menu:SetMaxHeight(math.min(T.SZ(240), ScrH() * 0.45))
        T.StyleScroll(menu)
        menu.Paint = function(_, w, h)
            T.RBox(0, 0, w, h, math.min(6, T.Corner()), T.Colors.card)
        end
        local children = {}
        if menu.GetChildren then
            for _, ch in ipairs(menu:GetChildren() or {}) do children[#children + 1] = ch end
        end
        if menu.GetCanvas and IsValid(menu:GetCanvas()) then
            for _, ch in ipairs(menu:GetCanvas():GetChildren() or {}) do children[#children + 1] = ch end
        end
        for _, ch in ipairs(children) do
            if IsValid(ch) and ch.GetClassName and ch:GetClassName() == "DMenuOption" then
                ch:SetTextColor(T.Colors.text)
                ch:SetFont("GeminiSmall")
                -- DButton.PerformLayout calls UpdateColours and replaces
                -- SetTextColor with the active Derma skin's dark text.
                ch.UpdateColours = function(self)
                    self:SetTextStyleColor(T.Colors.text)
                end
                ch.hover = 0
                ch.Paint = function(self, w, h)
                    self.hover = Lerp(FrameTime() * 12, self.hover or 0,
                        self:IsHovered() and 1 or 0)
                    if (self.hover or 0) > 0.01 then
                        T.RBox(0, 0, w, h, 3, T.Mix(T.Colors.row,
                            T.Colors.accent, self.hover * 0.5))
                    end
                end
            end
        end
        menu:InvalidateLayout(true)
    end
    function box:OnMenuOpened(menu)
        StyleMenu(menu)
        -- DComboBox populates its menu after opening on some branches.
        if timer and timer.Simple then
            timer.Simple(0, function()
                if IsValid(menu) then StyleMenu(menu) end
            end)
        end
    end
end

-- Тонкий акцентный скроллбар
function T.StyleScroll(scroll)
    local bar = scroll:GetVBar()
    -- Контент не лезет под ползунок: отступ справа у канваса побольше,
    -- чтобы длинные названия классов не обрезались
    if IsValid(scroll:GetCanvas()) then
        scroll:GetCanvas():DockPadding(0, 0, 12, 0)
    end
    if not IsValid(bar) then return end
    bar:SetWide(4)
    function bar:Paint() end
    if IsValid(bar.btnUp) then function bar.btnUp:Paint() end end
    if IsValid(bar.btnDown) then function bar.btnDown:Paint() end end
    function bar.btnGrip:Paint(w, h)
        T.RBox(0, 0, w, h, 2, (self:IsHovered() or self.Depressed)
            and T.Colors.accent or T.Mix(T.Colors.row, T.Colors.text, 0.3))
    end
end

-- Блюр всего фона за окном; уровень и fade задают силу размытия.
function T.DrawBlur(frame)
    local intensity = T.BlurPasses() * frame:GetAlpha() / 255
    if intensity <= 0 then return end
    local x, y = frame:LocalToScreen(0, 0)
    local clipping = DisableClipping(true)
    RNDX.Rect(-x, -y, ScrW(), ScrH()):Rad(0):Blur(intensity):Draw()
    DisableClipping(clipping)
end

function T.BlurPasses()
    local cv = GetConVar("geminibots_menu_blur")
    local v = cv and cv:GetInt() or 0
    return math.Clamp(v, 0, 3)
end

function T.BlurEnabled()
    return T.BlurPasses() > 0
end

-- Плавный скролл: цель от колеса, догоняем в Think. Ползунок тащим как обычно.
function T.SmoothScroll(scroll)
    T.StyleScroll(scroll)
    local bar = scroll:GetVBar()
    if not IsValid(bar) then return end
    bar.GeminiTarget = nil
    local OldWheel = scroll.OnMouseWheeled
    function scroll:OnMouseWheeled(dlta)
        if IsValid(bar) then
            -- Держим цель прокрутки в границах, иначе залипает на краях
            local viewH = scroll:GetTall() or 0
            local canvasH = IsValid(scroll:GetCanvas()) and scroll:GetCanvas():GetTall() or 0
            local max = math.max(0, canvasH - viewH)
            local cur = bar.GeminiTarget or bar:GetScroll()
            bar.GeminiTarget = math.Clamp(cur - dlta * 60, 0, max)
        end
        return true
    end
    local OldThink = scroll.Think
    function scroll:Think()
        if OldThink then OldThink(self) end
        if not IsValid(bar) then return end
        if input.IsMouseDown(MOUSE_LEFT) then
            bar.GeminiTarget = nil
            return
        end
        if bar.GeminiTarget then
            local nv = Lerp(FrameTime() * 12, bar:GetScroll(), bar.GeminiTarget)
            if math.abs(nv - bar.GeminiTarget) < 0.5 then
                nv = bar.GeminiTarget
                bar.GeminiTarget = nil
            end
            bar:SetScroll(nv)
        end
    end
end

-- Сетка кнопок: влезают по ширине текста, максимум 3 в ряд,
-- остаток тянется на всю ширину без дыр. Новые кнопки просто
-- дописываем в defs — раскладка пересчитается сама.
-- defs: { { label = "...", fn = function() ... end }, ... }
function T.ButtonGrid(parent, defs, forceDark)
    if not parent or not defs or #defs == 0 then return {} end
    if not (forceDark or parent.GeminiThemed) then
        for _, d in ipairs(defs) do
            local b = parent:Button(d.label)
            if d.fn then b.DoClick = d.fn end
        end
        return {}
    end
    local grid = vgui.Create("DPanel", parent)
    grid:Dock(TOP)
    grid:DockMargin(0, 0, 0, 6)
    grid:SetTall(T.SZ(32))
    grid.Paint = function() end
    grid.GeminiBtns = {}
    local searchLabels = {}
    for _, d in ipairs(defs) do
        local b = T.AccentButton(grid, d.label)
        b.Secondary = d.secondary
        b:Dock(NODOCK)
        b:DockMargin(0, 0, 0, 0)
        b.btnFont = "GeminiSmall"
        if d.fn then b.DoClick = d.fn end
        if d.tip then T.Tooltip(b, d.tip) end
        grid.GeminiBtns[#grid.GeminiBtns + 1] = b
        searchLabels[#searchLabels + 1] = tostring(d.label or "")
    end
    grid.GeminiSearchText = table.concat(searchLabels, " ")
    grid.PerformLayout = function(self)
        local W = self:GetWide()
        if W <= 0 then return end
        -- Сколько места просит каждая кнопка (текст + поля)
        surface.SetFont("GeminiSmall")
        local need = {}
        for i, b in ipairs(self.GeminiBtns) do
            if IsValid(b) then
                local tw = surface.GetTextSize(b.btnLabel or "")
                -- +1px трекинга на букву: рисуем с отступами
                local okc, cc = pcall(utf8.len, b.btnLabel or "")
                if not okc or not cc then cc = 0 end
                need[i] = math.max(tw + 28 + cc, 120)
            else
                need[i] = 0
            end
        end
        -- Жадные ряды: больше 3 нельзя, уже текста — хоть по одной.
        -- Хвост-одиночка без пары выглядит глупо: забираем один
        -- из прошлого ряда (3+1 -> 2+2), если влезает
        local gap, rowH, rowGap = 8, T.SZ(30), 6
        local rows = {}
        local y, i, n = 0, 1, #self.GeminiBtns
        local function fits(from, count, W)
            local share = (W - gap * (count - 1)) / count
            for j = from, from + count - 1 do
                if (need[j] or 0) > share then return false end
            end
            return true
        end
        while i <= n do
            local k = 1
            for try = math.min(3, n - i + 1), 1, -1 do
                if fits(i, try, W) then k = try break end
            end
            rows[#rows + 1] = { from = i, count = k }
            i = i + k
        end
        if #rows >= 2 then
            local last = rows[#rows]
            local prev = rows[#rows - 1]
            if last.count == 1 and prev.count > 1 then
                -- Делим хвост поровну: последние (m+1) кнопок на два ряда
                local total = prev.count + 1
                local first = math.ceil(total / 2)
                if fits(prev.from, first, W)
                    and fits(prev.from + first, total - first, W) then
                    prev.count = first
                    last.from = prev.from + first
                    last.count = total - first
                end
            end
        end
        for _, r in ipairs(rows) do
            local share = (W - gap * (r.count - 1)) / r.count
            local x = 0
            for j = r.from, r.from + r.count - 1 do
                local b = self.GeminiBtns[j]
                if IsValid(b) then
                    local lastInRow = (j == r.from + r.count - 1)
                    local bw = (not lastInRow) and math.floor(share) or (W - math.floor(x))
                    b:SetPos(math.floor(x), y)
                    b:SetSize(bw, rowH)
                end
                x = x + share + gap
            end
            y = y + rowH + rowGap
        end
        local tall = math.max(rowH, y - rowGap)
        if self:GetTall() ~= tall then self:SetTall(tall) end
    end
    return { grid }
end

-- Мини-диалог ввода: у него свой попап, поэтому печать работает всегда.
-- Окна при этом остаются в режиме ходьбы (им фокус не нужен вообще).
GeminiBots.AskFrame = nil

local function ShortenValue(v, n)
    v = tostring(v or "")
    local ok, l = pcall(utf8.len, v)
    if not ok or not l or l <= n then return v end
    local ok2, pos = pcall(utf8.offset, v, n + 1)
    if not ok2 or not pos then return v end
    return string.sub(v, 1, pos - 1) .. "…"
end

function T.AskText(title, initial, isNumeric, onLive, onConfirm, onCancel)
    -- Один диалог на сессию, переиспользуем: плодить окна запрещено
    -- структурно, а не проверками (проверки гонки не держат)
    local f = IsValid(GeminiBots.AskFrame) and GeminiBots.AskFrame or nil
    if not f then
        f = vgui.Create("DFrame")
        GeminiBots.AskFrame = f
        f:SetTitle("")
        f:ShowCloseButton(false)
        f.OnRemove = function()
            if GeminiBots.AskFrame == f then GeminiBots.AskFrame = nil end
            gui.EnableScreenClicker(true)
        end
        function f:Paint(w, h)
            T.DrawBlur(self)
            local c = T.Corner()
            T.RBox(0, 0, w, h, c, T.Colors.bg)
            T.RBoxEx(c, 0, 0, w, T.SZ(44), T.Colors.header, true, true, false, false)
            T.DrawSpaced(self.GeminiTitle or "", "GeminiTitle", T.SZ(14), T.SZ(24),
                T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1)
        end
        local xBtn = vgui.Create("DButton", f)
        xBtn:SetText("")
        xBtn.hover = 0
        function xBtn:Paint(w, h)
            self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
            T.RBoxEx(T.Corner(), 0, 0, w, h,
                ColorAlpha(T.Colors.red, self.hover * 255), false, true, false, false)
            draw.SimpleText("✕", "GeminiTitle", w / 2, h / 2,
                T.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        xBtn.DoClick = function()
            T.ClickSound()
            if f.GeminiFinish then f.GeminiFinish(false) end
        end
        local entry = vgui.Create("DTextEntry", f)
        entry:SetFont("GeminiText")
        T.StyleTextEntry(entry)
        f.GeminiEntry = entry
        local bOk = T.AccentButton(f, "OK")
        bOk:Dock(NODOCK)
        f.GeminiOk = bOk
        local bNo = T.AccentButton(f, GeminiBots.LangStr{
            ru = "Отмена", uk = "Скасувати", es = "Cancelar",
            pt = "Cancelar", en = "Cancel" })
        bNo:Dock(NODOCK)
        f.GeminiNo = bNo
        function f:Relayout()
            local fw, header = T.SZ(400), T.SZ(44)
            local gap, pad, row = T.SZ(8), T.SZ(10), T.SZ(30)
            self:SetSize(fw, T.SZ(150))
            self.GeminiHeaderHeight = header
            xBtn:SetSize(header, header)
            xBtn:SetPos(fw - header, 0)
            entry:SetPos(pad, header + pad)
            entry:SetSize(fw - 2 * pad, row)
            local buttonW = math.floor((fw - 2 * pad - gap) / 2)
            local buttonY = header + 2 * pad + row
            bOk:SetPos(pad, buttonY)
            bOk:SetSize(buttonW, row)
            bNo:SetPos(pad + buttonW + gap, buttonY)
            bNo:SetSize(fw - 2 * pad - buttonW - gap, row)
            T.ClampToScreen(self)
        end
        f:Relayout()
        f:Center()
        f.Think = function(self)
            if input.WasKeyPressed(KEY_ESCAPE) and self.GeminiFinish then
                self.GeminiFinish(false)
            end
        end
        T.MakeDraggable(f, 44)
    end
    -- Новое открытие: поколение +1, старые колбэки протухают
    f.GeminiGen = (f.GeminiGen or 0) + 1
    local myGen = f.GeminiGen
    f.GeminiTitle = title or ""
    f.GeminiDone = false
    local entry = f.GeminiEntry
    entry.OnChange = nil
    entry:SetNumeric(isNumeric and true or false)
    entry:SetText(tostring(initial or ""))
    entry:RequestFocus()
    entry:SelectAllText()
    local function finish(ok, val)
        if f.GeminiGen ~= myGen or f.GeminiDone then return end
        f.GeminiDone = true
        if ok and onConfirm then onConfirm(val) end
        if not ok and onCancel then onCancel() end
        local fadeCvC = GetConVar("geminibots_menu_fade")
        if fadeCvC and not fadeCvC:GetBool() then
            f:Remove()
        else
            f:AlphaTo(0, 0.15, 0, function()
                if IsValid(f) and f.GeminiGen == myGen then f:Remove() end
            end)
        end
    end
    f.GeminiFinish = finish
    entry.OnEnter = function(self) finish(true, self:GetValue()) end
    entry.OnChange = function(self)
        if onLive then onLive(self:GetValue()) end
    end
    f.GeminiOk.DoClick = function() finish(true, entry:GetValue()) end
    local cancelLabel = GeminiBots.LangStr{
        ru = "Отмена", uk = "Скасувати", es = "Cancelar",
        pt = "Cancelar", en = "Cancel" }
    f.GeminiNo.btnLabel = cancelLabel
    f.GeminiNo.DoClick = function() finish(false) end
    gui.EnableScreenClicker(false)
    f:MakePopup()
    f:MoveToFront()
    f:SetVisible(true)
    local fadeCvD = GetConVar("geminibots_menu_fade")
    if not fadeCvD or fadeCvD:GetBool() then
        f:SetAlpha(0)
        f:AlphaTo(255, 0.18, 0)
    else
        f:SetAlpha(255)
    end
    return f
end
function T.MakeDraggable(frame, headerH)
    headerH = headerH or 46
    frame:SetDraggable(false)
    frame.GeminiDrag = nil
    function frame:OnMousePressed(code)
        if code == MOUSE_LEFT then
            local _, y = self:CursorPos()
            if y ~= nil and y < (self.GeminiHeaderHeight or headerH) then
                self.GeminiDrag = { x = gui.MouseX() - self:GetX(), y = gui.MouseY() - self:GetY() }
                self:MouseCapture(true)
            end
        end
    end
    function frame:OnMouseReleased(code)
        if code == MOUSE_LEFT and self.GeminiDrag then
            self.GeminiDrag = nil
            self:MouseCapture(false)
        end
    end
    local OldThink = frame.Think
    function frame:Think()
        if OldThink then OldThink(self) end
        if self.GeminiDrag then
            if input.IsMouseDown(MOUSE_LEFT) then
                self:SetPos(gui.MouseX() - self.GeminiDrag.x, gui.MouseY() - self.GeminiDrag.y)
                -- За экран не утащить: шапка обязана остаться доступной
                T.ClampToScreen(self)
            else
                self.GeminiDrag = nil
                self:MouseCapture(false)
            end
        end
    end
end

-- Держать окно в пределах экрана (шапка всегда доступна для захвата)
function T.ClampToScreen(frame)
    if not IsValid(frame) then return end
    local w, h = frame:GetSize()
    local x, y = frame:GetPos()
    x = math.Clamp(x, -w + 140, ScrW() - 140)
    y = math.Clamp(y, 0, math.max(0, ScrH() - 60))
    frame:SetPos(x, y)
end
local WINPOS_FILE = "geminibots/ui_pos.json"

function T.SaveWinPos(key, frame)
    if not IsValid(frame) then return end
    local x, y = frame:GetPos()
    local all = {}
    if file.Exists(WINPOS_FILE, "DATA") then
        all = util.JSONToTable(file.Read(WINPOS_FILE, "DATA") or "") or {}
    end
    if not istable(all) then all = {} end
    all[key] = { x = x, y = y }
    file.Write(WINPOS_FILE, util.TableToJSON(all))
end

function T.LoadWinPos(key, frame)
    if not IsValid(frame) then return end
    if not file.Exists(WINPOS_FILE, "DATA") then
        frame:Center()
        return
    end
    local all = util.JSONToTable(file.Read(WINPOS_FILE, "DATA") or "")
    if not istable(all) or not istable(all[key]) then
        frame:Center()
        return
    end
    local x = math.Clamp(all[key].x or 0, 0, math.max(0, ScrW() - 200))
    local y = math.Clamp(all[key].y or 0, 0, math.max(0, ScrH() - 100))
    frame:SetPos(x, y)
    -- Позиция могла сохраниться с другого разрешения: втягиваем обратно
    T.ClampToScreen(frame)
end
