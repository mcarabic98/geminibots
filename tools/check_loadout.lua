-- Load actual module definitions; omit startup filesystem population.
local handlers, commands, writes = {}, {}, {}
local now, scans = 10, 0
function IsValid(e) return type(e)=='table' and e.valid end
function isstring(s) return type(s)=='string' end
function istable(s) return type(s)=='table' end
function CurTime() return now end
string.Trim=function(s) return s:match('^%s*(.-)%s*$') end
table.HasValue=function(t,v) for _,x in ipairs(t) do if x==v then return true end end return false end
util={AddNetworkString=function() end,TableToJSON=function() return '{}' end,
    Compress=function(s) return s end}
net={Receive=function(n,f) handlers[n]=f end,ReadBool=function() return false end,
    Start=function() end,WriteUInt=function() end,WriteData=function() end,
    Send=function() end,Broadcast=function() end}
concommand={Add=function(n,f) commands[n]=f end}
hook={Add=function() end}
timer={Simple=function() end,Create=function() end}
file={IsDir=function() return true end,Read=function() return '' end,
    Write=function(n) writes[n]=(writes[n] or 0)+1 end}
game={SinglePlayer=function() return false end}
GeminiBots={Log=function() end,Warn=function() end,Debug=function() end}
local f=assert(io.open('lua/geminibots/server/core/sv_loadout.lua','rb'))
local src=f:read('*a') f:close()
src=assert(src:match('^(.-)%-%- Инициализация пула при старте сервера'))
src=src:gsub('%f[%w_]continue%f[^%w_]','do end')
assert(loadstring(src))()
local M=GeminiBots.Loadout
M.IsWeaponExcluded=function() return false end
M.IsWeaponAvailable=function() return true end
M.GetArsenalData=function() scans=scans+1 return {} end
M.GetWeaponPrintName=function(_,c) return c end
M.GetWeaponPack=function() return 'test' end
M.GetWeaponCategory=function() return 'test' end
assert(not M:AddWeapon('weapon_pistol\nweapon_rpg'), 'class injection accepted')
M:SetWeaponActive({},true)
assert(next(writes)==nil, 'invalid class wrote files')
local admin={valid=true,IsAdmin=function() return true end,IsSuperAdmin=function() return false end}
net.ReadTable=function() return {{class='weapon_pistol',active=true},{class='weapon_ar2',active=true},{class={},active=true}} end
handlers.GeminiBots_BulkWeapons(0,admin)
assert(#M.Pool==2 and M.Active.weapon_pistol and M.Active.weapon_ar2)
assert(writes['geminibots/weapons.txt']==1 and writes['geminibots/active_weapons.json']==1, 'bulk writes must be batched')
scans=0
handlers.GeminiBots_RequestArsenal(0,admin)
handlers.GeminiBots_RequestArsenal(0,admin)
assert(scans==1, 'catalog flood was not limited')
now=12 handlers.GeminiBots_RequestArsenal(0,admin)
assert(scans==2, 'catalog request did not recover')
local ordinary={valid=true,IsAdmin=function() return false end,IsSuperAdmin=function() return false end,ChatPrint=function() end}
commands.geminibots_weapon_dump(ordinary,nil,{})
assert(not writes['geminibots/weapon_dump.txt'], 'non-admin wrote server dump')
print('Loadout class validation, batch persistence, request limits and dump permissions OK')
