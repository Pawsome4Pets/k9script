--[[
    ---------------------------------------------------------------
    Users can edit the abstraction functions to add support for new frameworks.
    Supported by default: QB, ESX, Qbox
    ---------------------------------------------------------------
    Framework abstraction functions are prefixed with "Framework_" for clarity
]]

-- ================================
-- FRAMEWORK ABSTRACTION LAYER (OPEN-SOURCE)
-- Users can edit this section to support their frameworks
-- ================================

-- Framework getter with fallback support
local CachedCore = nil
local function Framework_GetCore()
    if CachedCore ~= nil then return CachedCore end
    if Config.Framework == "QB" then
        CachedCore = exports['qb-core']:GetCoreObject()
    elseif Config.Framework == "ESX" then
        CachedCore = exports['es_extended']:getSharedObject()
    elseif Config.Framework == "qbox" then
        CachedCore = exports['qb-core']:GetCoreObject()
    else
        CachedCore = nil
    end
    return CachedCore
end

-- Get player object by source
function Framework_GetPlayer(source)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetPlayer(source) or nil
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        return ESX and ESX.GetPlayerFromId(source) or nil
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        return QBox and QBox.Functions.GetPlayer(source) or nil
    end
    return nil
end

-- Get player object by citizenid/identifier (for offline lookups)
function Framework_GetPlayerByCitizenId(citizenid)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        return QBCore and QBCore.Functions.GetPlayerByCitizenId(citizenid) or nil
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        return ESX and ESX.GetPlayerFromIdentifier(citizenid) or nil
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        return QBox and QBox.Functions.GetPlayerByCitizenId(citizenid) or nil
    end
    return nil
end

-- Get player identifier (citizenid/identifier)
function Framework_GetPlayerIdentifier(source)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.PlayerData.citizenid or nil
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.identifier or nil
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.PlayerData.citizenid or nil
    end
    return nil
end

-- Get player job
function Framework_GetPlayerJob(source)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.PlayerData.job and Player.PlayerData.job.name or nil
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.job and Player.job.name or nil
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.PlayerData.job and Player.PlayerData.job.name or nil
    end
    return nil
end

function Framework_GetPlayerCitizenId(player)
    if not player then return nil end
    if Config.Framework == "QB" or Config.Framework == "qbox" then
        return player.PlayerData and player.PlayerData.citizenid or nil
    elseif Config.Framework == "ESX" then
        return player.identifier or nil
    else
        -- Standalone or unknown framework: you may want to return nil or a custom value
        return nil
    end
end

-- Send notification to client
function Framework_NotifyClient(source, message, type, duration)
    if Config.Framework == "QB" then
        TriggerClientEvent('QBCore:Notify', source, message, type, duration)
    elseif Config.Framework == "ESX" then
        TriggerClientEvent('esx:showNotification', source, message)
    elseif Config.Framework == "qbox" then
        -- Qbox uses an export function instead of a client event
        local notifyType = type or 'inform'
        local notifyDuration = duration or 5000
        exports.qbx_core:Notify(source, message, notifyType, notifyDuration)
    end
end

-- Add item to player
function Framework_AddItem(source, item, amount, slot, info)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.AddItem(item, amount, slot, info)
        end
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.addInventoryItem(item, amount)
        end
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.AddItem(item, amount, slot, info)
        end
    end
end

-- Remove item from player
function Framework_RemoveItem(source, item, amount, slot)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.RemoveItem(item, amount, slot)
        end
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.removeInventoryItem(item, amount)
        end
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.RemoveItem(item, amount, slot)
        end
    end
end

-- Add money to player
function Framework_AddMoney(source, account, amount)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.AddMoney(account, amount)
        end
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.addMoney(amount) -- ESX typically uses addMoney for cash
        end
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.AddMoney(account, amount)
        end
    end
end

-- Remove money from player
function Framework_RemoveMoney(source, account, amount)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.RemoveMoney(account, amount)
        end
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.removeMoney(amount)
        end
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        if Player then
            Player.Functions.RemoveMoney(account, amount)
        end
    end
end

