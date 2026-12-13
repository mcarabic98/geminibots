-- Exercise the real UI constructors with a small VGUI/ConVar substitute.
local function noop() end
function Color(r,g,b,a) return {r=r,g=g,b=b,a=a or 255} end
function IsValid(value) return type(value)=="table" and not value.removed end
function ScrW() return 1920 end
function ScrH() return 1080 end
function FrameTime() return 0.016 end
function Lerp(f,a,b) return a+(b-a)*f end
math.Round=function(v) return math.floor(v+0.5) end
math.Clamp=function(v,a,b) return math.max(a,math.min(b,v)) end
string.Trim=function(v) return v:match("^%s*(.-)%s*$") end
FCVAR_REPLICATED=1
TOP,LEFT,RIGHT,FILL,NODOCK=1,2,3,4,0
MOUSE_LEFT,MOUSE_RIGHT=1,2
TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER,TEXT_ALIGN_RIGHT=0,1,2
local cvs={}
local function convar(name,default,replicated)
    local cv={value=tostring(default),default=tostring(default),writes=0}
    function cv:GetString() return self.value end
    function cv:GetFloat() return tonumber(self.value) or 0 end
    function cv:GetInt() return math.floor(self:GetFloat()) end
    function cv:GetBool() return self.value~="0" and self.value~="off" end
    function cv:GetDefault() return self.default end
    function cv:IsFlagSet() return replicated==true end
    function cv:SetString(v) self.value=v self.writes=self.writes+1 end
    cvs[name]=cv
    return cv
end
CreateClientConVar=function(name,default) return convar(name,default) end
GetConVar=function(name) return cvs[name] end
RunConsoleCommand=function(name,value) cvs[name]:SetString(value) end
surface={CreateFont=noop,PlaySound=noop}
cvars={AddChangeCallback=noop}
hook={Add=noop}
local admin=true
local ply={IsAdmin=function() return admin end,IsSuperAdmin=function() return false end}
LocalPlayer=function() return ply end
game={SinglePlayer=function() return false end}
local panelMethods={}
function panelMethods:GetParent() return self.parent end
function panelMethods:GetChildren() return self.children end
function panelMethods:SetEnabled(v) self.enabled=v end
function panelMethods:IsEnabled() return self.enabled~=false end
function panelMethods:SetAlpha(v) self.alpha=v end
function panelMethods:CursorPos() return self.cursor or 0,0 end
function panelMethods:GetWide() return self.w or 100 end
function panelMethods:SetWide(v) self.w=v end
function panelMethods:SetTall(v) self.h=v end
function panelMethods:IsHovered() return false end
for _,name in ipairs({"Dock","DockMargin","SetText","MouseCapture","SetFont","SetTextColor",
    "SizeToContentsX","SetMouseInputEnabled"}) do panelMethods[name]=noop end
vgui={Create=function(class,parent)
    local panel=setmetatable({class=class,parent=parent,children={}}, {__index=panelMethods})
    if parent then parent.children[#parent.children+1]=panel end
    return panel
end}
GeminiBots={RNDX={SetLegacyGamma=noop},LangStr=function(t) return t.en end,
    GetMenuLang=function() return "en" end}
dofile("lua/geminibots/client/cl_theme.lua")
local T=GeminiBots.Theme
local root=vgui.Create("DPanel")
local particleToggle=T.ToggleRow(root,"Particles use accent","geminibots_menu_particles_accent")
cvs.geminibots_menu_particles:SetString("off")
particleToggle:Think()
assert(not particleToggle:IsEnabled() and particleToggle.alpha==102,"inactive dependency not dimmed to 40%")
local writes=cvs.geminibots_menu_particles_accent.writes
particleToggle:DoClick()
assert(cvs.geminibots_menu_particles_accent.writes==writes,"disabled toggle changed a setting")
cvs.geminibots_menu_particles:SetString("stars")
particleToggle:Think()
assert(particleToggle:IsEnabled() and particleToggle.alpha==255,"dependency did not reactivate")
convar("geminibots_lvs_enabled","0",true)
convar("geminibots_lvs_personalities","1",true)
convar("geminibots_lvs_rare_chance","0.04",true)
local nested=T.SliderRow(root,"Rare personality","geminibots_lvs_rare_chance",0,1,2)
nested:Think()
assert(not nested:IsEnabled(),"transitive dependency ignored disabled LVS")
cvs.geminibots_lvs_enabled:SetString("1")
nested:Think()
assert(nested:IsEnabled(),"transitive dependency failed to enable")
admin=false nested:Think()
assert(nested.GeminiLocked and not nested:IsEnabled(),"server slider is editable by a non-admin")
admin=true nested:Think()
assert(not nested.GeminiLocked and nested:IsEnabled(),"admin promotion did not unlock slider")
local scale=T.SliderRow(root,"Scale","geminibots_menu_scale",0.85,1.15,2)
local bar=scale.children[2]
bar.cursor=90
local scaleCv=cvs.geminibots_menu_scale
bar:OnMousePressed(MOUSE_LEFT)
assert(scaleCv.writes==0,"scale applied before releasing drag")
bar.cursor=50 bar:OnCursorMoved()
assert(scaleCv.writes==0,"scale applied while moving drag")
bar:OnMouseReleased()
assert(scaleCv.writes==1 and scaleCv:GetFloat()==1,"scale not committed on release")
bar:OnMouseWheeled(1)
assert(math.abs(scaleCv:GetFloat()-1.01)<0.00001,"wheel ignored slider step")
bar:OnMousePressed(MOUSE_RIGHT)
assert(scaleCv:GetFloat()==1,"right click did not restore default")
bar:OnMouseWheeled(1) bar:OnMouseDoublePressed()
assert(scaleCv:GetFloat()==1,"double click did not restore default")
local ordinary=T.SliderRow(root,"Corners","geminibots_menu_corner",0,16,0)
local ordinaryBar=ordinary.children[2]
ordinaryBar.cursor=57 ordinaryBar:OnMousePressed(MOUSE_LEFT)
assert(cvs.geminibots_menu_corner:GetInt()==9,"ordinary slider did not snap while dragging")
ordinaryBar:OnMouseReleased()
print("UI dependencies, admin locks, slider steps, resets and scale release checks OK")

-- DMenu reparents choices to Canvas; a later layout applies the Derma
-- skin's text colour again unless UpdateColours is overridden as well.
local canvas=vgui.Create("DPanel")
local option=vgui.Create("DMenuOption",canvas)
function option:GetClassName() return "DMenuOption" end
function option:SetTextStyleColor(color) self.styleColor=color end
local menu=vgui.Create("DMenu")
function menu:GetCanvas() return canvas end
function menu:GetVBar() return nil end
function menu:SetMaxHeight(height) self.maxHeight=height end
function menu:InvalidateLayout() option:UpdateColours() end
function canvas:DockPadding() end
local combo=vgui.Create("DComboBox")
T.StyleComboFace(combo)
combo:OnMenuOpened(menu)
assert(option.styleColor==T.Colors.text,"Canvas option lost theme text colour during layout")
assert(menu.maxHeight==240,"long dropdown has no compact scroll limit")
assert(T.SearchLower("БРОНЯ ЇЖА")=="броня їжа","Cyrillic search is case sensitive")
assert(particleToggle.GeminiSearchText:find("geminibots_menu_particles_accent",1,true),"setting search omits ConVar names")
print("Dropdown Canvas styling, layout colour, height limit and Cyrillic search checks OK")
