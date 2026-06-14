--[[
    ---------------------------------------------------------------
    This file contains framework abstraction functions (open-source) plus existing functionality.
    Supported by default: QB, ESX, Qbox
    ---------------------------------------------------------------
    Framework abstraction functions are prefixed with "Framework_" for clarity
]]

-- ================================
-- FRAMEWORK ABSTRACTION LAYER (OPEN-SOURCE)
-- ================================

-- Framework getter with fallback support
local function customDebug(...)
    if Config.Debug then
        print(...)
    end
end

local function Framework_GetCore()
    if Config.Framework == "QB" then
        return exports['qb-core']:GetCoreObject()
    elseif Config.Framework == "ESX" then
        return exports['es_extended']:getSharedObject()
    elseif Config.Framework == "qbox" then
        return exports['qb-core']:GetCoreObject()
    end
    return nil
end

-- Get player job name (abstraction version)
function Framework_GetPlayerJob()
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            local playerData = QBCore.Functions.GetPlayerData()
            return playerData and playerData.job and playerData.job.name or nil
        end
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        if ESX then
            local playerData = ESX.GetPlayerData()
            return playerData and playerData.job and playerData.job.name or nil
        end
    elseif Config.Framework == "qbox" then
        -- Add qbox logic here
        local QBox = Framework_GetCore()
        if QBox then
            local playerData = QBox.Functions.GetPlayerData()
            return playerData and playerData.job and playerData.job.name or nil
        end
    end
    return nil
end

-- Get full player data (abstraction version)
function Framework_GetPlayerData()
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetPlayerData() or nil
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        return ESX and ESX.GetPlayerData() or nil
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        return QBox and QBox.Functions.GetPlayerData() or nil
    end
    return nil
end

-- Show notification (abstraction version)
function Framework_Notify(message, type, duration)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.Notify(message, type, duration)
        end
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        if ESX then
            ESX.ShowNotification(message)
        end
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox then
            QBox.Functions.Notify(message, type, duration)
        end
    end
end

-- Player loaded event (abstraction version)
function Framework_RegisterPlayerLoaded(callback)
    if Config.Framework == "QB" then
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', callback)
    elseif Config.Framework == "ESX" then
        RegisterNetEvent('esx:playerLoaded', callback)
    elseif Config.Framework == "qbox" then
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', callback)
    end
end

-- Relieve stress (abstraction version)
function Framework_RelieveStress(amount)
    if Config.Framework == "QB" then
        TriggerServerEvent('hud:server:RelieveStress', amount)
    elseif Config.Framework == "ESX" then
        -- Add ESX stress relief logic here if applicable
        -- TriggerServerEvent('esx_status:remove', 'stress', amount * 1000)
    elseif Config.Framework == "qbox" then
        -- Add qbox stress relief logic here
        TriggerServerEvent('hud:server:RelieveStress', amount)
    end
end

-- Add item (client stub - usually server-side)
function Framework_AddItem(item, amount)
    customDebug(item, amount)
    if Config.Framework == "QB" then
        TriggerServerEvent('QBCore:Server:AddItem', item, amount)
    elseif Config.Framework == "ESX" then
        TriggerServerEvent('esx:addItem', item, amount)
    elseif Config.Framework == "qbox" then
        TriggerServerEvent('qbx-core:server:addItem', item, amount)
    end
end

-- Remove item (client stub - usually server-side)
function Framework_RemoveItem(item, amount)
    if Config.Framework == "QB" then
        TriggerServerEvent('QBCore:Server:RemoveItem', item, amount)
    elseif Config.Framework == "ESX" then
        TriggerServerEvent('esx:removeItem', item, amount)
    elseif Config.Framework == "qbox" then
        TriggerServerEvent('qbx-core:server:removeItem', item, amount)
    end
end

-- Get closest vehicle
function Framework_GetClosestVehicle()
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetClosestVehicle() or nil
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        return ESX.Game.GetClosestVehicle(GetEntityCoords(PlayerPedId()))
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        return QBox and QBox.Functions.GetClosestVehicle() or nil
    end
    return nil
end

-- Check if player has item
function Framework_HasItem(item, amount)
    amount = amount or 1

    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.HasItem(item, amount) or false

    elseif Config.Framework == "ESX" then
        local ox_inventory = exports.ox_inventory
        if ox_inventory then
            local count = ox_inventory:GetItemCount(item)
            return count >= amount
        end
        return false

    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        return QBox and QBox.Functions.HasItem(item, amount) or false
    end

    return false
end