-- Get money from player
function Framework_GetMoney(source, account)
    if Config.Framework == "QB" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.Functions.GetMoney(account) or 0
    elseif Config.Framework == "ESX" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.getMoney() or 0 -- ESX cash
    elseif Config.Framework == "qbox" then
        local Player = Framework_GetPlayer(source)
        return Player and Player.Functions.GetMoney(account) or 0
    end
    return 0
end

-- Create useable item
function Framework_CreateUseableItem(item, callback)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.CreateUseableItem(item, callback)
        end
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        if ESX then
            ESX.RegisterUsableItem(item, callback)
        end
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox then
            QBox.Functions.CreateUseableItem(item, callback)
        end
    end
end

-- Create callback
function Framework_CreateCallback(name, callback)
    if Config.Framework == "QB" then
        local QBCore = Framework_GetCore()
        if QBCore then
            QBCore.Functions.CreateCallback(name, callback)
        end
    elseif Config.Framework == "ESX" then
        local ESX = Framework_GetCore()
        if ESX then
            ESX.RegisterServerCallback(name, callback)
        end
    elseif Config.Framework == "qbox" then
        local QBox = Framework_GetCore()
        if QBox then
            QBox.Functions.CreateCallback(name, callback)
        end
    end
end

-- ================================
-- EXISTING CODE (UPDATED TO USE FRAMEWORK ABSTRACTION)
-- ================================

function CustomNotifyClient(src, message, type, duration)
    -- Use framework abstraction for notifications
    Framework_NotifyClient(src, message, type, duration)
end


function GetItems(targetType, identifier)
    local items = nil

    if Config.InventoryType == 'ox_inventory' then
        if targetType == "player" then
            local playerData = {
                id = identifier,
                type = "player"
            }
            items = exports['ox_inventory']:evok9PrintAndReturnInventoryItems(playerData)
        elseif targetType == "trunk" then
            items = exports['ox_inventory']:evok9getVehicleTrunkItemsByPlate(identifier)
        elseif targetType == "glovebox" then
            items = exports['ox_inventory']:evok9getVehicleGloveboxItemsByPlate(identifier)
        end
    elseif Config.InventoryType == 'qb-inventory' then
        if targetType == "player" then
            items = exports['qb-inventory']:evok9CheckPlayerInventoryItems(identifier)
        elseif targetType == "trunk" then
            local vehicleIdentifier = "trunk-" .. identifier
            items = exports['qb-inventory']:evok9CheckInventoryItems(vehicleIdentifier)
        elseif targetType == "glovebox" then
            local gloveboxIdentifier = "glovebox-" .. identifier
            items = exports['qb-inventory']:evok9CheckInventoryItems(gloveboxIdentifier)
        end
    elseif Config.InventoryType == 'quasar' then
        if targetType == "player" then
            items = exports['qs-inventory']:evok9CheckPlayerInventoryItems(identifier)
        elseif targetType == "trunk" then
            local finished = false
            exports['qs-inventory']:evok9CheckInventoryItems(identifier, 'trunk', function(result)
                items = result
                finished = true
            end)
            while not finished do Wait(0) end

        elseif targetType == "glovebox" then
            local finished = false
            exports['qs-inventory']:evok9CheckInventoryItems(identifier, 'glovebox', function(result)
                items = result
                finished = true
            end)
            while not finished do Wait(0) end
        end
    elseif Config.InventoryType == 'minventory' then
        if targetType == "player" then
            items = exports['codem-inventory']:GetPlayerInventory(identifier)
        elseif targetType == "trunk" then
            local vehicleIdentifier = "trunk-" .. identifier
            items = exports['codem-inventory']:GetVehicleTrunkInventory(vehicleIdentifier)
        elseif targetType == "glovebox" then
            local gloveboxIdentifier = "glovebox-" .. identifier
            items = exports['codem-inventory']:GetVehicleGloveboxInventory(gloveboxIdentifier)
        end
    elseif Config.InventoryType == 'tgiann-inventory' then
        if targetType == "player" then
            local ok, result = pcall(function()
                return exports['tgiann-inventory']:GetPlayerItems(identifier)
            end)

            if not ok or not result then
                local Player = Framework_GetPlayer(tonumber(identifier) or identifier)
                if Player and Player.Functions and Player.Functions.GetItems then
                    result = Player.Functions.GetItems()
                elseif Player and Player.PlayerData and Player.PlayerData.items then
                    result = Player.PlayerData.items
                end
            end

            if type(result) == 'table' and result.Items then
                items = result.Items
            else
                items = result
            end

        elseif targetType == "trunk" then
            local res = exports['tgiann-inventory']:GetSecondaryInventoryItems("trunk", identifier)
            if type(res) == 'table' and res.Items then
                items = res.Items
            else
                items = res
            end

        elseif targetType == "glovebox" then
            local res = exports['tgiann-inventory']:GetSecondaryInventoryItems("glovebox", identifier)
            if type(res) == 'table' and res.Items then
                items = res.Items
            else
                items = res
            end
        end
    end

    if not items then
        customDebug("[ERROR] Export returned nil for Target Type:", targetType, "Identifier:", identifier)
    else
        customDebug("[DEBUG] Raw items from export:", json.encode(items))
    end

    return items
