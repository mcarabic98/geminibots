-- Behavioral regressions for lifecycle, state overrides and damage reactions.
local function loadGLua(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('*a') f:close()
    -- Tested branches use no continue; other engine-only callbacks are not run.
    src = src:gsub('%f[%w_]continue%f[^%w_]', 'do end')
    return assert(loadstring(src, '@' .. path))()
end
local hooks, commands, timers = {}, {}, {}
function IsValid(e) return type(e) == 'table' and e.valid == true end
function CurTime() return 100 end
function GetConVar() return nil end
function Angle(p,y,r) return {p=p,y=y,r=r} end
hook = {Add=function(event,name,fn) hooks[name]=fn end}
concommand = {Add=function(name,fn) commands[name]=fn end}
timer = {Simple=function(delay,fn) timers[#timers+1]=fn end,Create=function() end}
net = {Receive=function() end}
util = {AddNetworkString=function() end}
game = {SinglePlayer=function() return false end,MaxPlayers=function() return 16 end}
local players, cancelled, released = {}, 0, 0
player = {GetBots=function() return players end,GetAll=function() return players end}
GeminiBots = {Log=function() end,Debug=function() end,Warn=function() end,
    Drones={CancelActions=function() cancelled=cancelled+1 end},
    LVS={InitializeBot=function() end,Release=function() released=released+1 end},
    FSM={SetState=function(_,b,n) b.state=n end}}
local function ply()
    local p={valid=true,tid=0}
    function p:IsBot() return true end
    function p:IsPlayer() return true end
    function p:Alive() return true end
    function p:EyeAngles() return Angle(0,0,0) end
    function p:GetPos() return {} end
    function p:GetNWString(_,default) return default end
    function p:Nick() return 'Tester' end
    function p:Team() return self.tid end
    function p:SetTeam(id) self.tid=id end
    return p
end
loadGLua('lua/geminibots/server/core/sv_bot_manager.lua')
local p=ply() players[1]=p
local b=GeminiBots:RegisterBot(p)
assert(GeminiBots:RegisterBot(p)==b and cancelled==0, 'registration must be idempotent')
b.lvsTeamOverride,b.lvsTeamExplicit,b.lvsPersonality=2,true,'cautious'
commands.geminibots_reload(nil)
assert(cancelled==1 and released==1, 'reload must clean existing actions')
assert(b.lvsTeamOverride==2 and b.lvsTeamExplicit and b.lvsPersonality=='cautious', 'reload preserves policies')
GeminiBots:UnregisterBot(p)
assert(cancelled==2 and released==2 and not GeminiBots.Bots[p], 'unregister cleans actions')
GeminiBots.LVS.Personalities={cautious=true,aggressive=true}
local restoredPlayer
player.CreateNextBot=function(name)
    restoredPlayer=ply()
    restoredPlayer.name=name
    GeminiBots:RegisterBot(restoredPlayer) -- engine hook runs before return
    return restoredPlayer
end
assert(GeminiBots.SpawnBotWithNick('Saved', {lvsTeam=2,lvsTeamExplicit=true,lvsPersonality='cautious'}))
local restored=GeminiBots:GetBot(restoredPlayer)
assert(restored.lvsTeamOverride==2 and restored.lvsTeamExplicit and restored.lvsPersonality=='cautious')
player.CreateNextBot=function() return nil end
assert(not GeminiBots.SpawnBotWithNick('Failed', {lvsTeam=3}))
local unrelated=GeminiBots:RegisterBot(ply())
assert(unrelated.lvsTeamOverride==nil, 'failed restore leaked settings to another player')
team={GetAllTeams=function() return {[7]={Name='Red'},[19]={Name='Blue'}} end,
    GetName=function(id) return ({[0]='Unassigned',[7]='Red',[19]='Blue'})[id] end,
    GetPlayers=function(id) return id==7 and {1,2} or {} end}
hooks.GeminiBots_AutoTeam(p) timers[#timers]()
assert(p.tid==19, 'autoteam must iterate sparse numeric team keys')
b=GeminiBots:RegisterBot(p)
GeminiBots.Vision={IsValidTarget=function() return true end,CanTargetClass=function() return true end}
loadGLua('lua/geminibots/server/perception/sv_memory.lua')
local attacker={valid=true,GetPos=function() return {} end}
local damage={GetAttacker=function() return attacker end}
for _,state in ipairs({'flee','evade_vehicle','idle'}) do
    b.state,b.target=state,nil
    hooks.GeminiBots_Memory_OnTakeDamage(p,damage)
    assert(b.state==(state=='idle' and 'combat' or state), 'damage interrupted '..state)
end
-- Load real FSM and custom-state loader with an in-memory data directory.
GeminiBots.Config={Enabled=true}
loadGLua('lua/geminibots/server/brain/sv_fsm.lua')
local FSM=GeminiBots.FSM
local original={Update=function() end}
FSM:RegisterState('wander',original)
FSM:RegisterState('idle',{Update=function() end})
local files={'wander.lua','dance.lua'}
file={IsDir=function() return true end,CreateDir=function() end,
    Find=function() return files end,Write=function() end,
    Read=function() return 'return {Update=function() end, Exit=function(self,bot) bot.exited=true end}' end}
string.StripExtension=function(s) return s:gsub('%.lua$','') end
string.StartWith=function(s,prefix) return s:sub(1,#prefix)==prefix end
CompileString=function(code) return assert(loadstring(code)) end
loadGLua('lua/geminibots/server/brain/sv_states_custom.lua')
assert(FSM:LoadCustomStates()==2 and FSM.States.wander~=original)
b.state,b.stateData='dance',{}
files={}
FSM:LoadCustomStates()
assert(FSM.States.wander==original and not FSM.States.dance, 'deleted override must restore builtin')
assert(b.state=='idle' and b.exited, 'removed custom state must exit before removal')
print('Lifecycle, sparse teams, damage reactions and state override regressions OK')
