GeminiBots = GeminiBots or {}

local catalog, transfer, chunks = {}, -1, {}
local function L(t) return GeminiBots.LangStr(t) end
local labels = {
    title = {ru = "Каталог энтити", uk = "Каталог ентіті", es = "Catálogo de entidades", pt = "Catálogo de entidades", en = "Entity catalog"},
    search = {ru = "Поиск", uk = "Пошук", es = "Buscar", pt = "Buscar", en = "Search"},
    searchHint = {ru = "Поиск по имени, классу и категории...", uk = "Пошук за назвою, класом і категорією...", es = "Buscar nombre, clase y categoría...", pt = "Buscar nome, classe e categoria...", en = "Search name, class or category..."},
    all = {ru = "Все категории", uk = "Усі категорії", es = "Todas las categorías", pt = "Todas as categorias", en = "All categories"},
    help = {ru = "Отмеченные энтити добавляются в пул спавна ботов. Расходники по потребности настраиваются отдельно.", uk = "Позначені ентіті додаються до пулу спавну ботів. Витратні предмети налаштовуються окремо.", es = "Las entidades marcadas se añaden al grupo de bots. Los suministros se configuran aparte.", pt = "Entidades marcadas entram no grupo dos bots. Suprimentos são configurados separadamente.", en = "Checked entities join the bot spawn pool. Need-based supplies are configured separately."},
}

local function CloseEntities(frame)
    if not IsValid(frame) then return end
    GeminiBots.Theme.SaveWinPos("entities", frame)
    GeminiBots.EntitiesFrame = nil
    local fade = GetConVar("geminibots_menu_fade")
    local remove = function()
        if IsValid(frame) then frame:Remove() end
    end
    if fade and fade:GetBool() then frame:AlphaTo(0, 0.15, 0, remove) else remove() end
    if not IsValid(GeminiBots.SettingsFrame) and not IsValid(GeminiBots.ArsenalFrame) then
        gui.EnableScreenClicker(false)
    end
end

