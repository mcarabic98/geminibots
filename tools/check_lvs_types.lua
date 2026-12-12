-- Lua 5.1 behavioral checks for LVS controls, armament and native repair.
local now, events, timers = 100, {}, {}
function CurTime() return now end
function IsValid(e) return type(e) == "table" and e.valid end
function isfunction(f) return type(f) == "function" end
function FrameTime() return 0.015 end
math.Clamp = function(v,a,b) return math.max(a,math.min(b,v)) end
math.Rand = function(a,b) return (a+b)/2 end
math.NormalizeAngle = function(a) return (a+180)%360-180 end
math.AngleDifference = function(a,b) return math.NormalizeAngle(a-b) end
local V, A = {}, {}
V.__index, A.__index = V, A
function Vector(x,y,z) return setmetatable({x=x,y=y,z=z},V) end
function Angle(p,y,r) return setmetatable({p=p,y=y,r=r},A) end
V.__add = function(a,b) return Vector(a.x+b.x,a.y+b.y,a.z+b.z) end
V.__sub = function(a,b) return Vector(a.x-b.x,a.y-b.y,a.z-b.z) end
V.__unm = function(a) return Vector(-a.x,-a.y,-a.z) end
V.__mul = function(a,b) return Vector(a.x*b,a.y*b,a.z*b) end
function V:Length() return math.sqrt(self.x^2+self.y^2+self.z^2) end
function V:Length2D() return math.sqrt(self.x^2+self.y^2) end
function V:DistToSqr(b) return (self-b):Length()^2 end
function V:GetNormalized() return self*(1/math.max(self:Length(),0.001)) end
function V:Normalize() local v=self:GetNormalized() self.x,self.y,self.z=v.x,v.y,v.z end
function V:Angle() return Angle(-math.deg(math.atan2(self.z,self:Length2D())),math.deg(math.atan2(self.y,self.x)),0) end
function A:Forward() return Vector(math.cos(math.rad(self.y))*math.cos(math.rad(self.p)),math.sin(math.rad(self.y))*math.cos(math.rad(self.p)),-math.sin(math.rad(self.p))) end
IN_ATTACK, IN_ATTACK2, IN_FORWARD, IN_BACK = 1, 2, 8, 16
bit = {bor=function(a,b) return a+b end}
MASK_SOLID, MASK_WATER, MASK_SHOT = 1, 2, 3
hook = {Add=function(name,_,f) events[name]=f end, Run=function() end}
timer = {Create=function(name,_,_,f) timers[name]=f end}
local wet, ground, obstacle = true, 0, false
util = {
    TraceLine=function(t)
        local water=t.mask==MASK_WATER
        return {Hit=water and wet or (not water and t.endpos.z<t.start.z),
            HitPos=Vector(t.endpos.x,t.endpos.y,ground),HitNormal=Vector(0,0,1),Fraction=1}
    end,
    TraceHull=function(t)
        local blocked=obstacle==true or (obstacle=="forward" and t.endpos.x-t.start.x>100 and math.abs(t.endpos.y-t.start.y)<100)
        return {Hit=blocked,HitPos=t.endpos,Fraction=blocked and 0.1 or 1}
    end,
}
local bots, vehicles = {}, {}
LVS = {GetVehicles=function() return vehicles end}
local CFG = {Enabled=true,LVS={Enabled=true,AttackVehicles=true,Repair=true,MaxDrivers=8,SearchRadius=1800,MaxSpeed=600},
    Targeting={Mode="both"},VisionRange=2500,ReactionTimeMin=0.1,ReactionTimeMax=0.2}
GeminiBots = {Config=CFG, Navigator={Stop=function(_,b) b.path=nil b.forwardMove=0 end,MoveTo=function(_,b) b.path={} return true end},
    Vision={IsEntAlive=function(_,e) return IsValid(e) end,IsValidTarget=function(_,b,e) return IsValid(e) and e.enemy end,
        CanTargetClass=function() return true end},
    FSM={States={},RegisterState=function(self,n,s) self.States[n]=s end},
    GetBot=function(_,p) return bots[p] end,GetAllBots=function() return bots end,AllPlayersCached=function() return {} end}
function GeminiBots.FSM:SetState(b,n)
    local old=self.States[b.state]
    if old and old.Exit then old:Exit(b) end
    b.state,b.stateData=n,{}
    local new=self.States[n]
    if new and new.Enter then new:Enter(b) end
end
ents={FindByClass=function() return {} end}
dofile("lua/geminibots/server/compat/sv_lvs.lua")
local M, FSM = GeminiBots.LVS, GeminiBots.FSM
local function entity()
    local e={valid=true,pos=Vector(0,0,0),hp=1000,maxHP=1000,children={}}
    function e:GetPos() return self.pos end
    function e:WorldSpaceCenter() return self.pos end
    function e:GetChildren() return self.children end
    function e:GetClass() return self.class end
    function e:Nick() return self.name or "" end
    function e:GetHP() return self.hp end
    function e:GetMaxHP() return self.maxHP end
    function e:GetParent() return nil end
    return e