end

function SearchVehicle(source, vehicle, players, dogid)
    local currentSmell = exports['evo-k9-v3']:GetDogAttribute(dogid, 'smell')

    -- Check Trunk
    local trunkItems = GetItems("trunk", vehicle)
    if trunkItems then
        for _, item in pairs(trunkItems) do
            if Config.K9Search[item.name] and currentSmell >= Config.K9Search[item.name] then
                TriggerClientEvent("evo-k9:client:search_results", source, true, 'vehicle')
                return
            end
        end
    end

    -- Check Glovebox
    local gloveboxItems = GetItems("glovebox", vehicle)
    if gloveboxItems then
        for _, item in pairs(gloveboxItems) do
            if Config.K9Search[item.name] and currentSmell >= Config.K9Search[item.name] then
                TriggerClientEvent("evo-k9:client:search_results", source, true, 'vehicle')
                return
            end
        end
    end

    -- Check Players in the Vehicle
    for _, playerId in ipairs(players) do
        local playerItems = GetItems("player", playerId)
        if playerItems then
            for _, item in pairs(playerItems) do
                if Config.K9Search[item.name] and currentSmell >= Config.K9Search[item.name] then
                    TriggerClientEvent("evo-k9:client:search_results", source, true, 'vehicle')
                    return
                end
            end
        end
    end

    -- No Illegal Items Found
    TriggerClientEvent("evo-k9:client:search_results", source, false, 'vehicle')
end

function HasIllegalItems(target, dogid)
    local currentSmell = exports['evo-k9-v3']:GetDogAttribute(dogid, 'smell')
    local playerItems = GetItems("player", target)
    if playerItems then
        for _, item in pairs(playerItems) do
            if Config.K9Search[item.name] and currentSmell >= Config.K9Search[item.name] then
                return true
            end
        end
    end

    return false
end

--[[
██╗   ██╗███████╗ █████╗ ██████╗ ██╗     ███████╗    ██╗████████╗███████╗███╗   ███╗███████╗
██║   ██║██╔════╝██╔══██╗██╔══██╗██║     ██╔════╝    ██║╚══██╔══╝██╔════╝████╗ ████║██╔════╝
██║   ██║███████╗███████║██████╔╝██║     █████╗      ██║   ██║   █████╗  ██╔████╔██║███████╗
██║   ██║╚════██║██╔══██║██╔══██╗██║     ██╔══╝      ██║   ██║   ██╔══╝  ██║╚██╔╝██║╚════██║
╚██████╔╝███████║██║  ██║██████╔╝███████╗███████╗    ██║   ██║   ███████╗██║ ╚═╝ ██║███████║
 ╚═════╝ ╚══════╝╚═╝  ╚═╝╚═════╝ ╚══════╝╚══════╝    ╚═╝   ╚═╝   ╚══════╝╚═╝     ╚═╝╚══════╝                                                                                 
--]]


-- Search Train
function evok9useweedtrain(source)
    local src = source
	local Player = Framework_GetPlayer(src)
	if Player and Player.PlayerData.job.name == "police" then
        if Config.Removeitem.k9weed then
            Framework_RemoveItem(src, "k9weed", 1)
        end
        TriggerClientEvent('evo-k9:client:plantweed',source)
    else
        Framework_NotifyClient(src, _U('for_police_officer_only'), "error")
    end
end