function GeminiBots.OpenEntities()
    if IsValid(GeminiBots.EntitiesFrame) then
        GeminiBots.EntitiesFrame:MoveToFront()
        return GeminiBots.EntitiesFrame
    end

    local T = GeminiBots.Theme
    local frame = vgui.Create("DFrame")
    GeminiBots.EntitiesFrame = frame
    frame:SetTitle("")
    frame:DockPadding(0, 0, 0, 0)
    frame:ShowCloseButton(false)
    frame:SetSize(math.min(ScrW() * 0.9, T.SZ(900)), math.min(ScrH() * 0.9, T.SZ(650)))
    frame:Center()
    T.LoadWinPos("entities", frame)
    frame:SetMouseInputEnabled(true)
    frame:SetKeyboardInputEnabled(false)
    gui.EnableScreenClicker(true)
    T.MakeDraggable(frame, 46)
    frame.OnRemove = function(self)
        T.SaveWinPos("entities", self)
        if GeminiBots.EntitiesFrame == self then GeminiBots.EntitiesFrame = nil end
    end

    local fade = GetConVar("geminibots_menu_fade")
    if not fade or fade:GetBool() then
        frame:SetAlpha(0)
        frame:AlphaTo(255, 0.18, 0)
    end

    function frame:Paint(w, h)
        T.DrawBlur(self)
        local c = T.Corner()
        T.RBox(0, 0, w, h, c, T.Colors.bg)
        T.RBoxEx(c, 0, 0, w, 46, T.Colors.header, true, true, false, false)
        T.DrawSpaced(L(labels.title), "GeminiTitle", 16, 23,
            T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local close = vgui.Create("DButton", frame)
    close:SetText("")
    close:SetSize(46, 46)
    close.hover = 0
    close.Paint = function(self, w, h)
        self.hover = Lerp(FrameTime() * 12, self.hover or 0, self:IsHovered() and 1 or 0)
        T.RBoxEx(T.Corner(), 0, 0, w, h, ColorAlpha(T.Colors.red, self.hover * 255), false, true, false, false)
        draw.SimpleText("✕", "GeminiTitle", w / 2, h / 2,
            T.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() T.ClickSound() CloseEntities(frame) end
    frame.PerformLayout = function(self)
        close:SetPos(self:GetWide() - close:GetWide(), 0)
    end
    close:SetPos(frame:GetWide() - close:GetWide(), 0)

    local body = vgui.Create("DPanel", frame)
    body:Dock(FILL)
    body:DockMargin(10, 52, 10, 10)
    body.Paint = function() end

    local help = T.MutedLabel(body, L(labels.help))
    help:DockMargin(0, 0, 0, 6)

    local controls = vgui.Create("DPanel", body)
    controls:Dock(TOP)
    controls:SetTall(T.SZ(34))
    controls:DockMargin(0, 0, 0, 8)
    controls.Paint = function() end

    local search = vgui.Create("DButton", controls)
    search:Dock(LEFT)
    search:SetWide(T.SZ(300))
    search:SetText("")
    search.Value = ""
    search.Placeholder = L(labels.searchHint)
    search.Paint = function(self, w, h)
        local text = self.Value ~= "" and self.Value or self.Placeholder
        local color = self.Value ~= "" and T.Colors.text or T.Colors.muted
        T.RBox(0, 0, w, h, math.min(T.Corner(), math.floor(h / 2)), T.Colors.input)
        draw.SimpleText(text, "GeminiText", 10, h / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local category = vgui.Create("DComboBox", controls)
    category:Dock(FILL)
    category:DockMargin(8, 0, 0, 0)
    category:SetSortItems(false)
    T.StyleComboFace(category)

    local scroll = vgui.Create("DScrollPanel", body)
    scroll:Dock(FILL)
    T.SmoothScroll(scroll)

    local selected = ""
    local function rebuild()
        scroll:Clear()
        local query = T.SearchLower(search.Value or "")
        local admin = IsValid(LocalPlayer()) and (LocalPlayer():IsAdmin() or LocalPlayer():IsSuperAdmin() or game.SinglePlayer())
        for _, entry in ipairs(catalog) do
            local haystack = T.SearchLower(tostring(entry.name or "") .. " " .. tostring(entry.id or "") .. " " .. tostring(entry.category or ""))
            if (selected == "" or entry.category == selected) and string.find(haystack, query, 1, true) then
                local row = vgui.Create("DButton", scroll)
                row:Dock(TOP)
                row:DockMargin(0, 0, 8, 5)
                row:SetTall(T.SZ(34))
                row:SetText("")
                row.Entry = entry
                row:SetTooltip(entry.id)
                row.Paint = function(self, w, h)
                    local bg = self:IsHovered() and T.Colors.row or T.Colors.card
                    T.RBox(0, 0, w, h, T.Corner(), bg)
                    local mark = entry.active and "✓" or ""
                    draw.SimpleText(mark, "GeminiText", 12, h / 2, T.Colors.accent,
                        TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(tostring(entry.name or entry.id or "") .. "  [" .. tostring(entry.id or "") .. "] · " .. tostring(entry.category or ""),
                        "GeminiSmall", 38, h / 2, T.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                row:SetEnabled(admin)
                row.DoClick = function()
                    if not admin then return end
                    entry.active = not entry.active
                    net.Start("GeminiBots_SetEntity")
                    net.WriteString(entry.id)
                    net.WriteBool(entry.active)
                    net.SendToServer()
                    row:InvalidateLayout(true)
                end
            end
        end
    end

    function frame:RefreshCatalog()
        local categories = {}
        for _, entry in ipairs(catalog) do categories[entry.category] = true end
        category:Clear()
        category:AddChoice(L(labels.all), "", selected == "")
        local keys = {}
        for key in pairs(categories) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do category:AddChoice(key, key, key == selected) end
        rebuild()
    end

    search.DoClick = function()
        T.ClickSound()
        local old = search.Value or ""
        T.AskText(L(labels.search), old, false, nil, function(value)
            search.Value = string.Trim(value or "")
            rebuild()
        end, function()
            search.Value = old
            rebuild()
        end)
    end
    search.DoRightClick = function() search.Value = "" rebuild() end
    category.OnSelect = function(_, _, _, value)
        selected = value or ""
        rebuild()
    end

    function frame:ApplyLang()
        help:SetText(L(labels.help))
        search.Placeholder = L(labels.searchHint)
        self:RefreshCatalog()
    end
    function frame:Relayout()
        self:SetSize(math.min(ScrW() * 0.9, T.SZ(900)), math.min(ScrH() * 0.9, T.SZ(650)))
        controls:SetTall(T.SZ(34))
        search:SetWide(T.SZ(300))
        self:RefreshCatalog()
        self:InvalidateLayout(true)
    end

    frame:RefreshCatalog()
    net.Start("GeminiBots_RequestEntities")
    net.SendToServer()
    return frame
end

net.Receive("GeminiBots_Entities", function()
    local id, total, index, length = net.ReadUInt(16), net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(16)
    local chunk = net.ReadData(length)
    if total < 1 or index < 1 or index > total then return end
    if transfer ~= id then transfer, chunks = id, {} end
    chunks[index] = chunk
    for i = 1, total do if not chunks[i] then return end end
    catalog = util.JSONToTable(util.Decompress(table.concat(chunks)) or "") or {}
    chunks = {}
    if IsValid(GeminiBots.EntitiesFrame) then GeminiBots.EntitiesFrame:RefreshCatalog() end
end)

concommand.Add("geminibots_entities_menu", GeminiBots.OpenEntities)