end
local function vehicle(kind)
    local e,seat=entity(),entity()
    e.LVS,e.kind,e.seat,e.vel,e.ang,e.WEAPONS=true,kind,seat,Vector(0,0,0),Angle(0,0,0),{[1]={{Ammo=100,_CurAmmo=100,UseableByAI=true}}}
    e.pos=Vector(0,0,40)
    function seat:GetDriver() return self.driver end
    function e:GetDriverSeat() return self.seat end
    function e:GetVehicleType() return self.kind end
    function e:GetAITEAM() return 1 end
    function e:IsDestroyed() return false end
    function e:IsInitialized() return true end
    function e:GetAI() return false end
    function e:GetlvsLockedStatus() return false end
    function e:GetVelocity() return self.vel end
    function e:IsUseAllowed() return true end
    function e:GetPassengerSeats() return self.passengers or {} end
    function e:GetCrosshairFilterEnts() return {self} end
    function e:OBBMins() return Vector(-50,-30,-20) end
    function e:OBBMaxs() return Vector(50,30,50) end
    function e:BoundingRadius() return 80 end
    function e:NearestPoint() return self.pos end
    function e:LocalToWorldAngles() return self.ang end
    function e:GetAngles() return self.ang end
    function e:GetUp() return Vector(0,0,1) end
    function e:WaterLevel() return self.kind=="boat" and 2 or 0 end
    function e:StartEngine() self.engineActive=true end
    function e:StopEngine() self.engineActive=false end
    function e:GetEngineActive() return self.engineActive end
    function e:GetThrottle() return 0 end
    function e:GetSelectedWeapon() return self.selected or 1 end
    function e:SelectWeapon(id) self.selected=id end
    function e:AIHasWeapon(id) return self.WEAPONS[1][id]~=nil end
    function e:GetNWHeat() return 0 end
    function e:GetNWOverheated() return self.WEAPONS[1][self:GetSelectedWeapon()].Overheated end
    function e:GetMaxAmmo() return self.WEAPONS[1][self:GetSelectedWeapon()].Ammo end
    function e:GetAmmo() return self.WEAPONS[1][self:GetSelectedWeapon()]._CurAmmo end
    function e:GetEyeTrace() return {Entity=self.hit} end
    return e,seat
end
local function bot()
    local p=entity()
    p.keys,p.inventory={},{}
    function p:lvsSetInput(k,v) self.keys[k]=v end
    function p:lvsGetAITeam() return self.aiTeam or 1 end
    function p:lvsSetAITeam(team) self.aiTeam=team end
    function p:SetNWInt(key,value) self[key]=value end
    function p:SetNWString(key,value) self[key]=value end
    function p:IsPlayer() return true end
    function p:IsBot() return true end
    function p:lvsMouseAim() return self._lvsMouseAim end
    function p:InVehicle() return IsValid(self.seat) end
    function p:GetVehicle() return self.seat end
    function p:lvsGetVehicle() return self.base end
    function p:EnterVehicle(s) self.seat=s s.driver=self end
    function p:ExitVehicle() self.seat.driver=nil self.seat=nil self.base=nil end
    function p:Alive() return true end
    function p:EyePos() return self.pos end
    function p:GetShootPos() return self.pos end
    function p:GetEyeTrace() return {Entity=self.repairTarget,HitPos=self.repairTarget.pos} end
    function p:GetActiveWeapon() return self.active end
    function p:HasWeapon(c) return IsValid(self.inventory[c]) end
    function p:GetWeapon(c) return self.inventory[c] end
    function p:Give(c)
        local w=entity() w.class=c w.MaxRange=250
        function w:GetLVS() return p.repairTarget end
        function w:FindClosest() return p.armorTarget end
        self.inventory[c]=w
    end
    function p:StripWeapon(c) self.inventory[c]=nil end
    function p:SelectWeapon(c) self.active=self.inventory[c] end
    local b={ply=p,state="idle",stateData={}}
    bots[p]=b
    return b,p
