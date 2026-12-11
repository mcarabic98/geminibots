--[[
    GeminiBots - Arsenal Browser (Client)
    Отдельное окно выбора оружия: скан установленного, поиск, фильтры по пакам.
    Неустановленное из weapons.txt скрыто по умолчанию.
]]--

GeminiBots = GeminiBots or {}
GeminiBots.CachedArsenal = GeminiBots.CachedArsenal or {}
GeminiBots.ArsenalFrame = GeminiBots.ArsenalFrame or nil

local function RequestArsenal(includeMissing)
    net.Start("GeminiBots_RequestArsenal")
    net.WriteBool(includeMissing == true)
    net.SendToServer()
end

function GeminiBots.RequestArsenal(includeMissing)
    RequestArsenal(includeMissing)
end

local function SendToggle(class, active)
    net.Start("GeminiBots_ToggleWeapon")
    net.WriteString(class)
    net.WriteBool(active)
    net.SendToServer()
end

local function SendBulk(list)
    net.Start("GeminiBots_BulkWeapons")
    net.WriteTable(list)
    net.SendToServer()
end

-- Прием чанков Арсенала (см. SendBigTable на сервере): склейка по transferId
local arsenalTransferId = -1
local arsenalChunks = {}

net.Receive("GeminiBots_ReceiveArsenal", function()
    local tid = net.ReadUInt(16)
    local total = net.ReadUInt(8)
    local index = net.ReadUInt(8)
    local chunk = net.ReadData(net.ReadUInt(16))

    if tid ~= arsenalTransferId then
        arsenalTransferId = tid
        arsenalChunks = {}
    end
    arsenalChunks[index] = chunk

    for i = 1, total do
        if not arsenalChunks[i] then return end -- ждем остальные куски
    end

    local json = util.Decompress(table.concat(arsenalChunks))
    arsenalChunks = {}
    if not json then return end

    GeminiBots.CachedArsenal = util.JSONToTable(json) or {}
    if IsValid(GeminiBots.ArsenalFrame) then
        GeminiBots.ArsenalFrame:RefreshList()
    end
end)

-- Локализация заголовков окна берется вживую из GeminiBots.LangStr

-- Подписи типов оружия для фильтров и строк
local WTYPE_RU = {
    All = "Все", rifle = "Винтовки", smg = "ПП", pistol = "Пистолеты",
    shotgun = "Дробовики", sniper = "Снайперки", mg = "Пулеметы",
    melee = "Рукопашка", grenade = "Гранаты", tactical = "Тактика",
    special = "Спец.", other = "Другое"
}
local WTYPE_EN = {
    All = "All", rifle = "Rifles", smg = "SMGs", pistol = "Pistols",
    shotgun = "Shotguns", sniper = "Snipers", mg = "MGs",
    melee = "Melee", grenade = "Grenades", tactical = "Tactical",
    special = "Special", other = "Other"
}
local WTYPE_UK = {
    All = "Усі", rifle = "Гвинтівки", smg = "ПП", pistol = "Пістолети",
    shotgun = "Дробовики", sniper = "Снайперки", mg = "Кулемети",
    melee = "Рукопаш", grenade = "Гранати", tactical = "Тактика",
    special = "Спец.", other = "Інше"
}
local WTYPE_ES = {
    All = "Todas", rifle = "Fusiles", smg = "SMG", pistol = "Pistolas",
    shotgun = "Escopetas", sniper = "Francotiradoras", mg = "Ametralladoras",
    melee = "Cuerpo a cuerpo", grenade = "Granadas", tactical = "Tácticas",
    special = "Especiales", other = "Otras"
}
local WTYPE_PT = {
    All = "Todas", rifle = "Fuzis", smg = "SMGs", pistol = "Pistolas",
    shotgun = "Escopetas", sniper = "Snipers", mg = "Metralhadoras",
    melee = "Corpo a corpo", grenade = "Granadas", tactical = "Táticas",
    special = "Especiais", other = "Outras"
}

local WTYPE_BY_LANG = {
    ru = WTYPE_RU, uk = WTYPE_UK, es = WTYPE_ES, pt = WTYPE_PT, en = WTYPE_EN
}