-- Show progress bar
function Framework_Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
        end
    elseif Config.Framework == "ESX" then
        -- Use progressBars or similar ESX resource
        exports['progressBars']:startUI(duration, text)
        if callback then
            SetTimeout(duration, callback)
        end
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox then
            QBox.Functions.Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
        end
    end
end

-- Trigger callback
function Framework_TriggerCallback(name, callback, ...)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.TriggerCallback(name, callback, ...)
        end
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        if ESX then
            ESX.TriggerServerCallback(name, callback, ...)
        end
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox then
            QBox.Functions.TriggerCallback(name, callback, ...)
        end
    end
end

-- Trigger item box event (inventory notification)
function Framework_ItemBox(item, action)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item] then
            TriggerEvent('inventory:client:ItemBox', QBCore.Shared.Items[item], action)
        end
    elseif Config.Framework == "ESX" then
        -- ESX typically doesn't have itembox, but you can add custom notification
        Framework_Notify(("Item %s %s"):format(item, action), "info", 2000)
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox and QBox.Shared and QBox.Shared.Items and QBox.Shared.Items[item] then
            TriggerEvent('inventory:client:ItemBox', QBox.Shared.Items[item], action)
        end
    end
end

-- ================================
-- EXISTING CODE (UPDATED FOR FRAMEWORK COMPATIBILITY)
-- ================================

function GetPlayerJob()
    -- Use framework abstraction with fallback
    local job = Framework_GetPlayerJob()
    if job then
        return job
    end
    
    -- Fallback to QB if abstraction fails
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            local playerData = QBCore.Functions.GetPlayerData()
            return playerData and playerData.job and playerData.job.name or nil
        end
    end
    
    return nil
end


--[[
 █████╗ ███╗   ██╗██╗███╗   ███╗ █████╗ ████████╗██╗ ██████╗ ███╗   ██╗███████╗
██╔══██╗████╗  ██║██║████╗ ████║██╔══██╗╚══██╔══╝██║██╔═══██╗████╗  ██║██╔════╝
███████║██╔██╗ ██║██║██╔████╔██║███████║   ██║   ██║██║   ██║██╔██╗ ██║███████╗
██╔══██║██║╚██╗██║██║██║╚██╔╝██║██╔══██║   ██║   ██║██║   ██║██║╚██╗██║╚════██║
██║  ██║██║ ╚████║██║██║ ╚═╝ ██║██║  ██║   ██║   ██║╚██████╔╝██║ ╚████║███████║
╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝╚═╝     ╚═╝╚═╝  ╚═╝   ╚═╝   ╚═╝ ╚═════╝ ╚═╝  ╚═══╝╚══════╝                                                                         
]]

function loadAnimDict( dict )
    while (not HasAnimDictLoaded( dict )) do
        RequestAnimDict(dict)
        Citizen.Wait(5)
    end
end 