end
for _,kind in ipairs({"car","tank","bike","boat","fakehover","walker","helicopter","plane","starfighter","repulsorlift","LBaseTrailer"}) do
    wet=kind=="boat"
    local b,p=bot()
    local v,s=vehicle(kind)
    assert(M:CanEnter(b,v),"cannot acquire "..kind)
    p.base=v p:EnterVehicle(s) b.lvsVehicle=v M.Reservations[v]=b
    FSM:SetState(b,"drive_vehicle")
    FSM.States.drive_vehicle:Update(b)
    assert(b.state=="drive_vehicle","immediate exit for "..kind)
    if kind=="plane" then assert(p.keys["+THROTTLE"],"plane used wrong throttle key") end
    if kind=="helicopter" then assert(p.keys["+THRUST_HELI"],"helicopter did not climb") end
    if kind=="starfighter" or kind=="repulsorlift" then assert(p.keys["+VTOL_Z_SF"],"VTOL did not take off") end
    if kind=="fakehover" or kind=="walker" then assert(b.lvsButtons==IN_FORWARD,"hover movement lost") end
    if kind=="boat" then assert(p.keys.CAR_THROTTLE,"boat rejected water") end
    FSM:SetState(b,"idle")
    assert(not p.keys["+THROTTLE"] and not p.keys["+VTOL_Z_SF"] and not b.lvsButtons,"stale input")
