--[[
    GeminiBots - Lucide Icons & Logo (Client)
    Selected PNGs are cached once and tinted when drawn.
    See thirdparty/LUCIDE-LICENSE.txt and thirdparty/PROVENANCE.txt.
]]

GeminiBots = GeminiBots or {}
GeminiBots.Theme = GeminiBots.Theme or {}
local T = GeminiBots.Theme

T.IconMaterials = {
    cog = Material("geminibots/lucide/settings.png", "smooth"),
    gun = Material("geminibots/lucide/crosshair.png", "smooth"),
    bomb = Material("geminibots/lucide/bomb.png", "smooth"),
    shield = Material("geminibots/lucide/shield-check.png", "smooth"),
    palette = Material("geminibots/lucide/palette.png", "smooth"),
    info = Material("geminibots/lucide/info.png", "smooth"),
    logo = Material("geminibots/lucide/user-round.png", "smooth"),
}
local materials = T.IconMaterials

-- detail remains accepted for existing callers; PNG details are transparent.
function T.DrawIcon(name, x, y, s, col, detail)
    local mat = materials[name or "cog"]
    if not mat then return end
    surface.SetMaterial(mat)
    surface.SetDrawColor(col or color_white)
    surface.DrawTexturedRect(x, y, s, s)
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