-- Glow Stick
function evok9useglowstick(source)
    local src = source
	local Player = Framework_GetPlayer(src)
    TriggerClientEvent('evo-k9:client:glowdog',source)
end

-- Attack Train
function evok9useattacktrain(source)
    local src = source
	local Player = Framework_GetPlayer(src)
	if Player and Player.PlayerData.job.name == "police" then
        if Config.Removeitem.attacktrain then
            Framework_RemoveItem(src, "attacktrain", 1)
        end
        TriggerClientEvent('evo-k9:client:attacktrain',source)
    else
        Framework_NotifyClient(src, _U('for_police_officer_only'), "error")
    end
end

-- Stamina Train
function evok9usestaminatrain(source)
    local src = source
	local Player = Framework_GetPlayer(src)
	if Player and Player.PlayerData.job.name == "police" then
        if Config.Removeitem.staminatrain then
            Framework_RemoveItem(src, "staminatrain", 1)
        end
        TriggerClientEvent('evo-k9:client:staminatrain',source)
    else
        Framework_NotifyClient(src, _U('for_police_officer_only'), "error")
    end
end

-- K9 feed

local christmasShoeItemName = (Config.ChristmasShoes and Config.ChristmasShoes.itemName) or 'k9christmasshoe'

Framework_CreateUseableItem(christmasShoeItemName, function(source)
    TriggerClientEvent('evo-k9:client:toggleChristmasShoes', source)
end)

Framework_CreateUseableItem('k9food', function(source)
    TriggerClientEvent('evo-k9:useK9Food', source)
end)

Framework_CreateUseableItem('k9drink', function(source)
    TriggerClientEvent('evo-k9:useK9Drink', source)
end)

Framework_CreateUseableItem('k9revivekit', function(source)
    TriggerClientEvent('evo-k9:client:reviveDog', source)
end)


Framework_CreateUseableItem('k9flashlight', function(source)
    TriggerClientEvent('evo-k9:client:TEETH', source)
end)


RegisterNetEvent('evo-k9:server:SaveDogHouse', function(data)
    local src = source
    local player = Framework_GetPlayer(src)
    if not player then return end

    local citizenid = Framework_GetPlayerCitizenId(player)
    local prop = data.prop
    local coordsJson = json.encode(data.coords)
    local dogSpawnJson = json.encode(data.dogSpawn)
    local cameraJson = json.encode(data.camera)
    local jobsJson = json.encode(data.jobs)
    local name = data.name or "Unnamed"
    local minimumgrade = tonumber(data.minimumgrade) or 0

    MySQL.Async.execute([[
        INSERT INTO evo_k9_houses (name, prop, coords, dog_spawn, camera, jobs, minimumgrade, created_by)
        VALUES (@name, @prop, @coords, @dog_spawn, @camera, @jobs, @minimumgrade, @created_by)
    ]], {
        ['@name'] = name,
        ['@prop'] = prop,
        ['@coords'] = coordsJson,
        ['@dog_spawn'] = dogSpawnJson,
        ['@camera'] = cameraJson,
        ['@jobs'] = jobsJson,
        ['@minimumgrade'] = minimumgrade,
        ['@created_by'] = citizenid
    }, function(rowsChanged)
        if rowsChanged > 0 then
            Framework_NotifyClient(src, _U('dog_house_saved_to_database'), "success")
            -- Look up the newly inserted house's id so we can spawn the prop
            -- immediately for every client (no need to wait for cache reload).
            MySQL.Async.fetchAll(
                'SELECT id FROM evo_k9_houses WHERE created_by = @cb ORDER BY id DESC LIMIT 1',
                { ['@cb'] = citizenid },
                function(rows)
                    local newId = rows and rows[1] and rows[1].id
                    if newId then
                        local newHouse = {
                            id = newId,
                            name = name,
                            prop = prop,
                            coords = data.coords,
                            dogSpawn = data.dogSpawn,
                            camera = data.camera,
                            jobs = data.jobs or {},
                            minimumgrade = minimumgrade
                        }
                        customDebug("^2[HOUSE] Broadcasting new house " .. newId .. " to all clients")
                        TriggerClientEvent('evo-k9:client:spawnGlobalHouse', -1, newHouse)
                    end
                    -- Invalidate cache so subsequent joins / broadcasts see the new row
                    InvalidateHouseCache()
                end
            )
        else
            Framework_NotifyClient(src, _U('failed_to_save_dog_house'), "error")
        end
    end)
end)