end
local b,p=bot()
local v,s=vehicle("tank")
b.lvsVehicle=v
local target=vehicle("car") target.enemy=true
v.WEAPONS[1]={{Ammo=100,_CurAmmo=0},{Ammo=4,_CurAmmo=4},{Ammo=-1,UseableByAI=false}}
v.hit=target
assert(M:AttackInput(b,v,target) and v.selected==2,"empty gun not switched")
v.WEAPONS[1][2].Overheated=true
assert(not M:AttackInput(b,v,target),"fired overheated/empty weapon")
v.WEAPONS[1][1]._CurAmmo=100 now=now+2
assert(M:AttackInput(b,v,target) and v.selected==1,"did not switch away from hot gun")
v.hit=entity()
assert(not M:AttackInput(b,v,target),"shot an unrelated entity")
local panel,mount=entity(),entity()
function panel:GetParent() return mount end
function mount:GetParent() return target end
v.hit=panel
assert(M:AttackInput(b,v,target),"enemy armor hierarchy blocked fire")
-- Repair reserves the hull, supplies a temporary tool and uses real attack buttons.
b.target=nil v.hp=400 p.repairTarget=v vehicles={v}
b.lvsNextAcquire=nil M.Reservations={}
M:TryAcquire(b)
assert(b.state=="repair_vehicle" and p:HasWeapon("weapon_lvsrepair"),"no repair acquisition")
FSM.States.repair_vehicle:Update(b)
assert(b.buttons==IN_ATTACK and v.hp==400,"repair bypassed SWEP")
local armor=entity() armor.class="lvs_armor" armor.hp=10 v.children={armor}
v.hp=1000 now=now+2 p.armorTarget=armor
FSM.States.repair_vehicle:Update(b)
assert(b.buttons==IN_ATTACK+IN_ATTACK2,"armor repair mode missing")
armor.hp=1000 now=now+2
FSM.States.repair_vehicle:Update(b)
assert(b.state=="enter_vehicle" and b.lvsVehicle==v and M.Reservations[v]==b,"repair lost entry reservation")
assert(not p:HasWeapon("weapon_lvsrepair"),"temporary repair tool retained")
FSM:SetState(b,"idle")
-- Existing repair tools survive cancellation; disabling support clears the reservation.
p:Give("weapon_lvsrepair") v.hp=400 b.lvsVehicle=v M.Reservations[v]=b
FSM:SetState(b,"repair_vehicle")
CFG.LVS.Enabled=false
timers.GeminiBots_LVS_Cleanup()
assert(not b.lvsVehicle and p:HasWeapon("weapon_lvsrepair"),"cleanup lost owned tool or reservation")
CFG.LVS.Enabled=true
-- A friendly occupied vehicle offers a gunner seat, never its driver seat.
local crew,cp=bot()
local hull,driverSeat=vehicle("car")
driverSeat.driver=entity()
local pod,gun=entity(),entity()
function pod:GetDriver() return self.driver end
function pod:lvsGetWeapon() return gun end
function gun:GetPodIndex() return 2 end
hull.WEAPONS[2]={{Ammo=30,_CurAmmo=30,UseableByAI=true}}
function gun:GetSelectedWeapon() return self.selected or 1 end
function gun:SelectWeapon(id) self.selected=id end
function gun:AIHasWeapon(id) return hull.WEAPONS[2][id].UseableByAI end
function gun:GetNWHeat() return 0 end
function gun:GetEyeTrace() return {Entity=target} end
function gun:GetMaxAmmo() return 30 end
function gun:GetAmmo() return 30 end
function cp:lvsGetWeaponHandler() return gun end
hull.passengers={pod} vehicles={hull} M.Reservations={}
M:TryAcquire(crew)
assert(crew.state=="enter_vehicle" and crew.lvsSeat==pod and crew.lvsGunner,"gunner seat not acquired")
assert(M.Reservations[pod]==crew and not M.Reservations[hull],"gunner reserved driver slot")
cp.base=hull
FSM.States.enter_vehicle:Update(crew)
assert(crew.state=="drive_vehicle" and pod.driver==cp and driverSeat.driver~=cp,"gunner took driver seat")
assert(not hull.engineActive,"gunner started driver's engine")
assert(M:AttackInput(crew,gun,target),"gunner armament failed without own WEAPONS table")
FSM:SetState(crew,"idle")
assert(not M.Reservations[pod],"gunner reservation leaked")
driverSeat.driver=nil pod.driver=target
assert(M:IsHostile(crew,hull),"enemy gunner in driverless vehicle was ignored")
CFG.Targeting.Mode="npcs"
assert(not M:IsHostile(crew,hull),"NPC targeting mode attacked player crew")
CFG.Targeting.Mode="both"
-- Damage makes a stopped driver dismount for repair, preserving the hull reservation.
local driver,dp=bot()
local damaged,ds=vehicle("car")
damaged.hp=300 dp.base=damaged dp:EnterVehicle(ds)
driver.lvsVehicle=damaged M.Reservations[damaged]=driver
FSM:SetState(driver,"drive_vehicle")
FSM.States.drive_vehicle:Update(driver)
assert(driver.state=="repair_vehicle" and not dp:InVehicle() and driver.lvsVehicle==damaged,"driver repair transition lost hull")
assert(M.Reservations[damaged]==driver,"driver repair lost reservation")
driver.target=target
FSM.States.repair_vehicle:Update(driver)
assert(driver.state=="combat" and not driver.lvsVehicle and not dp:HasWeapon("weapon_lvsrepair"),"enemy did not cancel repair")
-- Aircraft cleanup clears keys without switching off a flying engine.
local pilot,pp=bot()
local aircraft,as=vehicle("plane")
aircraft.pos=Vector(0,0,2000) pp.base=aircraft pp:EnterVehicle(as)
pilot.lvsVehicle=aircraft M.Reservations[aircraft]=pilot
FSM:SetState(pilot,"drive_vehicle")
FSM.States.drive_vehicle:Update(pilot)
FSM:SetState(pilot,"idle")
assert(aircraft.engineActive and not pp.keys["+THROTTLE"],"flying cleanup shut down engine or retained keys")
-- Rotorcraft must pitch forward to cruise; throttle alone only changes height.
local rotor,rp=bot()
local heli,hs=vehicle("helicopter")
heli.pos=Vector(0,0,500) rp.base=heli rp:EnterVehicle(hs)
rotor.lvsVehicle=heli M.Reservations[heli]=rotor
FSM:SetState(rotor,"drive_vehicle")
FSM.States.drive_vehicle:Update(rotor)
assert(rotor.desiredViewAngles.p>0,"helicopter never pitched for horizontal movement")
obstacle="forward" now=now+1
FSM.States.drive_vehicle:Update(rotor)
assert(math.abs(rotor.desiredViewAngles.y)>20,"aircraft ignored clear side around obstacle")
obstacle=false
FSM:SetState(rotor,"idle")
local boat=vehicle("boat")
wet=false
local probes=M:Sense(boat,Vector(1,0,0))
assert(probes[1]==0 and probes[2]==0 and probes[3]==0,"boat accepted dry route")
-- A damaged engine uses the hull trace and opens its service hatch nearby.
local mechanic,mp=bot()
local engineHull=vehicle("car")
local engine,hatch=entity(),entity()
engine.hp=100
function engineHull:GetEngine() return engine end
function engine:GetDoorHandler() return hatch end
function hatch:IsOpen() return self.open end
function hatch:Open() self.open=true end
mechanic.lvsVehicle=engineHull M.Reservations[engineHull]=mechanic mp.repairTarget=engineHull
assert(M:NeedsRepair(engineHull),"engine damage was ignored")
FSM:SetState(mechanic,"repair_vehicle")
FSM.States.repair_vehicle:Update(mechanic)
assert(hatch.open and mechanic.buttons==IN_ATTACK and engine.hp==100,"engine repair did not use native tool and hatch")
FSM:SetState(mechanic,"idle")
-- Water-capable hovers keep control at the surface; static guns need no engine.
local hoverBot,hp=bot()
local hover,hoverSeat=vehicle("fakehover")
hover.GroundTraceHitWater=true
function hover:WaterLevel() return 2 end
wet=true hp.base=hover hp:EnterVehicle(hoverSeat)
hoverBot.lvsVehicle=hover M.Reservations[hover]=hoverBot
FSM:SetState(hoverBot,"drive_vehicle")
FSM.States.drive_vehicle:Update(hoverBot)
assert(hoverBot.state=="drive_vehicle" and hoverBot.lvsButtons==IN_FORWARD,"surface hover lost control")
FSM:SetState(hoverBot,"idle")
local gunBot,gp=bot()
local emplacement,es=vehicle("LBaseTrailer")
gp.base=emplacement gp:EnterVehicle(es) gunBot.lvsVehicle=emplacement M.Reservations[emplacement]=gunBot
FSM:SetState(gunBot,"drive_vehicle")
FSM.States.drive_vehicle:Update(gunBot)
assert(not emplacement.engineActive,"static weapon started an engine")
FSM:SetState(gunBot,"idle")
print("LVS vehicle types, flight keys, weapon switching and repair checks OK")

