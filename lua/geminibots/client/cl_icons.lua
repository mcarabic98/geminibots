--[[
    GeminiBots - Lucide Icons & Logo (Client)
    Selected PNGs are cached with mipmaps and tinted when drawn.
    See thirdparty/LUCIDE-LICENSE.txt and thirdparty/PROVENANCE.txt.
]]

GeminiBots = GeminiBots or {}
GeminiBots.Theme = GeminiBots.Theme or {}
local T = GeminiBots.Theme

T.IconMaterials = {
    -- Mipmaps average the 256px source when reduced to small menu sizes.
    cog = Material("geminibots/lucide/settings.png", "smooth mips"),
    gun = Material("geminibots/lucide/crosshair.png", "smooth mips"),
    car = Material("geminibots/lucide/car.png", "smooth mips"),
    bomb = Material("geminibots/lucide/bomb.png", "smooth mips"),
    shield = Material("geminibots/lucide/shield-check.png", "smooth mips"),
    palette = Material("geminibots/lucide/palette.png", "smooth mips"),
    info = Material("geminibots/lucide/info.png", "smooth mips"),
    package = Material("geminibots/lucide/package.png", "smooth mips"),
    puzzle = Material("geminibots/lucide/puzzle.png", "smooth mips"),
    bug = Material("geminibots/lucide/bug.png", "smooth mips"),
    chat = Material("geminibots/lucide/message-circle.png", "smooth mips"),
    logo = Material("geminibots/lucide/user-round.png", "smooth mips"),
}
local materials = T.IconMaterials

-- detail remains accepted for existing callers; PNG details are transparent.
function T.DrawIcon(name, x, y, s, col, detail)
    local mat = materials[name or "cog"]
    if not mat then return end
    -- Keep icon filtering consistent with low client texture settings, too.
    render.PushFilterMin(TEXFILTER.LINEAR)
    render.PushFilterMag(TEXFILTER.LINEAR)
    surface.SetMaterial(mat)
    surface.SetDrawColor(col or color_white)
    surface.DrawTexturedRect(x, y, s, s)
    render.PopFilterMag()
    render.PopFilterMin()
end

function T.IconPanel(parent, name)
    local p = vgui.Create("DPanel", parent)
    local size = T.SZ(20)
    p:SetSize(size, size)
    p:SetMouseInputEnabled(false)
    p:SetKeyboardInputEnabled(false)
    p.GeminiIcon = name or "cog"
    function p:Paint(w, h)
        local par = self:GetParent()
        local foreground = IsValid(par) and par.GeminiForeground or nil
        local col = self.GeminiCol or foreground or T.Colors.text
        local s = math.min(w, h)
        T.DrawIcon(self.GeminiIcon, (w - s) / 2, (h - s) / 2, s, col)
    end
    return p
end

local function LogoHead(x, y, s, col)
    T.DrawIcon("logo", x, y, s, col)
end

T.LogoDrawers = { LogoHead }
T.LogoNames = { "Силуэт Lucide" }
T.LogoNamesEN = { "Lucide silhouette" }

function T.DrawLogo(variant, x, y, s, col)
    local fn = T.LogoDrawers[(variant or 0) + 1] or LogoHead
    fn(x, y, s, col)
end

function T.LogoVariant()
    local cv = GetConVar("geminibots_menu_logo")
    if not cv then return 0 end
    return math.Clamp(cv:GetInt(), 0, #T.LogoDrawers - 1)
end
