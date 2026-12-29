local lastActionAt = {}

local function getPlayer(src)
    return exports['nd-pvp-bridge']:GetPlayer(src)
end

local function notify(src, message, nType)
    exports['nd-pvp-bridge']:Notify(src, message, nType)
end

local function isDowned(src)
    local state = Player(src).state
    return state.dead == true or state.isDead == 'knocked' or state.isDead == 'eliminated' or state.isDead == true
end

local function canPay(player, cost)
    return ((player.cash or 0) + (player.bank or 0)) >= cost
end

local function deductCost(player, cost, reason)
    local remaining = cost
    local cash = player.cash or 0
    local bank = player.bank or 0

    if cash > 0 and remaining > 0 then
        local take = math.min(cash, remaining)
        if player.deductMoney('cash', take, reason) then
            remaining -= take
        end
    end

    if remaining > 0 and bank > 0 then
        local take = math.min(bank, remaining)
        if player.deductMoney('bank', take, reason) then
            remaining -= take
        end
    end

    return remaining <= 0
end

local function nearestHospital(coords)
    local nearest, nearestDist
    for i = 1, #Config.HospitalSpawns do
        local loc = Config.HospitalSpawns[i]
        local dist = #(vec3(loc.x, loc.y, loc.z) - coords)
        if not nearest or dist < nearestDist then
            nearest = loc
            nearestDist = dist
        end
    end
    return nearest
end

RegisterNetEvent('nd-pvp-revive:server:requestAction', function(action)
    local src = source
    action = tostring(action or '')
    if action ~= 'revive' and action ~= 'respawn' then return end

    local now = GetGameTimer()
    if (lastActionAt[src] or 0) + Config.ActionCooldownMs > now then return end
    lastActionAt[src] = now

    if not isDowned(src) then
        notify(src, 'Du bist nicht bewusstlos.', 'error')
        return
    end

    local player = getPlayer(src)
    if not player then return end

    local cost = action == 'revive' and Config.ReviveCost or Config.RespawnCost
    if not canPay(player, cost) then
        notify(src, ('Nicht genug Geld ($%s benötigt).'):format(cost), 'error')
        TriggerClientEvent('nd-pvp-revive:client:actionFailed', src)
        return
    end

    if not deductCost(player, cost, action == 'revive' and 'nd-pvp-revive' or 'nd-pvp-respawn') then
        notify(src, ('Nicht genug Geld ($%s benötigt).'):format(cost), 'error')
        TriggerClientEvent('nd-pvp-revive:client:actionFailed', src)
        return
    end

    if action == 'revive' then
        player.revive()
        TriggerClientEvent('nd-pvp-revive:client:performAction', src, 'revive')
        TriggerClientEvent('nd-pvp-revive:client:revived', src)
        notify(src, ('Revive für $%s bezahlt. Inventar bleibt erhalten.'):format(cost), 'success')
        return
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    if GetResourceState('pvp-deathdrop') == 'started' then
        exports['pvp-deathdrop']:CreateDeathDrop(src)
    end

    player.revive()
    local hospital = nearestHospital(coords)
    TriggerClientEvent('nd-pvp-revive:client:performAction', src, 'respawn', hospital)
    TriggerClientEvent('nd-pvp-revive:client:revived', src)
    TriggerEvent('nd-pvp-revive:server:respawned', src)
    notify(src, ('Respawn im Hospital für $%s bezahlt.'):format(cost), 'success')
end)

AddEventHandler('playerDropped', function()
    lastActionAt[source] = nil
end)