-- Exercise the tactics module against the same native input/seat fixtures.
util.AddNetworkString=function() end
local receivers={}
net={Receive=function(name,fn) receivers[name]=fn end}
dofile("lua/geminibots/server/compat/sv_lvs_tactics.lua")
for _, icon in ipairs({true, false, 42, function() end, {}, {GetName = true}}) do
    assert(M:WeaponRole({Icon=icon})=="generic", "unsupported icon type must be ignored")
    assert(M:WeaponRole({Name="Cannon",Icon=icon})=="cannon", "invalid icon must not hide weapon name")
end
assert(M:WeaponRole({})=="generic", "missing icon must be supported")
assert(M:WeaponRole({Icon="lvs/weapons/rocket.png"})=="rocket", "string icon classification failed")
assert(M:WeaponRole({Icon={GetName=function() return "lvs/weapons/bomb" end}})=="bomb", "material icon classification failed")
local tactical,tp=bot()
CFG.LVS.Team=2
M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==2,"global team was not applied")
tactical.lvsTeamOverride=1 M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==1,"individual team was not applied")
tactical.lvsTeamOverride=nil tactical.lvsPersonality="juggernaut" M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==3,"juggernaut did not switch to team 3")
tactical.lvsTeamOverride=1 M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==1,"explicit team did not override juggernaut")
CFG.LVS.Personalities=false M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==1,"disabling personalities did not restore team")
CFG.LVS.Personalities=true tactical.lvsPersonality="balanced" M:InitializeBot(tactical)
local ally,ap=bot()
assert(M:AreAllies(tactical,ap),"same-team player was hostile")
ap.aiTeam=2 assert(not M:AreAllies(tactical,ap),"opposing team was friendly")
ap.aiTeam=0 assert(M:AreAllies(tactical,ap),"neutral player was hostile")
ap.aiTeam=3 tp.aiTeam=3 assert(not M:AreAllies(tactical,ap),"team 3 allied with itself")
tp.aiTeam=1 CFG.LVS.TeamAllies=false ap.aiTeam=1
assert(not M:AreAllies(tactical,ap),"alliance toggle was ignored")
CFG.LVS.TeamAllies=true CFG.LVS.Enabled=false M:InitializeBot(tactical)
assert(tp:lvsGetAITeam()==1 and not M:AreAllies(tactical,ap),"disabled LVS retained alliances")
CFG.LVS.Enabled=true CFG.LVS.Team=1

local warHull=vehicle("plane") warHull.pos=Vector(0,0,1000)
local airTarget=vehicle("plane") airTarget.pos=Vector(500,0,1000)
tactical.lvsVehicle=warHull
warHull.WEAPONS[1]={{Ammo=100,Name="machinegun"},{Ammo=10,Name="bomb"}}
warHull.selected=2 tactical.lvsNextWeapon=0
M:SelectArmament(tactical,warHull,airTarget)
assert(warHull.selected==1,"selected bomb against aircraft")
assert(M:ArmamentScore(tactical,warHull.WEAPONS[1][2],airTarget)==nil,"bomb allowed against aircraft")
local armorTarget=vehicle("tank") armorTarget.pos=Vector(500,0,0)
warHull.WEAPONS[1][2]={Ammo=10,GeminiBotsRole="cannon"}
now=now+2 M:SelectArmament(tactical,warHull,armorTarget)
assert(warHull.selected==2,"cannon was not preferred against armor")
assert(M:ArmamentScore(tactical,{GeminiBotsRole="machinegun",GeminiBotsMaxRange=50},airTarget)==nil,"range limit ignored")