-- HR-gated access: Try to open purchase dog menu
RegisterNetEvent('evo-k9:server:TryPurchaseDog', function()
    local src = source
    if not Config.HR or not Config.HR.UsePDHR then
        TriggerClientEvent('evo-k9:client:PurchaseDog', src)
        return
    end

    local divisionIds = Config.HR.K9DivisionIds or {}
    if type(divisionIds) ~= 'table' or #divisionIds == 0 then
        Framework_NotifyClient(src, _U('hr_division_not_set'), 'error', 3000)
        return
    end

    local identifier = Framework_GetPlayerIdentifier(src)
    if not identifier then return end

    local function checkIndex(i)
        if i > #divisionIds then
            Framework_NotifyClient(src, _U('hr_missing_division'), 'error', 3000)
            return
        end
        local divId = divisionIds[i]
        exports['evo-pd-hr']:GetPlayerPermissionsInDivision(divId, identifier, function(perms)
            if perms ~= nil then
                TriggerClientEvent('evo-k9:client:PurchaseDog', src)
            else
                checkIndex(i + 1)
            end
        end)
    end
    checkIndex(1)
end)

-- HR-gated access: Try to open K9 shop
RegisterNetEvent('evo-k9:server:TryOpenShopMenu', function()
    local src = source
    if not Config.HR or not Config.HR.UsePDHR then
        TriggerClientEvent('evo-k9:client:OpenShopMenu', src)
        return
    end

    local divisionIds = Config.HR.K9DivisionIds or {}
    if type(divisionIds) ~= 'table' or #divisionIds == 0 then
        Framework_NotifyClient(src, _U('hr_division_not_set'), 'error', 3000)
        return
    end

    local identifier = Framework_GetPlayerIdentifier(src)
    if not identifier then return end

    local function checkIndex(i)
        if i > #divisionIds then
            Framework_NotifyClient(src, _U('hr_missing_division'), 'error', 3000)
            return
        end
        local divId = divisionIds[i]
        exports['evo-pd-hr']:GetPlayerPermissionsInDivision(divId, identifier, function(perms)
            if perms ~= nil then
                TriggerClientEvent('evo-k9:client:OpenShopMenu', src)
            else
                checkIndex(i + 1)
            end
        end)
    end
    checkIndex(1)
end)

-- Global cache for dog houses - loaded once on startup
HouseCache = HouseCache or { data = nil, loaded = false }