function Laydog()
    loadAnimDict( "gestures@f@standing@casual" )
    TaskPlayAnim( PlayerPedId(), "gestures@f@standing@casual", "gesture_hand_down", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

function Sitdog()
    loadAnimDict( "swat" )
    TaskPlayAnim( PlayerPedId(), "swat", "freeze", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

function Search()
    loadAnimDict( "swat" )
    TaskPlayAnim( PlayerPedId(), "swat", "you_fwd", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

function SearchArea()
    loadAnimDict( "swat" )
    TaskPlayAnim( PlayerPedId(), "swat", "rally_point", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

function Attackdog()
    loadAnimDict( "swat" )
    TaskPlayAnim( PlayerPedId(), "swat", "you_fwd", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

function PetdogAnim()
    loadAnimDict( "creatures@rottweiler@tricks@" )
    TaskPlayAnim( PlayerPedId(), "creatures@rottweiler@tricks@", "petting_franklin", 1.0, 4.0, -1, 48, 0, 0, 0, 0 )
end

-- Use framework abstraction for player loaded event
Framework_RegisterPlayerLoaded(function()
    TriggerServerEvent('evo-k9:server:RequestDogHouses')
end)

-----------------------------------------------------------------------------------------

function PetDogStress()
    -- Use framework abstraction for stress relief
    Framework_RelieveStress(20)
end

function CustomNotify(message, type, duration)
    -- Use framework abstraction with fallback
    Framework_Notify(message, type, duration)
end


Citizen.CreateThread(function()
    Wait(2000) -- Wait for config to load
    
    customDebug("^3[DEBUG] Shop Type: " .. tostring(Config.Shop.Shoptype))
    
    if Config.Shop.Shoptype == "target" then 
        customDebug("^3[DEBUG] Shop type is 'target', NPC will not spawn")
        return 
    end

    customDebug("^2[DEBUG] Starting K9 Shop NPC spawn...")
    
    local pedModel = Config.Shop.ShopPedModel or "s_m_y_hwaycop_01"
    local coords = Config.GetShopCoords()
    
    if not coords then
        customDebug("^1[ERROR] Shop coords not found!")
        return
    end
    
    customDebug("^2[DEBUG] Shop coords: " .. tostring(coords))

    RequestModel(pedModel)
    while not HasModelLoaded(pedModel) do Wait(0) end

    customDebug("^2[DEBUG] Spawning shop ped at: " .. tostring(coords.x) .. ", " .. tostring(coords.y) .. ", " .. tostring(coords.z))
    local ped = CreatePed(0, GetHashKey(pedModel), coords.x, coords.y, coords.z - 1.0, coords.w, false, true)
    SetEntityHeading(ped, coords.w)

    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)

    -- 🕺 Animation
    local dict = Config.Shop.Shopanimation.dict
    local anim = Config.Shop.Shopanimation.anim

    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(0) end
    TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)

    -- 🎯 Target to open shop
    AddK9ShopTarget(ped)

    customDebug("^2[DEBUG] K9 Shop NPC spawned successfully at entity: " .. tostring(ped))
end)

-- Admin menu handler
RegisterNetEvent("evo-k9:openAdminMenu", function()
    TriggerServerEvent("evo-k9:loadHouses")
end)

-- ================================
-- USAGE EXAMPLES & COMPATIBILITY HELPERS (END OF FILE)
-- ================================

--[[
    USAGE EXAMPLES FOR DEVELOPERS:
    
    1. Using the new abstraction (recommended for new code):
        -- Framework_Notify("Hello!", "success", 2000)
        local job = Framework_GetPlayerJob()
        
    2. Using old direct calls (still works):
        -- CustomNotify("Hello!", "success", 2000)
        local job = GetPlayerJob()
        
    3. Compatibility wrapper (safest option):
        local function SafeNotify(msg, type, duration)
            if Framework_Notify then
                Framework_Notify(msg, type, duration)
            else
                CustomNotify(msg, type, duration)
            end
        end
        
    4. For new frameworks, edit the Framework_ functions above
]]

-- Compatibility wrapper functions (optional convenience)
function Compat_Notify(message, type, duration)
    if Framework_Notify and Config.Framework ~= "QB" then
        Framework_Notify(message, type, duration)
    else
        CustomNotify(message, type, duration) -- Fallback to existing QB function
    end
end

function Compat_GetPlayerJob()
    if Framework_GetPlayerJob and Config.Framework ~= "QB" then
        return Framework_GetPlayerJob()
    else
        return GetPlayerJob() -- Fallback to existing QB function
    end
end

function Compat_RelieveStress(amount)
    if Framework_RelieveStress and Config.Framework ~= "QB" then
        Framework_RelieveStress(amount)
    else
        PetDogStress() -- Uses existing function
    end
end

function Compat_GetClosestVehicle()
    if Framework_GetClosestVehicle and Config.Framework ~= "QB" then
        return Framework_GetClosestVehicle()
    else
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetClosestVehicle() or nil
    end
end

function Compat_HasItem(item, amount)
    if Framework_HasItem and Config.Framework ~= "QB" then
        return Framework_HasItem(item, amount)
    else
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.HasItem(item, amount) or false
    end
end

function Compat_Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
    if Framework_Progressbar and Config.Framework ~= "QB" then
        Framework_Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
    else
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.Progressbar(name, text, duration, useWhileDead, canCancel, disableControls, callback)
        end
    end
end

function Compat_TriggerCallback(name, callback, ...)
    if Framework_TriggerCallback and Config.Framework ~= "QB" then
        Framework_TriggerCallback(name, callback, ...)
    else
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.TriggerCallback(name, callback, ...)
        end
    end
end

function Compat_ItemBox(item, action)
    if Framework_ItemBox and Config.Framework ~= "QB" then
        Framework_ItemBox(item, action)
    else
        local QBCore = Framework_GetCore()
        if QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item] then
            TriggerEvent('inventory:client:ItemBox', QBCore.Shared.Items[item], action)
        end
    end
end

function Compat_GetPlayerData()
    if Framework_GetPlayerData and Config.Framework ~= "QB" then
        return Framework_GetPlayerData()
    else
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetPlayerData() or nil
    end
end

--[[
    NOTES FOR USERS:
    - All your existing code continues to work unchanged
    - New Framework_ functions support QB, ESX, Qbox out of the box
    - To add a new framework, edit the Framework_ functions at the top
    - Use Compat_ functions for safest migration path
    - The escrowed client.lua will use these functions for framework compatibility
]]