local escapeHull,escapeSeat=vehicle("car")
escapeHull.hp=500 tactical.lvsVehicle=escapeHull tactical.lvsPersonality="cautious"
M:UpdateTactics(tactical,escapeHull,armorTarget)
assert(tactical.lvsAction=="evade_vehicle" and tactical.lvsMoveGoal.x<0,"cautious driver did not retreat")
tactical.lvsPersonality="kamikaze" M:UpdateTactics(tactical,escapeHull,armorTarget)
assert(tactical.lvsAction=="ram_vehicle" and not tactical.lvsMoveGoal,"kamikaze did not commit to ramming")
tactical.lvsPersonality="balanced" escapeHull.hp=100 escapeHull.vel=Vector(300,0,0)
tp.base=escapeHull tp:EnterVehicle(escapeSeat) M.Reservations[escapeHull]=tactical
FSM:SetState(tactical,"drive_vehicle")
FSM.States.drive_vehicle:Update(tactical)
assert(tp:InVehicle() and tp.keys.CAR_HANDBRAKE and not tp.keys.CAR_THROTTLE,"damaged moving hull did not brake")
escapeHull.vel=Vector(0,0,0)
FSM.States.drive_vehicle:Update(tactical)
assert(tactical.state=="evade_vehicle" and not tp:InVehicle() and not M.Reservations[escapeHull],"critical hull evacuation failed")

local passenger,passengerPly=bot()
local crewHull,crewSeat=vehicle("car")
crewSeat.driver=ap ap.aiTeam=1
local unarmedSeat=entity()
function unarmedSeat:GetDriver() return self.driver end
function unarmedSeat:GetNWInt() return 2 end
crewHull.passengers={unarmedSeat} M.Reservations={} vehicles={crewHull}
M:TryAcquire(passenger)
assert(passenger.lvsSeat==unarmedSeat and passenger.lvsPassenger,"unarmed passenger seat rejected")
CFG.LVS.JoinPlayers=false
assert(not M:CanEnter(passenger,crewHull,unarmedSeat),"crew joining toggle ignored")
CFG.LVS.JoinPlayers=true ap.aiTeam=2
assert(not M:CanEnter(passenger,crewHull,unarmedSeat),"joined hostile crew")
ap.aiTeam=1
function unarmedSeat:GetNWInt() return -1 end
assert(not M:CanEnter(passenger,crewHull,unarmedSeat),"entered hidden passenger seat")
print("LVS teams, alliances, personalities, situational weapons, retreat, evacuation and passenger checks OK")

-- Batch changes must apply to every current bot, including explicit overrides and juggernauts.
local admin=entity()
function admin:IsAdmin() return true end
function admin:IsBot() return false end
function admin:IsPlayer() return true end
function admin:Alive() return true end
function admin:lvsGetAITeam() return self.aiTeam or 2 end
function admin:ChatPrint(message) self.message=message end
function admin:InVehicle() return IsValid(self.seat) end
function admin:GetVehicle() return self.seat end
function admin:lvsGetVehicle() return self.base end
function admin:EnterVehicle(s) self.seat=s s.driver=self end
function admin:ExitVehicle() self.seat.driver=nil self.seat=nil self.base=nil end
RunConsoleCommand=function() end
net.ReadUInt=function() return 2 end
receivers.GeminiBots_LVSGlobalTeam(nil,admin)
for _,entry in pairs(bots) do
    assert(entry.ply:lvsGetAITeam()==2 and entry.lvsTeamOverride==nil,"batch team left a bot hostile")
end
local policyBot,policyPly=bot()
net.ReadEntity=function() return policyPly end
net.ReadInt=function() return 2 end
net.ReadString=function() return "keep" end
receivers.GeminiBots_LVSBotPolicy(nil,admin)
local secondBot,secondPly=bot()
net.ReadEntity=function() return secondPly end
receivers.GeminiBots_LVSBotPolicy(nil,admin)
assert(policyPly:lvsGetAITeam()==2 and secondPly:lvsGetAITeam()==2,"rapid individual policies dropped")

