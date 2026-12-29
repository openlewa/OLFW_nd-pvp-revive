local actionPending = false

local function isDowned()
    local state = LocalPlayer.state
    return state.dead == true or state.isDead == 'knocked' or state.isDead == 'eliminated' or state.isDead == true
end

local function pressed(control)
    return IsControlJustPressed(0, control) or IsDisabledControlJustPressed(0, control)
end

local function resurrectAt(coords, heading)
    local ped = PlayerPedId()
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading or GetEntityHeading(ped), true, false)
    ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    ClearPedBloodDamage(ped)
    SetEntityInvincible(ped, false)
    SetPlayerInvincible(PlayerId(), false)
    FreezeEntityPosition(ped, false)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
end

local function requestAction(action)
    if actionPending then return end
    actionPending = true
    TriggerServerEvent('nd-pvp-revive:server:requestAction', action)
    SetTimeout(2000, function()
        actionPending = false
    end)
end

RegisterNetEvent('nd-pvp-revive:client:actionFailed', function()
    actionPending = false
end)

RegisterNetEvent('nd-pvp-revive:client:performAction', function(action, hospital)
    local ped = PlayerPedId()
    if action == 'revive' then
        local coords = GetEntityCoords(ped)
        resurrectAt(coords, GetEntityHeading(ped))
    elseif action == 'respawn' then
        local spawn = hospital or Config.HospitalSpawns[1]
        resurrectAt(vec3(spawn.x, spawn.y, spawn.z), spawn.w or 0.0)
        SetEntityCoords(PlayerPedId(), spawn.x, spawn.y, spawn.z, false, false, false, false)
        SetEntityHeading(PlayerPedId(), spawn.w or 0.0)
    end
    actionPending = false
end)

CreateThread(function()
    while true do
        if isDowned() then
            lib.showTextUI(('[E] Revive $%s   [R] Hospital $%s'):format(Config.ReviveCost, Config.RespawnCost))
            if pressed(38) then
                requestAction('revive')
            elseif pressed(45) then
                requestAction('respawn')
            end
            Wait(0)
        else
            lib.hideTextUI()
            Wait(250)
        end
    end
end)