local function TypeLabel(key, lang)
    local t = WTYPE_BY_LANG[lang or GeminiBots.GetMenuLang()] or WTYPE_EN
    return t[key] or key
end

-- Обрезка с многоточием: классы длинные, колонка узкая.
-- Кэшируется вызывающим (ширина известна только в Paint)
local function Ellipsize(txt, font, maxW)
    txt = tostring(txt or "")
    surface.SetFont(font)
    if surface.GetTextSize(txt) <= maxW then return txt end
    local out = ""
    pcall(function()
        for _, code in utf8.codes(txt) do
            local cand = out .. utf8.char(code)
            if surface.GetTextSize(cand .. "…") > maxW then return end
            out = cand
        end
    end)
    if out == "" then
        out = string.sub(txt, 1, math.max(1, math.floor(#txt / 2)))
        while #out > 1 and surface.GetTextSize(out .. "…") > maxW do
            out = string.sub(out, 1, #out - 1)
        end
    end
    return out .. "…"
end

-- Стилизованная кнопка: текст храним в поле, нативный гасим, иначе двоится.
-- Смена языка идет через тот же SetText.
local function StyleBtn(b, tall)
    local T = GeminiBots.Theme
    if tall then b:SetTall(tall) end
    b.hover = 0
    local NativeSetText = b.SetText
    b.btnText = b:GetText()
    function b:SetText(t) self.btnText = tostring(t or "") end
    NativeSetText(b, "")
    function b:Paint(w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        local c = T.Corner()
        -- Плавный переход цвета, а не резкий скачок
        local bgc = T.Mix(T.Colors.accentDk, T.Colors.accent, self.hover or 0)
        GeminiBots.Theme.RBox(0, 0, w, h, c, bgc)
        local txt = self.btnText or ""
        if txt ~= "" then
            GeminiBots.Theme.DrawSpaced(txt, "GeminiText", w / 2, h / 2,
                T.ContrastColor(bgc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1)
        end
    end
    local OldClick = b.DoClick
    b.DoClick = function(self, ...)
        GeminiBots.Theme.ClickSound()
        if OldClick then return OldClick(self, ...) end
    end
    return b
end

function GeminiBots.OpenArsenal()
    if IsValid(GeminiBots.ArsenalFrame) then
        GeminiBots.ArsenalFrame:SetMouseInputEnabled(true)
        GeminiBots.ArsenalFrame:SetKeyboardInputEnabled(false)
        -- Позиция из сохранения (как при первом открытии), а не центр:
        -- Center затирал позицию, которую игрок выбрал сам
        GeminiBots.Theme.LoadWinPos("arsenal", GeminiBots.ArsenalFrame)
        gui.EnableScreenClicker(true)
        RequestArsenal(GeminiBots.ArsenalFrame.ShowMissing)
        return GeminiBots.ArsenalFrame
    end

    local T = GeminiBots.Theme
    -- Строка по языку меню: { ru=..., uk=..., es=..., pt=..., en=... }
    local function L(t) return GeminiBots.LangStr(t) end
    local frame = vgui.Create("DFrame")
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetSize(math.min(ScrW() * 0.95, T.SZ(880)),
        math.min(ScrH() * 0.9, T.SZ(620)))
    frame:Center()
    T.LoadWinPos("arsenal", frame)
    -- Как настройки: мышь окну, клавиатура игре (печать через диалог)
    frame:SetMouseInputEnabled(true)
    frame:SetKeyboardInputEnabled(false)
    gui.EnableScreenClicker(true)
    T.MakeDraggable(frame, 46)

    local fadeCvA = GetConVar("geminibots_menu_fade")
    if not fadeCvA or fadeCvA:GetBool() then
        frame:SetAlpha(0)
        frame:AlphaTo(255, 0.18, 0)
    end

    function frame:Paint(w, h)
        T.DrawBlur(self)
        local c = T.Corner()
        T.RBox(0, 0, w, h, c, T.Colors.bg)
        T.RBoxEx(c, 0, 0, w, 46, T.Colors.header, true, true, false, false)
        GeminiBots.Theme.DrawSpaced(L{
            ru = "Арсенал", uk = "Арсенал", es = "Arsenal",
            pt = "Arsenal", en = "Arsenal" },
            "GeminiTitle", 16, 23, T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetText("")
    closeBtn:SetSize(46, 46)
    closeBtn:SetPos(880 - 46, 0)
    closeBtn.hover = 0
    function closeBtn:Paint(w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        T.RBoxEx(T.Corner(), 0, 0, w, h,
            ColorAlpha(T.Colors.red, self.hover * 255), false, true, false, false)
        draw.SimpleText("✕", "GeminiTitle", w / 2, h / 2,
            T.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        T.ClickSound()
        T.SaveWinPos("arsenal", frame)
        GeminiBots.ArsenalFrame = nil
        -- Арсенал отдельно от настроек: курсор возвращаем игре
        if not IsValid(GeminiBots.SettingsFrame) then
            gui.EnableScreenClicker(false)
        end
        local fadeCvC = GetConVar("geminibots_menu_fade")
        if fadeCvC and not fadeCvC:GetBool() then
            if IsValid(frame) then frame:Remove() end
            return
        end
        frame:AlphaTo(0, 0.15, 0, function()
            if IsValid(frame) then frame:Remove() end
        end)
    end

    frame.ShowMissing = false
    frame.OnlyEnabled = false
    frame.PackFilter = "All"
    frame.TypeFilter = "All"
    frame.SearchText = ""

    GeminiBots.ArsenalFrame = frame
    frame.OnRemove = function(self)
        if GeminiBots.ArsenalFrame == self then GeminiBots.ArsenalFrame = nil end
    end
    frame.GeminiLangFns = {}

    -- Подписи обновляются сменой языка из окна настроек
    local function OnLang(apply)
        table.insert(frame.GeminiLangFns, apply)
        local ok = pcall(apply)
    end

    function frame:ApplyLang()
        for _, fn in ipairs(self.GeminiLangFns or {}) do
            pcall(fn)
        end
        if self.RefreshList then self:RefreshList() end
    end

    -- Шапка в два ряда: сверху поиск с фильтрами, снизу галки
    local top = vgui.Create("DPanel", frame)
    top:Dock(TOP)
    top:SetTall(96)
    top:DockMargin(4, 50, 4, 4)
    top.Paint = function() end

    local row1 = vgui.Create("DPanel", top)
    row1:Dock(TOP)
    row1:SetTall(44)
    row1.Paint = function() end

    local row2 = vgui.Create("DPanel", top)
    row2:Dock(TOP)
    row2:SetTall(36)
    row2:DockMargin(0, 6, 0, 0)
    row2.Paint = function() end

    -- Поиск: как везде — клик открывает диалог ввода (полям фокус не дают,
    -- печатать прямо в поле нельзя). Раскрашено под поле ввода, но это
    -- кнопка: нередактируемый DTextEntry клик не отдавал, диалог не открывался
    local search = vgui.Create("DButton", row1)
    search:Dock(LEFT)
    search:SetWide(240)
    search:SetText("")
    search.hover = 0
    search.GeminiValue = ""
    -- Плейсхолдер сразу по языку: до первого переключения языка он был
    -- жестко русским и в английском интерфейсе
    search.GeminiPlaceholder = L{
        ru = "Поиск по классу или названию...", uk = "Пошук за класом або назвою...",
        es = "Buscar por clase o nombre...", pt = "Buscar por classe ou nome...",
        en = "Search class or name..." }
    function search:Paint(w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        T.RBox(0, 0, w, h, math.min(T.Corner(), math.floor(h / 2)),
            T.Mix(T.Colors.input, T.Colors.accentDk, (self.hover or 0) * 0.5))
        local txt = self.GeminiValue
        local col = T.Colors.text
        if not txt or txt == "" then
            txt = self.GeminiPlaceholder or ""
            col = T.Colors.muted
        end
        local ok, l = pcall(utf8.len, txt)
        if ok and l and l > 28 then
            local _, pos = pcall(utf8.offset, txt, 29)
            if pos then txt = string.sub(txt, 1, pos - 1) .. "…" end
        end
        draw.SimpleText(txt, "GeminiText", 10, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    OnLang(function()
        if IsValid(search) then
            search.GeminiPlaceholder = L{
                ru = "Поиск по классу или названию...", uk = "Пошук за класом або назвою...",
                es = "Buscar por clase o nombre...", pt = "Buscar por classe ou nome...",
                en = "Search class or name..." }
        end
    end)
    search.DoClick = function()
        T.ClickSound()
        local old = search.GeminiValue or ""
        T.AskText(L{
            ru = "Поиск", uk = "Пошук", es = "Buscar",
            pt = "Buscar", en = "Search" }, old, false,
            function(v)
                search.GeminiValue = v or ""
                frame.SearchText = string.lower(v or "")
                frame:RefreshList()
            end,
            function(v)
                search.GeminiValue = v or ""
                frame.SearchText = string.lower(v or "")
                frame:RefreshList()
            end,
            function()
                search.GeminiValue = old
                frame.SearchText = string.lower(old)
                frame:RefreshList()
            end)
    end

    -- Подписи «Все паки» / «Все типы» — значения по умолчанию списков
    local function AllPacksLabel()
        return L{
            ru = "Все паки", uk = "Усі паки", es = "Todos los packs",
            pt = "Todos os pacotes", en = "All packs" }
    end
    local function AllTypesLabel()
        return L{
            ru = "Все типы", uk = "Усі типи", es = "Todos los tipos",
            pt = "Todos os tipos", en = "All types" }
    end

    -- Фильтр паков: пункты строятся из данных сервера (SWCS и др. подхватятся сами)
    local packBox = vgui.Create("DComboBox", row1)
    frame.PackBox = packBox
    packBox:Dock(LEFT)
    packBox:SetWide(150)
    packBox:DockMargin(8, 0, 0, 0)
    packBox:SetValue(AllPacksLabel())
    packBox:AddChoice(AllPacksLabel(), "All")
    T.StyleComboFace(packBox)
    packBox.OnSelect = function(_, _, _, key)
        frame.PackFilter = key or "All"
        frame:RefreshList()
    end

    -- Фильтр типов оружия (винтовки, ПП, ...): тоже из данных сервера
    local typeBox = vgui.Create("DComboBox", row1)
    frame.TypeBox = typeBox
    typeBox:Dock(LEFT)
    typeBox:SetWide(150)
    typeBox:DockMargin(8, 0, 0, 0)
    typeBox:SetValue(AllTypesLabel())
    typeBox:AddChoice(AllTypesLabel(), "All")
    T.StyleComboFace(typeBox)
    typeBox.OnSelect = function(_, _, _, key)
        frame.TypeFilter = key or "All"
        frame:RefreshList()
    end

    local chkEnabled = vgui.Create("DCheckBoxLabel", row2)
    chkEnabled:Dock(LEFT)
    chkEnabled:DockMargin(0, 0, 0, 0)
    chkEnabled:SetFont("GeminiText")
    chkEnabled:SetTextColor(T.Colors.muted)    OnLang(function()
        if IsValid(chkEnabled) then
            chkEnabled:SetText(L{
                ru = "Только включённые", uk = "Лише увімкнені",
                es = "Solo activadas", pt = "Somente ativas", en = "Enabled only" })
        end
    end)
    chkEnabled:SetValue(0)
    chkEnabled.OnChange = function(_, val)
        frame.OnlyEnabled = val
        frame:RefreshList()
    end

    local chkMissing = vgui.Create("DCheckBoxLabel", row2)
    chkMissing:Dock(LEFT)
    chkMissing:DockMargin(24, 0, 0, 0)
    chkMissing:SetFont("GeminiText")
    chkMissing:SetTextColor(T.Colors.muted)
    OnLang(function()
        if IsValid(chkMissing) then
            chkMissing:SetText(L{
                ru = "Показать отсутствующие", uk = "Показати відсутні",
                es = "Mostrar no instaladas", pt = "Mostrar não instaladas",
                en = "Show missing" })
            chkMissing:SetTooltip(L{
                ru = "Записи из weapons.txt, которых нет на сервере",
                uk = "Записи з weapons.txt, яких немає на сервері",
                es = "Entradas de weapons.txt no instaladas en el servidor",
                pt = "Entradas do weapons.txt não instaladas no servidor",
                en = "weapons.txt entries not installed" })
        end
    end)
    chkMissing:SetValue(0)
    chkMissing.OnChange = function(_, val)
        frame.ShowMissing = val
        RequestArsenal(val)
    end

    local btnRescan = vgui.Create("DButton", row1)
    btnRescan:Dock(LEFT)
    btnRescan:SetWide(110)
    btnRescan:DockMargin(8, 0, 0, 0)
    OnLang(function()
        if IsValid(btnRescan) then
            btnRescan:SetText(L{
                ru = "Скан", uk = "Скан", es = "Escanear",
                pt = "Escanear", en = "Rescan" })
        end
    end)
    btnRescan.DoClick = function()
        RequestArsenal(frame.ShowMissing)
    end
    StyleBtn(btnRescan, 36)

    -- Средняя панель: счетчик слева, массовые действия справа —
    -- одна пара небольшими кнопками (вкл/выкл всё видимое в списке)
    local mid = vgui.Create("DPanel", frame)
    mid:Dock(TOP)
    mid:SetTall(34)
    mid:DockMargin(4, 0, 4, 6)
    mid.Paint = function() end

    local countLabel = vgui.Create("DLabel", mid)
    countLabel:Dock(LEFT)
    countLabel:SetWide(340)
    countLabel:SetText("")
    countLabel:SetFont("GeminiSmall")
    countLabel:SetTextColor(T.Colors.muted)
    countLabel:SetContentAlignment(4)
    frame.CountLabel = countLabel

    -- Цвета статичных подписей SetTextColor копирует один раз: при смене
    -- темы без этой строки оставался старый цвет (применяем через ApplyLang)
    OnLang(function()
        if IsValid(countLabel) then countLabel:SetTextColor(T.Colors.muted) end
        if IsValid(chkEnabled) then
            chkEnabled:SetTextColor(T.Colors.muted)
            chkEnabled:SizeToContents()
        end
        if IsValid(chkMissing) then
            chkMissing:SetTextColor(T.Colors.muted)
            chkMissing:SizeToContents()
        end
    end)

    local bulkButtons = {}
    local function BulkBtn(texts, tips, active)
        local b = vgui.Create("DButton", mid)
        b:Dock(RIGHT)
        b:SetWide(130)
        b:DockMargin(6, 0, 0, 0)
        b:SetText(L(texts))
        OnLang(function()
            if IsValid(b) then
                b:SetText(L(texts))
                T.Tooltip(b, L(tips))
            end
        end)
        T.Tooltip(b, L(tips))
        b.DoClick = function()
            local visible = frame:GetVisibleClasses()
            if #visible == 0 then return end
            local payload = {}
            for _, class in ipairs(visible) do
                table.insert(payload, { class = class, active = active })
            end
            SendBulk(payload)
        end
        StyleBtn(b, 24)
        bulkButtons[#bulkButtons + 1] = b
        return b
    end

    BulkBtn({
        ru = "Вкл. видимые", uk = "Увімк. видимі", es = "Activar visibles",
        pt = "Ativar visíveis", en = "Enable visible" }, {
        ru = "Включить всё видимое в списке", uk = "Увімкнути все видиме у списку",
        es = "Activar todo lo visible en la lista", pt = "Ativar tudo que está visível na lista",
        en = "Enable all listed" }, true)
    BulkBtn({
        ru = "Выкл. видимые", uk = "Вимк. видимі", es = "Desactivar visibles",
        pt = "Desativar visíveis", en = "Disable visible" }, {
        ru = "Выключить всё видимое в списке", uk = "Вимкнути все видиме у списку",
        es = "Desactivar todo lo visible en la lista", pt = "Desativar tudo que está visível na lista",
        en = "Disable all listed" }, false)

    -- Список
    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(4, 4, 4, 4)
    T.SmoothScroll(scroll)
    frame.ListPanel = scroll

    function frame:GetFilteredData()
        local out = {}
        local q = self.SearchText or ""
        for _, e in ipairs(GeminiBots.CachedArsenal or {}) do
            if self.PackFilter ~= "All" and e.pack ~= self.PackFilter then continue end
            if (self.TypeFilter or "All") ~= "All" and (e.wtype or "other") ~= self.TypeFilter then continue end
            if self.OnlyEnabled and not e.active then continue end
            if q ~= "" then
                local hay = string.lower((e.class or "") .. " " .. (e.name or ""))
                if not string.find(hay, q, 1, true) then continue end
            end
            -- Лишнее прячем и на клиенте, на случай старого кеша
            if e.available == false and not self.ShowMissing then continue end
            table.insert(out, e)
        end
        return out
    end

    function frame:GetVisibleClasses()
        local classes = {}
        for _, e in ipairs(self:GetFilteredData()) do
            if e.available ~= false then
                table.insert(classes, e.class)
            end
        end
        return classes
    end

    -- Перестроить пункты фильтров пак/тип из загруженных данных
    function frame:RefreshFilters()
        local packs, pset = {}, {}
        local types, tset = {}, {}
        for _, e in ipairs(GeminiBots.CachedArsenal or {}) do
            if e.pack and not pset[e.pack] then
                pset[e.pack] = true
                table.insert(packs, e.pack)
            end
            local wt = e.wtype or "other"
            if not tset[wt] then
                tset[wt] = true
                table.insert(types, wt)
            end
        end
        table.sort(packs)
        table.sort(types)
        if IsValid(self.PackBox) then
            self.PackBox:Clear()
            self.PackBox:AddChoice(AllPacksLabel(), "All")
            for _, p in ipairs(packs) do self.PackBox:AddChoice(p, p) end
            self.PackBox:SetValue(self.PackFilter == "All" and AllPacksLabel()
                or (self.PackFilter or "All"))
        end
        if IsValid(self.TypeBox) then
            self.TypeBox:Clear()
            self.TypeBox:AddChoice(AllTypesLabel(), "All")
            for _, t in ipairs(types) do self.TypeBox:AddChoice(TypeLabel(t), t) end
            self.TypeBox:SetValue(self.TypeFilter == "All" and AllTypesLabel()
                or TypeLabel(self.TypeFilter or "other"))
        end
    end

    function frame:RefreshList()
        if not IsValid(self.ListPanel) then return end
        local bar = self.ListPanel:GetVBar()
        local scrollY = IsValid(bar) and bar:GetScroll() or 0
        self:RefreshFilters()
        self.ListPanel:Clear()

        local data = self:GetFilteredData()

        local enabledCount = 0
        for _, e in ipairs(GeminiBots.CachedArsenal or {}) do
            if e.active and e.available ~= false then enabledCount = enabledCount + 1 end
        end

        if IsValid(self.CountLabel) then
            self.CountLabel:SetText(L{
                ru = string.format("Показано: %d/%d · Вкл: %d", #data, #(GeminiBots.CachedArsenal or {}), enabledCount),
                uk = string.format("Показано: %d/%d · Увімк: %d", #data, #(GeminiBots.CachedArsenal or {}), enabledCount),
                es = string.format("Mostradas: %d/%d · Activas: %d", #data, #(GeminiBots.CachedArsenal or {}), enabledCount),
                pt = string.format("Mostradas: %d/%d · Ativas: %d", #data, #(GeminiBots.CachedArsenal or {}), enabledCount),
                en = string.format("Shown: %d/%d · On: %d", #data, #(GeminiBots.CachedArsenal or {}), enabledCount) })
        end

        for _, e in ipairs(data) do
            local entry = e
            local lang = GeminiBots.GetMenuLang()

            -- Плоская строка колонками: галка | пак | название | тип | класс.
            -- Включенность показывает цветная галка, статус — цвет названия
            local row = vgui.Create("DPanel", self.ListPanel)
            row:Dock(TOP)
            row:SetTall(T.SZ(26))
            row.Paint = function(_, w, h)
                surface.SetDrawColor(T.Colors.border)
                surface.DrawRect(0, h - 1, w, 1)
            end

            local statusColor
            if entry.available == false or entry.broken then
                statusColor = T.Colors.red
            elseif entry.compatible == false then
                statusColor = Color(204, 148, 64)
            end

            -- Цветная галка: акцентный квадрат с птичкой из линий
            local chk = vgui.Create("DCheckBox", row)
            chk:Dock(LEFT)
            chk:DockMargin(T.SZ(6), 0, 0, 0)
            chk:SetWide(T.SZ(22))
            chk:SetChecked(entry.active == true)
            function chk:Paint(w, h)
                local d = T.SZ(14)
                local x, y = (w - d) / 2, (h - d) / 2
                if self:GetChecked() then
                    T.RBox(x, y, d, d, T.SZ(3), T.Colors.accent)
                    surface.SetDrawColor(T.ContrastColor(T.Colors.accent))
                    surface.DrawLine(x + T.SZ(3), y + T.SZ(7), x + T.SZ(6), y + T.SZ(10))
                    surface.DrawLine(x + T.SZ(6), y + T.SZ(10), x + T.SZ(11), y + T.SZ(4))
                else
                    T.RBox(x, y, d, d, T.SZ(3), T.Colors.input)
                    surface.SetDrawColor(T.Colors.border.r, T.Colors.border.g, T.Colors.border.b, 255)
                    surface.DrawRect(x, y, d, 1)
                    surface.DrawRect(x, y + d - 1, d, 1)
                    surface.DrawRect(x, y, 1, d)
                    surface.DrawRect(x + d - 1, y, 1, d)
                end
            end
            chk.OnChange = function(_, val)
                SendToggle(entry.class, val)
                -- Оптимистично обновляем кеш, чтобы не мигало
                entry.active = val
                if val and not entry.inPool then entry.inPool = true end
                timer.Simple(0.5, function()
                    if IsValid(frame) then frame:RefreshList() end
                end)
            end
            T.Tooltip(row, entry.class)

            -- Название без повтора пака (M9K не двоится) и без скобок:
            -- статус — суффикс через точку, цвет подсвечивает
            local pack = entry.pack or "?"
            local name = entry.name or ""
            local packLow = string.lower(pack)
            if packLow ~= "" and packLow ~= "?"
                and string.sub(string.lower(name), 1, #packLow) == packLow then
                name = string.Trim(string.sub(name, #packLow + 1):gsub("^[%s_%-]+", ""))
            end
            if entry.available == false then
                name = name .. ({
                    ru = " · нет на сервере", uk = " · немає на сервері",
                    es = " · no instalada", pt = " · não instalada",
                    en = " · missing" })[lang or "en"]
            elseif entry.compatible == false then
                name = name .. ({
                    ru = " · не для ботов", uk = " · не для ботів",
                    es = " · no para bots", pt = " · incompatível com bots",
                    en = " · bot-incompatible" })[lang or "en"]
            elseif entry.broken then
                name = name .. ({
                    ru = " · ошибка", uk = " · помилка",
                    es = " · roto", pt = " · com erro",
                    en = " · broken" })[lang or "en"]
            end

            -- Колонки: слева пак, затем название, тип, справа класс.
            -- RIGHT докается раньше — правее; длинные тексты режем с «…»
            if entry.available == false then
                local btnDel = vgui.Create("DButton", row)
                btnDel:Dock(RIGHT)
                btnDel:SetWide(T.SZ(50))
                btnDel:SetText("X")
                btnDel:SetTooltip(L{
                    ru = "Удалить из weapons.txt", uk = "Видалити з weapons.txt",
                    es = "Eliminar de weapons.txt", pt = "Remover do weapons.txt",
                    en = "Remove from weapons.txt" })
                local delClass = entry.class
                btnDel.DoClick = function()
                    net.Start("GeminiBots_RemoveWeapon")
                    net.WriteString(delClass)
                    net.SendToServer()
                end
                StyleBtn(btnDel, T.SZ(22))
            end

            local classL = vgui.Create("DPanel", row)
            classL:Dock(RIGHT)
            classL:DockMargin(T.SZ(8), 0, T.SZ(6), 0)
            classL:SetWide(T.SZ(250))
            classL.GeminiTxt = entry.class or ""
            classL.GeminiForW = nil
            classL.Paint = function(self, w, h)
                if self.GeminiForW ~= w then
                    self.GeminiShown = Ellipsize(self.GeminiTxt, "GeminiSmall", w - 4)
                    self.GeminiForW = w
                end
                draw.SimpleText(self.GeminiShown, "GeminiSmall", w - 2, h / 2,
                    T.Colors.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            local typeL = vgui.Create("DPanel", row)
            typeL:Dock(RIGHT)
            typeL:DockMargin(T.SZ(6), 0, 0, 0)
            typeL:SetWide(T.SZ(86))
            typeL.GeminiTxt = TypeLabel(entry.wtype or "other", lang)
            typeL.Paint = function(self, w, h)
                draw.SimpleText(self.GeminiTxt, "GeminiSmall", 2, h / 2,
                    T.Colors.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local packL = vgui.Create("DPanel", row)
            packL:Dock(LEFT)
            packL:DockMargin(T.SZ(4), 0, T.SZ(2), 0)
            packL:SetWide(T.SZ(76))
            packL.GeminiTxt = pack
            packL.Paint = function(self, w, h)
                draw.SimpleText(self.GeminiTxt, "GeminiSmall", 2, h / 2,
                    T.Colors.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            -- Название последним (FILL): иначе съест ширину колонок
            local nameL = vgui.Create("DPanel", row)
            nameL:Dock(FILL)
            nameL:DockMargin(T.SZ(4), 0, T.SZ(4), 0)
            nameL.GeminiTxt = name
            nameL.GeminiForW = nil
            nameL.Paint = function(self, w, h)
                if self.GeminiForW ~= w then
                    self.GeminiShown = Ellipsize(self.GeminiTxt, "GeminiText", w - 4)
                    self.GeminiForW = w
                end
                draw.SimpleText(self.GeminiShown, "GeminiText", 2, h / 2,
                    statusColor or T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            T.Tooltip(nameL, entry.name or entry.class)
        end
        self.ListPanel:InvalidateLayout(true)
        if IsValid(bar) then
            bar.GeminiTarget = nil
            bar:SetScroll(scrollY)
        end
    end

    -- Relayout the existing controls so search dialogs and owners stay valid.
    function frame:Relayout()
        local x, y = self:GetPos()
        self:SetSize(math.min(ScrW() * 0.95, T.SZ(880)),
            math.min(ScrH() * 0.9, T.SZ(620)))
        self:SetPos(math.Clamp(x, 0, math.max(0, ScrW() - self:GetWide())),
            math.Clamp(y, 0, math.max(0, ScrH() - self:GetTall())))
        closeBtn:SetPos(self:GetWide() - closeBtn:GetWide(), 0)
        top:SetTall(T.SZ(96))
        top:DockMargin(T.SZ(4), 50, T.SZ(4), T.SZ(4))
        row1:SetTall(T.SZ(44))
        row2:SetTall(T.SZ(36))
        row2:DockMargin(0, T.SZ(6), 0, 0)
        search:SetWide(T.SZ(240))
        packBox:SetWide(T.SZ(150))
        packBox:DockMargin(T.SZ(8), 0, 0, 0)
        typeBox:SetWide(T.SZ(150))
        typeBox:DockMargin(T.SZ(8), 0, 0, 0)
        btnRescan:SetWide(T.SZ(110))
        btnRescan:SetTall(T.SZ(36))
        btnRescan:DockMargin(T.SZ(8), 0, 0, 0)
        chkEnabled:SizeToContents()
        chkMissing:SizeToContents()
        chkMissing:DockMargin(T.SZ(24), 0, 0, 0)
        mid:SetTall(T.SZ(34))
        mid:DockMargin(T.SZ(4), 0, T.SZ(4), T.SZ(6))
        countLabel:SetWide(T.SZ(340))
        for _, b in ipairs(bulkButtons) do
            b:SetSize(T.SZ(130), T.SZ(24))
            b:DockMargin(T.SZ(6), 0, 0, 0)
        end
        scroll:DockMargin(T.SZ(4), T.SZ(4), T.SZ(4), T.SZ(4))
        self:InvalidateLayout(true)
    end

    frame:Relayout()
    frame:RefreshList()
    RequestArsenal(frame.ShowMissing)
    return frame
end

concommand.Add("geminibots_weapons_menu", function()
    GeminiBots.OpenArsenal()
end, nil, "Открыть окно Арсенала ботов")