string.Trim=function(s) return s:match("^%s*(.-)%s*$") end
GAMEMODE={IsSandboxDerived=true}
GeminiBots.Utf8Lower=string.lower
dofile("lua/geminibots/server/chat/sv_orders.lua")
events.PlayerSay(admin,"!bots follow")
assert(policyBot.allyOrder and policyBot.state=="ally_order","ally rejected follow order")
FSM.States.ally_order:Update(policyBot)
admin.pos=Vector(1000,0,0)
now=now+2 FSM.States.ally_order:Update(policyBot)
assert(policyBot.path,"follow order failed to navigate")
now=now+1 events.PlayerSay(admin,"!bots hold")
assert(policyBot.allyOrder.kind=="hold","hold order rejected")
admin.aiTeam=1
assert(not M:ValidateOrder(policyBot),"order survived loss of alliance")
now=now+1 events.PlayerSay(admin,"!bots follow")
assert(not policyBot.allyOrder,"enemy issued an order")
admin.aiTeam=2 now=now+1 events.PlayerSay(admin,"!bots follow")
now=now+1 events.PlayerSay(admin,"!bots dismiss")
assert(not policyBot.allyOrder and policyBot.state=="idle","dismiss did not release bot")
now=now+1 events.PlayerSay(admin,"!bots come")
assert(policyBot.allyOrder.kind=="come","come order rejected")
policyPly.pos=admin.pos FSM.States.ally_order:Update(policyBot)
assert(not policyBot.allyOrder,"come order did not complete")
local orderedEnemy=entity() orderedEnemy.enemy=true
function orderedEnemy:IsPlayer() return false end
function admin:GetEyeTrace() return {Entity=orderedEnemy} end
now=now+1 events.PlayerSay(admin,"!bots attack")
assert(policyBot.allyOrder and policyBot.allyOrder.target==orderedEnemy,"attack order lost aimed target")
FSM.States.ally_order:Update(policyBot)
assert(policyBot.state=="combat" and policyBot.target==orderedEnemy,"attack order did not enter combat")
orderedEnemy.enemy=false
assert(not M:OrderGoal(policyBot) and not policyBot.allyOrder,"attack retained friendly target")
now=now+1 events.PlayerSay(admin,"!bots follow")
now=now+301 assert(not M:ValidateOrder(policyBot),"expired order retained")
print("LVS batch/rapid team assignment and allied chat order checks OK")

local translations = {
    {"!боты по машинам", "!боты поменяйся со мной", "!боты следуй за мной", "!боты охраняй точку"},
    {"!bots mount up", "!bots switch seats", "!bots stick with me", "!bots defend this position"},
    {"!боти сісти в транспорт", "!боти помінятися місцями", "!боти йди за мною", "!боти охороняй точку"},
    {"!bots sube al vehículo", "!bots cambia conmigo", "!bots sígueme", "!bots defiende este punto"},
    {"!robôs embarcar", "!bots troca comigo", "!bots me siga", "!bots protejam este ponto"},
}
for _, variants in ipairs(translations) do
    for index, kind in ipairs({"board", "swap", "follow", "guard"}) do
        assert(M:ParseOrder(variants[index]) == kind, "localized order rejected: " .. variants[index])
    end
end
assert(M:ParseOrder("!bots SÍGUEME!") == "follow", "accented uppercase order rejected")
assert(not M:ParseOrder("please follow me"), "ordinary chat treated as an order")
local orderHull, orderDriver = vehicle("car")
function orderHull:GetAITEAM() return 2 end
function orderHull:IsPlayer() return false end
local orderPassenger = entity()
function orderPassenger:GetDriver() return self.driver end
function orderPassenger:GetNWInt() return 2 end
orderHull.passengers={orderPassenger}
local boarded, boardedPly=bot()
local boarded2, boardedPly2=bot()
boardedPly.aiTeam,boardedPly2.aiTeam=2,2
bots={[boardedPly]=boarded,[boardedPly2]=boarded2}
M.Reservations={}
admin.pos=Vector(0,0,40)
function admin:GetEyeTrace() return {Entity=orderHull,Hit=true,HitPos=Vector(600,0,40)} end
function orderHull:SetPassenger(p) p:EnterVehicle(orderDriver) p.base=self end
now=now+1 events.PlayerSay(admin,"!bots get in")
assert(boarded.state=="enter_vehicle" and boarded2.state=="enter_vehicle", "boarding not started")
assert(boarded.lvsSeat~=boarded2.lvsSeat, "two allies reserved the same seat")
FSM.States.enter_vehicle:Update(boarded)
FSM.States.enter_vehicle:Update(boarded2)
-- Mock the engine's base lookup for the passenger.
boardedPly.base,boardedPly2.base=orderHull,orderHull
assert(boardedPly:InVehicle() and boardedPly2:InVehicle(), "ordered boarding failed")
assert(boarded.allyOrder.kind=="hold" and boarded2.allyOrder.kind=="hold", "boarding order did not settle")
M:Release(boarded2,true) FSM:SetState(boarded2,"idle")
M:Release(boarded,true) FSM:SetState(boarded,"idle")
assert(not M:OrderSwap(boarded,admin), "swap outside vehicle accepted")
-- Exchange with a seated ally, using deferred entry like native LVS.
admin:EnterVehicle(orderPassenger) admin.base=orderHull
boardedPly:EnterVehicle(orderDriver) boardedPly.base=orderHull
M:HandleDriver(boarded,0.1)
local deferred
timer.Simple=function(_,fn) deferred=fn end
now=now+1 events.PlayerSay(admin,"!bots swap seats")
assert(deferred and boarded.lvsSwapPending, "seat exchange not scheduled")
deferred()
assert(admin:GetVehicle()==orderDriver and boardedPly:GetVehicle()==orderPassenger, "seat exchange failed")
assert(not boarded.lvsSwapPending and not admin.GeminiSwapPending, "exchange left pending flags")
admin.base,boardedPly.base=orderHull,orderHull
M:HandleDriver(boarded,0.1)
-- A veto must keep both occupants in their original seats.
local originalRun=hook.Run
hook.Run=function(name) if name=="LVS.OnPlayerRequestSeatSwitch" then return false end end
assert(not M:OrderSwap(boarded,admin), "seat-switch veto ignored")
assert(admin:GetVehicle()==orderDriver and boardedPly:GetVehicle()==orderPassenger)
hook.Run=originalRun
-- Refusal by an engine entry hook restores the original arrangement.
local originalEnter=boardedPly.EnterVehicle
boardedPly.EnterVehicle=function(self,seat)
    if seat~=orderDriver then originalEnter(self,seat) end
