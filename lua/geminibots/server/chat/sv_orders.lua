-- Explicit orders from living allies, independent of social chat settings.
local M = GeminiBots.LVS
local aliases = {["за мной"]="follow", follow="follow", ["следуй"]="follow",
    ["стой"]="hold", ["ждать"]="hold", hold="hold", stop="hold",
    ["ко мне"]="come", come="come", ["сюда"]="come",
    ["атакуй"]="attack", attack="attack", ["огонь"]="attack",
    ["свободен"]="dismiss", dismiss="dismiss", ["отмена"]="dismiss"}

function M:ValidateOrder(bot)
    local order = bot.allyOrder
    if not order then return nil end
    if not IsValid(order.owner) or not order.owner:Alive() or not self:AreAllies(bot, order.owner)
        or (GeminiBots.Duels and GeminiBots.Duels[bot.ply])
        or CurTime() > order.deadline then bot.allyOrder = nil return nil end
    return order
end
function M:OrderGoal(bot)
    local order = self:ValidateOrder(bot)
    if not order then return nil end
    if order.kind == "follow" or order.kind == "come" then
        local goal = order.owner:GetPos()
        if order.kind == "come" and bot.ply:InVehicle() and bot.ply:GetPos():DistToSqr(goal) < 220 ^ 2 then
            order.kind, order.pos = "hold", bot.ply:GetPos()
        end
        return goal, order
    end
    if order.kind == "hold" then return order.pos, order end
    if order.kind == "attack" and IsValid(order.target)
        and GeminiBots.Vision:IsEntAlive(order.target)
        and GeminiBots.Vision:IsValidTarget(bot, order.target)
        and GeminiBots.Vision:CanTargetClass(bot, order.target) then return order.target:GetPos(), order end
    bot.allyOrder = nil
end
local State = {}
function State:Enter(bot) bot.stateData.nextPath = 0 end
function State:Update(bot)
    local goal, order = M:OrderGoal(bot)
    if not goal then GeminiBots.FSM:SetState(bot, "idle") return end
    if order.kind == "attack" then
        bot.target = order.target
        GeminiBots.FSM:SetState(bot, "combat")
        return
    end
    if bot.ply:GetPos():DistToSqr(goal) < (order.kind == "follow" and 220 or 80) ^ 2 then
        GeminiBots.Navigator:Stop(bot)
        if order.kind == "come" then bot.allyOrder = nil GeminiBots.FSM:SetState(bot, "idle") end
        return
    end
    if CurTime() >= bot.stateData.nextPath then
        bot.stateData.nextPath = CurTime() + 1
        GeminiBots.Navigator:MoveTo(bot, goal, false, {tolerance = 65})
    end
    bot.desiredViewAngles = (goal - bot.ply:EyePos()):Angle()
end
function State:Exit(bot) GeminiBots.Navigator:Stop(bot) end
GeminiBots.FSM:RegisterState("ally_order", State)

hook.Add("PlayerSay", "GeminiBots_AllyOrders", function(ply, text)
    if not IsValid(ply) or ply:IsBot() or not ply:Alive() then return end
    local low = GeminiBots.Utf8Lower(string.Trim(text or ""))
    local command = low:match("^!боты%s+(.+)$") or low:match("^!bots%s+(.+)$") or low:match("^боты,%s*(.+)$")
    local kind = aliases[command]
    if not kind or CurTime() < (ply.GeminiOrderCooldown or 0) then return end
    ply.GeminiOrderCooldown = CurTime() + 0.5
    local trace = kind == "attack" and ply:GetEyeTrace()
    local count = 0
    for _, bot in pairs(GeminiBots:GetAllBots()) do
        if IsValid(bot.ply) and bot.ply:Alive() and M:AreAllies(bot, ply)
            and not (GeminiBots.Duels and GeminiBots.Duels[bot.ply]) then
            local target = trace and trace.Entity
            if IsValid(target) and target:IsPlayer() then target = M:BaseOf(target) or target end
            if kind ~= "attack" or (IsValid(target) and GeminiBots.Vision:IsValidTarget(bot, target)
                and GeminiBots.Vision:CanTargetClass(bot, target)) then
                count = count + 1
                bot.allyOrder = kind ~= "dismiss" and {kind=kind, owner=ply, pos=bot.ply:GetPos(),
                    target=target, deadline=CurTime()+300} or nil
                if GeminiBots.Drones then GeminiBots.Drones:CancelActions(bot) end
                if not bot.ply:InVehicle() and bot.state ~= "evade_vehicle" then
                    bot.target = nil
                    GeminiBots.FSM:SetState(bot, kind == "dismiss" and "idle" or "ally_order")
                end
            end
        end
    end
    ply:ChatPrint("[GeminiBots] Приказ: " .. kind .. ". Приняли союзники: " .. count)
end)