function LoadDogHousesFromDB(callback)
    customDebug("^2[HOUSE CACHE] Loading dog houses from database...")
    
    MySQL.Async.fetchAll('SELECT * FROM evo_k9_houses', {}, function(results)
        if not results then 
            customDebug("^3[HOUSE CACHE] No houses found in database")
            HouseCache.data = {}
            HouseCache.loaded = true
            if callback then callback({}) end
            return 
        end

        local houses = {}
        for _, house in pairs(results) do
            local dogSpawn = json.decode(house.dog_spawn)
            local coords = json.decode(house.coords)
            local camera = json.decode(house.camera)
            local jobs = json.decode(house.jobs)

            if dogSpawn and coords and camera and jobs then
                houses[#houses + 1] = {
                    id = house.id,
                    name = house.name,
                    prop = house.prop,
                    coords = coords,
                    dogSpawn = dogSpawn,
                    camera = camera,
                    jobs = jobs,
                    minimumgrade = house.minimumgrade or 0
                }
            else
                customDebug("^1[HOUSE CACHE ERROR] JSON decode failed for house ID:", house.id)
            end
        end

        HouseCache.data = houses
        HouseCache.loaded = true
        customDebug(string.format("^2[HOUSE CACHE] Loaded %d houses successfully", #houses))
        
        if callback then callback(houses) end
    end)
end

function LoadDogHouses(target)
    -- If cache not loaded yet, wait and load it
    if not HouseCache.loaded then
        customDebug("^3[HOUSE CACHE] Cache not loaded, loading now...")
        LoadDogHousesFromDB(function(houses)
            SendHousesToClient(target, houses)
        end)
        return
    end
    
    -- Send cached data (no DB query!)
    customDebug(string.format("^5[HOUSE CACHE] Sending %d cached houses to player %s", 
        HouseCache.data and #HouseCache.data or 0, 
        target == -1 and "ALL" or tostring(target)
    ))
    SendHousesToClient(target, HouseCache.data or {})
end

function SendHousesToClient(targetClient, houses)
    local t = targetClient or -1
    if not houses or #houses == 0 then
        customDebug("^3[HOUSE CACHE] No houses to send")
        return
    end
    -- Sends house objects to client(s) for spawning in world (not the admin UI)
    TriggerClientEvent('evo-k9:client:receiveAllHouses', t, houses)
end

-- Opens the /k9manage admin UI for a specific admin player
function LoadAdminHousesUI(source)
    if not HouseCache.loaded then
        LoadDogHousesFromDB(function(houses)
            TriggerClientEvent('evo-k9:receiveHouses', source, houses)
        end)
    else
        TriggerClientEvent('evo-k9:receiveHouses', source, HouseCache.data or {})
    end
end

-- Invalidate cache when houses are modified
function InvalidateHouseCache()
    customDebug("^3[HOUSE CACHE] Cache invalidated, reloading...")
    LoadDogHousesFromDB(function(houses)
        -- Broadcast updated houses to all clients
        SendHousesToClient(-1, houses)
    end)
end


RegisterCommand('loaddoghouses', function(source, args, rawCommand)
    local src = source
    if src == 0 then -- Console command
        customDebug("^2[ADMIN] Reloading dog houses from database...")
        InvalidateHouseCache()
    else
        -- Player command - check if they have permission (you can add permission checks here)
        local player = Framework_GetPlayer(src)
        if player then
            customDebug("^2[ADMIN] Player " .. src .. " is reloading dog houses from database...")
            InvalidateHouseCache()
            Framework_NotifyClient(src, "Dog houses reloaded from database for all players", "success")
        end
    end
end, false)

-- Add a command to refresh houses for a specific player
RegisterCommand('refreshhouses', function(source, args, rawCommand)
    local src = source
    local targetPlayer = tonumber(args[1]) or src
    
    if src == 0 or Framework_GetPlayer(src) then -- Console or valid player
        customDebug("^2[ADMIN] Sending cached houses to player:", targetPlayer)
        TriggerClientEvent('evo-k9:client:clearAllHouses', targetPlayer)
        Citizen.Wait(500) -- Wait for cleanup
        LoadDogHouses(targetPlayer)
        
        if src ~= 0 then
            Framework_NotifyClient(src, "Dog houses sent to player " .. targetPlayer, "success")
        end
    end
end, false)


function FetchPlayerData(identifier, callback)
    local framework = Config.Framework -- set this in your config.lua: 'ESX' or 'QB'

    if framework == 'ESX' then
        MySQL.Async.fetchAll("SELECT * FROM users WHERE identifier = @identifier", {
            ['@identifier'] = identifier
        }, function(result)
            if result and result[1] then
                local data = {
                    firstname = result[1].firstname or "Unknown",
                    lastname = result[1].lastname or "",
                    phone_number = result[1].phone_number or "N/A",
                    birthday = result[1].dateofbirth or "N/A",
                    gender = result[1].sex or "Unknown",
                    nationality = result[1].nationality or "Unknown"
                }
                callback(data)
            else
                callback(nil)
            end
        end)

    elseif framework == 'QB' then
        -- First try to get online player (faster and safer)
        local Player = Framework_GetPlayerByCitizenId(identifier)
        if Player then
            local info = Player.PlayerData.charinfo or {}
            local data = {
                firstname = info.firstname or "Unknown",
                lastname = info.lastname or "",
                phone_number = info.phone or "N/A",
                birthday = info.birthdate or "N/A",
                gender = info.gender == 0 and "Male" or "Female",
                nationality = info.nationality or "Unknown"
            }
            callback(data)
            return
        end

        -- If player is not online, check database
        MySQL.Async.fetchAll("SELECT * FROM players WHERE citizenid = @identifier", {
            ['@identifier'] = identifier
        }, function(result)
            if result and result[1] and result[1].charinfo then
                local charinfo = result[1].charinfo
                if type(charinfo) == "string" then
                    local success, decoded = pcall(json.decode, charinfo)
                    if success and decoded then
                        charinfo = decoded
                    else
                        callback(nil)
                        return
                    end
                end

                local data = {
                    firstname = charinfo.firstname or "Unknown",
                    lastname = charinfo.lastname or "",
                    phone_number = charinfo.phone or "N/A",
                    birthday = charinfo.birthdate or "N/A",
                    gender = charinfo.gender == 0 and "Male" or "Female",
                    nationality = charinfo.nationality or "Unknown"
                }
                callback(data)
            else
                callback(nil)
            end
        end)
    elseif framework == 'qbox' then
        -- qbox uses QB-style player objects and DB schema
        local Player = Framework_GetPlayerByCitizenId(identifier)
        if Player then
            local info = Player.PlayerData and Player.PlayerData.charinfo or {}
            local data = {
                firstname = info.firstname or "Unknown",
                lastname = info.lastname or "",
                phone_number = info.phone or "N/A",
                birthday = info.birthdate or "N/A",
                gender = (info.gender == 0 or info.gender == '0') and "Male" or "Female",
                nationality = info.nationality or "Unknown"
            }
            callback(data)
            return
        end

        MySQL.Async.fetchAll("SELECT * FROM players WHERE citizenid = @identifier", {
            ['@identifier'] = identifier
        }, function(result)
            if result and result[1] and result[1].charinfo then
                local charinfo = result[1].charinfo
                if type(charinfo) == "string" then
                    local success, decoded = pcall(json.decode, charinfo)
                    if success and decoded then
                        charinfo = decoded
                    else
                        callback(nil)
                        return
                    end
                end

                local data = {
                    firstname = charinfo.firstname or "Unknown",
                    lastname = charinfo.lastname or "",
                    phone_number = charinfo.phone or "N/A",
                    birthday = charinfo.birthdate or "N/A",
                    gender = (charinfo.gender == 0 or charinfo.gender == '0') and "Male" or "Female",
                    nationality = charinfo.nationality or "Unknown"
                }
                callback(data)
            else
                callback(nil)
            end
        end)
    else
        customDebug("[EVO-K9] ❌ Unsupported framework: " .. tostring(framework))
        callback(nil)
    end
end





RegisterNetEvent('evo-k9:server:RequestDogHouses')
AddEventHandler('evo-k9:server:RequestDogHouses', function()
    local src = source
    local player = Framework_GetPlayer(src)
    if not player then
        customDebug("^1[ERROR] Invalid player requesting dog houses:", src)
        return
    end
    
    -- Immediately send cached houses (no delay, no DB query!)
    customDebug(string.format("^2[PERF] Sending cached houses to player %d", src))
    LoadDogHouses(src)
end)

AddEventHandler('playerDropped', function()
    local src = source
    if _loadingHousesFor and _loadingHousesFor[src] then
        _loadingHousesFor[src] = nil
    end
end)

-- Load dog houses into cache on server startup
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        customDebug("^2[STARTUP] Loading dog houses into cache...")
        Wait(2000) -- Wait for database to be ready
        LoadDogHousesFromDB(function(houses)
            customDebug(string.format("^2[STARTUP] Dog house system ready with %d houses", #houses))
        end)
    end
end)



if Config.Framework == "QB" or Config.Framework == "qbox" then
    RegisterCommand("k9manage", function(source, args, rawCommand)
        print("^3[DEBUG] /k9manage (QB) triggered by source: " .. tostring(source) .. "^7")
        LoadAdminHousesUI(source)
    end, false)
end

if Config.Framework == "ESX" then
    RegisterCommand("k9manage", function(source, args, rawCommand)
        local xPlayer = Framework_GetPlayer(source)
        if not xPlayer then
            return
        end

        local group = nil
        if xPlayer.getGroup then
            group = xPlayer.getGroup()
        elseif xPlayer.group then
            group = xPlayer.group
        end
        print("^3[DEBUG] /k9manage (ESX) check - Player Group: " .. tostring(group) .. "^7")
        if group == "admin" or group == "superadmin" or group == "god" then
            LoadAdminHousesUI(source)
        else
            Framework_NotifyClient(source, "You are not allowed to use this command.", "error", 3000)
        end
    end, false)
end

-- Generic RegisterCommand fallback just in case the core-specific ones fail or for other frameworks
RegisterCommand("k9admin", function(source, args, rawCommand)
    print("^3[DEBUG] /k9admin triggered by source: " .. tostring(source) .. "^7")
    LoadAdminHousesUI(source)
end, false)





Framework_CreateCallback('evo-k9:getDogAnimation', function(source, cb)
    local src = source
    local Player = Framework_GetPlayer(src)
    if not Player then return cb(false) end

    local citizenid = Framework_GetPlayerCitizenId(Player)

    local result = MySQL.single.await('SELECT animation FROM evo_k9_dogs WHERE citizenid = ?', { citizenid })

    if result and result.animation then
        cb(result.animation)
    else
        cb(false)
    end
end)

-- One-shot save endpoint for client-driven persistence
RegisterNetEvent('evo-k9:server:SaveDogState', function(dogid, stats)
    local src = source
    local player = Framework_GetPlayer(src)
    if not player then return end
    local citizenid = Framework_GetPlayerCitizenId(player)
    if not citizenid or not dogid then return end

    local fields = {}
    local params = { ['@citizenid'] = citizenid, ['@dogid'] = dogid }
    local allow = { health=true, hunger=true, thirst=true, stamina=true, smell=true, attack=true, defence=true, intelligence=true }
    if type(stats) == 'table' then
        for k, v in pairs(stats) do
            if allow[k] and v ~= nil then
                fields[#fields+1] = (k .. ' = @' .. k)
                params['@'..k] = v
            end
        end
    end
    if #fields == 0 then return end

    local sql = 'UPDATE evo_k9_dogs SET ' .. table.concat(fields, ', ') .. ' WHERE citizenid = @citizenid AND dogid = @dogid'
    MySQL.Async.execute(sql, params)
end)

-- ================================
-- COMPATIBILITY HELPERS & USAGE EXAMPLES (END OF FILE)
-- ================================

--[[
    USAGE EXAMPLES FOR DEVELOPERS:
    
    1. Using the new abstraction (recommended for new code):
        -- Framework_NotifyClient(source, "Hello!", "success", 2000)
        local player = Framework_GetPlayer(source)
        Framework_AddItem(source, "k9food", 1)
        
    2. Using old direct calls (still works):
        CustomNotifyClient(source, "Hello!", "success", 2000)
        
    3. Compatibility wrapper (safest option):
        local function SafeNotify(source, msg, type, duration)
            if Framework_NotifyClient and Config.Framework ~= "QB" then
                Framework_NotifyClient(source, msg, type, duration)
            else
                CustomNotifyClient(source, msg, type, duration)
            end
        end
        
    4. For new frameworks, edit the Framework_ functions above
]]

-- Compatibility wrapper functions (optional convenience)
function Compat_NotifyClient(source, message, type, duration)
    Framework_NotifyClient(source, message, type, duration)
end

function Compat_GetPlayer(source)
    return Framework_GetPlayer(source)
end

function Compat_GetPlayerIdentifier(source)
    return Framework_GetPlayerIdentifier(source)
end

function Compat_AddItem(source, item, amount, slot, info)
    Framework_AddItem(source, item, amount, slot, info)
end

function Compat_RemoveItem(source, item, amount, slot)
    Framework_RemoveItem(source, item, amount, slot)
end

function Compat_GetMoney(source, account)
    return Framework_GetMoney(source, account)
end

function Compat_RemoveMoney(source, account, amount)
    Framework_RemoveMoney(source, account, amount)
end

--[[
    NOTES FOR USERS:
    - All your existing code continues to work unchanged
    - New Framework_ functions support QB, ESX, Qbox out of the box
    - To add a new framework, edit the Framework_ functions at the top
    - Use Compat_ functions for safest migration path
    - The escrowed server.lua will use these functions for framework compatibility
    
    MISSING FUNCTIONS TO ADD (for ESX/other frameworks):
    - Framework_GetPlayerByCitizenId() - for offline player lookups (ADDED)
    - Framework_HasItem() - check if player has item
    - Framework_GetMoney() - get player money (ADDED)
    - Add more as needed for your specific use case
]]