end
assert(M:OrderSwap(boarded,admin), "rollback exchange not scheduled")
deferred()
assert(admin:GetVehicle()==orderDriver and boardedPly:GetVehicle()==orderPassenger, "failed exchange lost original seats")
boardedPly.EnterVehicle=originalEnter
admin.base,boardedPly.base=orderHull,orderHull
admin:ExitVehicle() M:Release(boarded,true) FSM:SetState(boarded,"idle")
now=now+1 events.PlayerSay(admin,"!bots guard this point")
assert(boarded.allyOrder.kind=="guard" and boarded.allyOrder.pos.x==600, "guard point is not crosshair position")
admin.pos=Vector(-500,0,0)
assert(M:OrderGoal(boarded).x==600, "guard point followed owner")
boardedPly.pos=Vector(600,0,40)
FSM.States.ally_order:Update(boarded)
assert(not boarded.path and boarded.allyOrder, "guard did not hold assigned point")
dofile("lua/geminibots/server/brain/states/sv_state_combat.lua")
function boardedPly:Health() return 100 end
function boardedPly:GetMaxHealth() return 100 end
GeminiBots.Vision.HasLineOfSight=function() return true end
local fired=0
GeminiBots.Combat={Update=function(_,b) fired=fired+1 b.sideMove=200 b.path={} end}
boarded.target=orderedEnemy orderedEnemy.enemy=true
FSM:SetState(boarded,"combat")
FSM.States.combat:Update(boarded,0.1)
assert(fired==1 and not boarded.path and boarded.sideMove==0, "guard abandoned post while firing")
GeminiBots.Vision.HasLineOfSight=function() return false end
FSM.States.combat:Update(boarded,0.1)
assert(boarded.state=="ally_order", "guard chased an unseen target")
local previousLVS=LVS
LVS=nil GAMEMODE={}
function boardedPly:Team() return 7 end
function admin:Team() return 7 end
assert(M:AreOrderAllies(boarded,admin), "gamemode allies require LVS")
function admin:Team() return 8 end
assert(not M:AreOrderAllies(boarded,admin), "gamemode enemy accepted orders")
LVS=previousLVS GAMEMODE={IsSandboxDerived=true}
print("Multilingual boarding, distinct seats, exchange, permissions and guard-point checks OK")
boardedPly.name, boardedPly2.name = "Бот1", "Бот2"
local firstOrder = boarded.allyOrder
now=now+1 events.PlayerSay(admin,"Бот2 стой тут")
assert(boarded2.allyOrder.kind=="guard" and boarded.allyOrder==firstOrder, "named guard reached another bot")
local secondOrder=boarded2.allyOrder
M.Reservations={}
if boardedPly:InVehicle() then boardedPly:ExitVehicle() end
now=now+1 events.PlayerSay(admin,"Бот1 садись")
assert(boarded.state=="enter_vehicle" and boarded.allyOrder.kind=="board", "named boarding rejected")
assert(boarded2.allyOrder==secondOrder, "named boarding changed another bot's order")
local kind,recipient=M:ParseOrder("Бот2, follow me!")
assert(kind=="follow" and recipient==boarded2, "comma addressing rejected")
boardedPly2.name="Alpha [1]. Test"
kind,recipient=M:ParseOrder("alpha [1]. test: stay here")
assert(kind=="guard" and recipient==boarded2, "spaces or pattern characters broke nickname")
assert(not M:ParseOrder("Alpha [1]. Tester stay here"), "partial nickname accepted")
boardedPly2.name="Бот1"
assert(not M:ParseOrder("Бот1 садись"), "duplicate nickname selected an arbitrary bot")
boardedPly2.name="Бот2" boardedPly2.aiTeam=1
secondOrder=boarded2.allyOrder
now=now+1 events.PlayerSay(admin,"Бот2 за мной")
assert(boarded2.allyOrder==secondOrder, "named enemy accepted order")
print("Named orders, punctuation, exact nicknames, duplicate names and alliance checks OK")
