-- Global Variables
local dogAttributes = {}
local playerDogCache = {}
local activeDogNetworks = {}
local resourceNameError = false
local EXPECTED_RESOURCE_NAME = "evo-k9-v3"

-- ====================================
-- UTILITY FUNCTIONS
-- ====================================

-- Debug logging
function customDebug(...)
    if Config.DevMode then
        print("[EVO-K9] DEBUG:", ...)
    end
end

-- Localization function
function _U(key, ...)
    local lang = Config.language
    if Locales[lang] and Locales[lang][key] then
        return string.format(Locales[lang][key], ...)
    end
    return key
end

-- Generate unique dog ID
function generateUniqueDogId()
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
    local dogId = nil
    local isUnique = false
    
    while not isUnique do
        dogId = ""
        for i = 1, 12 do
            local randPos = math.random(1, #chars)
            dogId = dogId .. chars:sub(randPos, randPos)
        end
        
        local count = MySQL.Sync.fetchScalar("SELECT COUNT(*) FROM evo_k9_dogs WHERE dogid = @dogid", {
            ["@dogid"] = dogId
        })
        
        if count == 0 then
            isUnique = true
        end
    end
    
    return dogId
end

-- ====================================
-- VERSION CHECK (DISABLED)
-- ====================================

-- Note: Version check disabled due to obfuscation bug

-- ====================================
-- DATABASE FUNCTIONS
-- ====================================

-- Assign dog IDs and citizen IDs to existing records
RegisterServerEvent("evo-k9:server:AssignDogIdsAndCitizenIds")
AddEventHandler("evo-k9:server:AssignDogIdsAndCitizenIds", function()
    MySQL.Async.fetchAll("SELECT id, citizenid, dogid FROM evo_k9_dogs", {}, function(results)
        for _, row in pairs(results) do
            local dogId = row.dogid
            local citizenId = row.citizenid
            
            if not dogId or dogId == "" then
                dogId = generateUniqueDogId()
            end
            
            if not citizenId or citizenId == "" then
                citizenId = "CITIZEN-" .. math.random(100000, 999999)
            end
            
            MySQL.Async.execute("UPDATE evo_k9_dogs SET dogid = @dogid, citizenid = @citizenid WHERE id = @id", {
                ["@dogid"] = dogId,
                ["@citizenid"] = citizenId,
                ["@id"] = row.id
            }, function(affectedRows)
                if affectedRows > 0 then
                    customDebug("Dog ID and Citizen ID updated successfully for dog ID: " .. row.id)
                end
            end)
        end
    end)
end)

-- Refresh SQL command
RegisterCommand("refreshsql", function(source)
    TriggerEvent("evo-k9:server:AssignDogIdsAndCitizenIds")
end)

-- ====================================
-- DOG DATA MANAGEMENT
-- ====================================

-- Load dog data
RegisterServerEvent("evo-k9:loadDogData")
AddEventHandler("evo-k9:loadDogData", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.fetchAll(
        "SELECT stamina, smell, attack, defence, intelligence FROM evo_k9_dogs WHERE citizenid = @citizenid AND dogid = @dogid",
        {
            ["@citizenid"] = citizenId,
            ["@dogid"] = dogId
        },
        function(results)
            if results[1] then
                dogAttributes[dogId] = {
                    stamina = results[1].stamina or 0,
                    smell = results[1].smell or 0,
                    attack = results[1].attack or 0,
                    defence = results[1].defence or 0,
                    intelligence = results[1].intelligence or 0
                }
            else
                dogAttributes[dogId] = {
                    stamina = 0,
                    smell = 0,
                    attack = 0,
                    defence = 0,
                    intelligence = 0
                }
            end
        end
    )
end)

-- Save dog data (outfit/appearance)
RegisterNetEvent("evo-k9:SERVER:SaveDogData")
AddEventHandler("evo-k9:SERVER:SaveDogData", function(dogType, dogId, outfitData)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    if not citizenId or not dogId then
        Framework_NotifyClient(src, _U("failed_to_save_dog_data"), "error")
        return
    end
    
    MySQL.Async.fetchScalar(
        "SELECT outfit FROM evo_k9_dogs WHERE citizenid = @citizenid AND dogid = @dogid",
        {
            ["@citizenid"] = citizenId,
            ["@dogid"] = dogId
        },
        function(existingOutfit)
            local outfit = {}
            if existingOutfit then
                outfit = json.decode(existingOutfit) or {}
            end
            
            -- Merge new outfit data
            for key, value in pairs(outfitData) do
                outfit[key] = value
            end
            
            local outfitJson = json.encode(outfit)
            
            MySQL.Async.execute(
                "INSERT INTO evo_k9_dogs (citizenid, dogid, outfit) VALUES (@citizenid, @dogid, @outfit) ON DUPLICATE KEY UPDATE outfit = @outfit",
                {
                    ["@citizenid"] = citizenId,
                    ["@dogid"] = dogId,
                    ["@outfit"] = outfitJson
                },
                function(affectedRows)
                    if affectedRows > 0 then
                        Framework_NotifyClient(src, _U("dog_data_saved_successfully"), "success")
                    else
                        Framework_NotifyClient(src, _U("failed_to_save_dog_data"), "error")
                    end
                end
            )
        end
    )
end)

-- Get dog attribute export
function GetDogAttribute(dogId, attribute)
    if dogAttributes[dogId] and dogAttributes[dogId][attribute] then
        return dogAttributes[dogId][attribute]
    end
    return nil
end
exports("GetDogAttribute", GetDogAttribute)

-- ====================================
-- DOG SEARCH FUNCTIONS
-- ====================================

-- Search person for illegal items
RegisterServerEvent("evo-k9:SERVER:SEARCH_PERSON")
AddEventHandler("evo-k9:SERVER:SEARCH_PERSON", function(targetId, dogId)
    local hasIllegal = HasIllegalItems(targetId, dogId)
    
    if hasIllegal then
        TriggerClientEvent("evo-k9:client:search_results", source, true, "person")
    else
        TriggerClientEvent("evo-k9:client:search_results", source, false, "person")
    end
end)

-- Search vehicle for illegal items
RegisterServerEvent("evo-k9:SERVER:SEARCH_VEHICLE")
AddEventHandler("evo-k9:SERVER:SEARCH_VEHICLE", function(vehicle, dogId, plate)
    SearchVehicle(source, vehicle, dogId, plate)
end)

-- ====================================
-- DOG MANAGEMENT
-- ====================================

-- Load all dogs for a player
RegisterNetEvent("evo-k9:server:LoadDogs")
AddEventHandler("evo-k9:server:LoadDogs", function()
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.fetchAll(
        "SELECT * FROM evo_k9_dogs WHERE citizenid = @citizenid",
        {["@citizenid"] = citizenId},
        function(results)
            for _, dog in ipairs(results) do
                if dog.outfit then
                    dog.outfit = json.decode(dog.outfit)
                end
            end
            TriggerClientEvent("evo-k9:client:LoadDogs", src, results)
        end
    )
end)

-- Create new dog
RegisterNetEvent("evo-k9:server:CreateDog")
AddEventHandler("evo-k9:server:CreateDog", function(name, model, color, outfit)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    local dogId = generateUniqueDogId()
    
    local finalOutfit = outfit or {
        head = {component = 0, color = color},
        mask = {component = 0, color = 0},
        jbib = {component = 0, color = 0},
        neck = {component = 0, color = 0},
        accessories = {component = 0, color = 0},
        arms = {component = 0, color = 0},
        feet = {component = 0, color = 0}
    }
    
    local outfitJson = json.encode(finalOutfit)
    
    MySQL.Async.execute(
        "INSERT INTO evo_k9_dogs (citizenid, dogid, name, model, outfit) VALUES (@citizenid, @dogid, @name, @model, @outfit)",
        {
            ["@citizenid"] = citizenId,
            ["@dogid"] = dogId,
            ["@name"] = name,
            ["@model"] = model,
            ["@outfit"] = outfitJson
        },
        function()
            CustomNotifyClient(src, _U("k9_dog_created_successfully"), "success", 2000)
        end
    )
end)

-- Remove dog
RegisterNetEvent("evo-k9:server:RemoveDog")
AddEventHandler("evo-k9:server:RemoveDog", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.execute(
        "DELETE FROM evo_k9_dogs WHERE citizenid = @citizenid AND dogid = @dogid",
        {
            ["@citizenid"] = citizenId,
            ["@dogid"] = dogId
        },
        function(affectedRows)
            if affectedRows > 0 then
                CustomNotifyClient(src, _U("k9_dog_removed_successfully"), "success", 2000)
            else
                CustomNotifyClient(src, _U("k9_dog_remove_failed"), "error", 2000)
            end
        end
    )
end)

-- Spawn K9
RegisterNetEvent("evo-k9:SERVER:SPAWN_K9")
AddEventHandler("evo-k9:SERVER:SPAWN_K9", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.fetchAll(
        "SELECT model, name, outfit FROM evo_k9_dogs WHERE dogid = @dogid",
        {["@dogid"] = dogId},
        function(results)
            if results and results[1] then
                local dogData = results[1]
                local model = dogData.model
                local name = dogData.name
                local outfit = json.decode(dogData.outfit)
                
                TriggerClientEvent("evo-k9:CLIENT:SPAWN_K9", src, model, name, dogId, outfit)
            else
                TriggerClientEvent("evo-k9:CLIENT:Notification", src, "Dog data not found!", "error", 2000)
            end
        end
    )
end)

-- ====================================
-- DOG CAGE MANAGEMENT
-- ====================================

-- Set dog in cage
RegisterNetEvent("evo-k9:SERVER:SET_DOG_IN_CAGE")
AddEventHandler("evo-k9:SERVER:SET_DOG_IN_CAGE", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    -- First, set all dogs to cage = 0
    MySQL.Async.execute(
        "UPDATE evo_k9_dogs SET cage = 0 WHERE citizenid = @citizenid",
        {["@citizenid"] = citizenId},
        function()
            -- Then set the specific dog to cage = 1
            MySQL.Async.execute(
                "UPDATE evo_k9_dogs SET cage = 1 WHERE dogid = @dogid",
                {["@dogid"] = dogId},
                function() end
            )
        end
    )
end)

-- Set dog cage to 0
RegisterNetEvent("evo-k9:SERVER:SET_DOG_CAGE_0")
AddEventHandler("evo-k9:SERVER:SET_DOG_CAGE_0", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.execute(
        "UPDATE evo_k9_dogs SET cage = 0 WHERE dogid = @dogid",
        {["@dogid"] = dogId},
        function() end
    )
end)

-- Fetch dog in cage
RegisterNetEvent("evo-k9:SERVER:FETCH_DOG_IN_CAGE")
AddEventHandler("evo-k9:SERVER:FETCH_DOG_IN_CAGE", function()
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    MySQL.Async.fetchAll(
        "SELECT * FROM evo_k9_dogs WHERE citizenid = @citizenid AND cage = 1",
        {["@citizenid"] = citizenId},
        function(results)
            if results and #results > 0 then
                local dogData = results[1]
                local dogId = dogData.dogid
                
                MySQL.Async.execute(
                    "UPDATE evo_k9_dogs SET cage = 0 WHERE dogid = @dogid",
                    {["@dogid"] = dogId},
                    function(affectedRows)
                        if affectedRows > 0 then
                            customDebug("Cage status updated to 0 for dog ID:", dogId)
                        else
                            customDebug("Failed to update cage status for dog ID:", dogId)
                        end
                    end
                )
                
                TriggerClientEvent("evo-k9:CLIENT:SPAWN_DOG", src, dogData)
            else
                CustomNotifyClient(src, _U("no_dog_in_cage"), "error")
            end
        end
    )
end)

-- ====================================
-- TRANSFER OWNERSHIP
-- ====================================

RegisterNetEvent("evo-k9:server:TransferOwnership")
AddEventHandler("evo-k9:server:TransferOwnership", function(targetPlayerId, dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    
    customDebug("[DEBUG] TransferOwnership called by src:", src, "for dogId:", dogId, "to playerId:", targetPlayerId)
    customDebug("[DEBUG] Current owner citizenid:", citizenId)
    
    local targetPlayer = Framework_GetPlayer(targetPlayerId)
    
    if targetPlayer then
        local newOwnerCitizenId = Framework_GetPlayerCitizenId(targetPlayer)
        customDebug("[DEBUG] New owner found. citizenid:", newOwnerCitizenId)
        
        MySQL.Async.execute(
            "UPDATE evo_k9_dogs SET citizenid = @newOwnerCitizenId WHERE dogid = @dogId AND citizenid = @citizenid",
            {
                ["@newOwnerCitizenId"] = newOwnerCitizenId,
                ["@dogId"] = dogId,
                ["@citizenid"] = citizenId
            },
            function(affectedRows)
                customDebug("[DEBUG] MySQL affectedRows:", affectedRows)
                
                if affectedRows > 0 then
                    customDebug("[DEBUG] Ownership transfer successful.")
                    CustomNotifyClient(src, _U("k9_ownership_transferred_successfully"), "success", 2000)
                    CustomNotifyClient(targetPlayerId, _U("new_owner_of_k9"), "success", 2000)
                else
                    customDebug("[DEBUG] Ownership transfer failed: No rows affected.")
                    CustomNotifyClient(src, _U("failed_to_transfer_k9_ownership"), "error", 2000)
                end
            end
        )
    else
        customDebug("[DEBUG] New owner player not found for playerId:", targetPlayerId)
        CustomNotifyClient(src, _U("failed_to_find_new_owner"), "error", 2000)
    end
end)

-- ====================================
-- ANIMATION SYSTEM
-- ====================================

-- Save animation
RegisterNetEvent("evo-k9:server:SaveAnimation")
AddEventHandler("evo-k9:server:SaveAnimation", function(dogId, category, subcategory, number, dict, name, duration)
    local src = source
    
    local newAnimation = {
        [category] = {
            [subcategory] = {
                category = category,
                subcategory = subcategory,
                number = number,
                dict = dict,
                name = name,
                duration = duration
            }
        }
    }
    
    MySQL.Async.fetchScalar(
        "SELECT animation FROM evo_k9_dogs WHERE dogid = @dogid",
        {["@dogid"] = dogId},
        function(existingData)
            local animations = {}
            if existingData then
                animations = json.decode(existingData) or {}
            end
            
            -- Merge new animation data
            for cat, subData in pairs(newAnimation) do
                if not animations[cat] then
                    animations[cat] = {}
                end
                for subcat, animData in pairs(subData) do
                    animations[cat][subcat] = animData
                end
            end
            
            local animationJson = json.encode(animations)
            
            MySQL.Async.execute(
                "UPDATE evo_k9_dogs SET animation = @animation WHERE dogid = @dogid",
                {
                    ["@animation"] = animationJson,
                    ["@dogid"] = dogId
                },
                function(affectedRows)
                    if affectedRows > 0 then
                        customDebug(string.format("Animation data saved for Dog ID %s", dogId))
                    else
                        customDebug(string.format("Failed to save animation data for Dog ID %s.", dogId))
                    end
                end
            )
        end
    )
end)

-- Get animation
RegisterNetEvent("evo-k9:server:GetAnimation")
AddEventHandler("evo-k9:server:GetAnimation", function(dogId, category, subcategory, dogEntity)
    local src = source
    
    MySQL.Async.fetchScalar(
        "SELECT animation FROM evo_k9_dogs WHERE dogid = @dogid",
        {["@dogid"] = dogId},
        function(animationData)
            if animationData then
                local animations = json.decode(animationData)
                
                if animations and animations[category] and animations[category][subcategory] then
                    local anim = animations[category][subcategory]
                    TriggerClientEvent("evo-k9:client:PlayAnimation2", src, anim.dict, anim.name, anim.duration, dogEntity)
                else
                    TriggerClientEvent("evo-k9:client:PlayAnimation2", src, nil, nil, nil, dogEntity)
                end
            else
                TriggerClientEvent("evo-k9:client:PlayAnimation2", src, nil, nil, nil, dogEntity)
            end
        end
    )
end)

-- ====================================
-- PET HEALTH SYSTEM
-- ====================================

RegisterNetEvent("evo-k9:server:revivePet")
AddEventHandler("evo-k9:server:revivePet", function(dogId, action)
    local src = source
    local player = Framework_GetPlayer(src)
    local citizenId = Framework_GetPlayerCitizenId(player)
    local newHealth = 0
    
    if action == "Heal" then
        newHealth = 200
    elseif action == "Revive" then
        newHealth = 200
        TriggerClientEvent("evo-k9:revivedog", src)
        
        if Config.Removeitem.k9revivekit then
            Framework_RemoveItem(src, "k9revivekit", 1)
        end
    end
    
    if dogId then
        MySQL.Async.execute(
            "UPDATE evo_k9_dogs SET health = @health WHERE citizenid = @citizenid AND dogid = @dogid",
            {
                ["@health"] = newHealth,
                ["@citizenid"] = citizenId,
                ["@dogid"] = dogId
            },
            function(affectedRows)
                if affectedRows > 0 then
                    CustomNotifyClient(src, _U("pet_process_success", action), "success", 2000)
                else
                    CustomNotifyClient(src, _U("failed_to_update_pets_health"), "error", 2000)
                end
            end
        )
    else
        CustomNotifyClient(src, _U("invalid_pet_entity"), "error", 2000)
    end
end)

-- ====================================
-- UI POSITION SYSTEM
-- ====================================

-- Fetch UI position
RegisterNetEvent("evo-k9:fetchUIPosition")
AddEventHandler("evo-k9:fetchUIPosition", function(dogId)
    local src = source
    
    if not dogId then return end
    
    MySQL.Async.fetchScalar(
        "SELECT ui_position FROM evo_k9_dogs WHERE dogid = ?",
        {dogId},
        function(uiPosition)
            if uiPosition then
                local position = json.decode(uiPosition)
                TriggerClientEvent("evo-k9:client:applyHudMenuPosition", src, position)
            else
                customDebug("⚠️ No UI position found for dogid:", dogId)
            end
        end
    )
end)

-- Update HUD menu position
RegisterNetEvent("evo-k9:updateHudMenuPosition")
AddEventHandler("evo-k9:updateHudMenuPosition", function(data)
    local src = source
    local player = Framework_GetPlayer(src)
    
    if not player then return end
    
    local dogId = data.dogid
    
    if not dogId then
        customDebug("No dogid provided in updateHudMenuPosition")
        return
    end
    
    local uiPosition = {
        hud = data.hud,
        menu = data.menu,
        active = true
    }
    
    MySQL.Async.execute(
        "UPDATE evo_k9_dogs SET ui_position = ? WHERE dogid = ?",
        {json.encode(uiPosition), dogId}
    )
    
    customDebug(string.format("✅ Updated UI for dogid %s:\n%s", dogId, json.encode(uiPosition)))
end)

-- Toggle HUD
RegisterNetEvent("evo-k9:server:ToggleHUD")
AddEventHandler("evo-k9:server:ToggleHUD", function(dogId, isActive)
    if not dogId then return end
    
    MySQL.Async.fetchScalar(
        "SELECT ui_position FROM evo_k9_dogs WHERE dogid = ?",
        {dogId},
        function(uiPosition)
            if uiPosition then
                local position = json.decode(uiPosition)
                
                if type(position) ~= "table" then return end
                
                position.active = (isActive == true)
                
                MySQL.Async.execute(
                    "UPDATE evo_k9_dogs SET ui_position = ? WHERE dogid = ?",
                    {json.encode(position), dogId}
                )
                
                customDebug(string.format("🟢 HUD active state set to %s for dogid %s", tostring(position.active), dogId))
            else
                customDebug("⚠️ No ui_position found for dogid:", dogId)
            end
        end
    )
end)

-- ====================================
-- USEABLE ITEMS
-- ====================================

Framework_CreateUseableItem("k9glowstick", function(source, item)
    evok9useglowstick(source)
end)

Framework_CreateUseableItem("k9weed", function(source, item)
    evok9useweedtrain(source)
end)

Framework_CreateUseableItem("attacktrain", function(source, item)
    evok9useattacktrain(source)
end)

Framework_CreateUseableItem("staminatrain", function(source, item)
    evok9usestaminatrain(source)
end)

-- ====================================
-- SHOP SYSTEM
-- ====================================

RegisterNetEvent("evo-k9:server:PurchaseItems")
AddEventHandler("evo-k9:server:PurchaseItems", function(paymentMethod, items, totalPrice)
    local src = source
    local player = Framework_GetPlayer(src)
    local canPurchase = false
    
    if paymentMethod == "cash" then
        local cash = Framework_GetMoney(src, "cash")
        if cash >= totalPrice then
            canPurchase = true
            Framework_RemoveMoney(src, "cash", totalPrice)
        end
    elseif paymentMethod == "card" then
        local bank = Framework_GetMoney(src, "bank")
        if bank >= totalPrice then
            canPurchase = true
            Framework_RemoveMoney(src, "bank", totalPrice)
        end
    end
    
    if canPurchase then
        for i = 1, #items do
            local item = items[i]
            local itemName = item.name
            local quantity = item.quantity or item.qty or 1
            
            if itemName and quantity then
                Framework_AddItem(src, itemName, quantity)
            end
        end
        
        CustomNotifyClient(src, _U("purchase_successful", totalPrice), "success", 2000)
    else
        CustomNotifyClient(src, _U("not_enough_money_for_purchase"), "error", 2000)
    end
end)

-- Add cage items
RegisterNetEvent("evo-k9:server:addcageitem")
AddEventHandler("evo-k9:server:addcageitem", function()
    local src = source
    Framework_AddItem(src, "k9cage", 1)
end)

RegisterNetEvent("evo-k9:server:addcageitem2")
AddEventHandler("evo-k9:server:addcageitem2", function()
    local src = source
    Framework_AddItem(src, "k9cage2", 1)
end)

-- Remove items
RegisterNetEvent("evo-k9:server:removeitems")
AddEventHandler("evo-k9:server:removeitems", function(itemName)
    local src = source
    Framework_RemoveItem(src, itemName, 1)
end)

-- ====================================
-- LEASH SYSTEM
-- ====================================

RegisterNetEvent("evo-k9:leash:attach")
AddEventHandler("evo-k9:leash:attach", function(dogNetId)
    local src = source
    TriggerClientEvent("evo-k9:leash:attach", -1, dogNetId, src)
end)

RegisterNetEvent("evo-k9:leash:detach")
AddEventHandler("evo-k9:leash:detach", function(dogNetId)
    local src = source
    customDebug("^3[LEASH] Player", src, "detaching leash from dog", dogNetId)
    TriggerClientEvent("evo-k9:leash:detach", -1, dogNetId, src)
end)

RegisterNetEvent("evo-k9:leash:release")
AddEventHandler("evo-k9:leash:release", function()
    local src = source
    TriggerClientEvent("evo-k9:leash:release", -1, src)
end)

RegisterNetEvent("evo-k9:leash:drop")
AddEventHandler("evo-k9:leash:drop", function(dogNetId, dropObject)
    local src = source
    customDebug("^3[LEASH] Player", src, "dropping leash - Dog:", dogNetId, "DropObject:", dropObject)
    TriggerClientEvent("evo-k9:leash:drop", -1, dogNetId, dropObject, src)
end)

RegisterNetEvent("evo-k9:leash:pickup")
AddEventHandler("evo-k9:leash:pickup", function(dogNetId, dropObject)
    local src = source
    customDebug("^3[LEASH] Player", src, "picking up leash - Dog:", dogNetId, "DropObject:", dropObject)
    TriggerClientEvent("evo-k9:leash:pickup", -1, dogNetId, dropObject, src)
end)

RegisterNetEvent("evo-k9:dog:died")
AddEventHandler("evo-k9:dog:died", function(dogNetId)
    local src = source
    customDebug("^3[LEASH] Dog died, broadcasting leash cleanup for dog", dogNetId)
    TriggerClientEvent("evo-k9:dog:died", -1, dogNetId)
end)

-- ====================================
-- DOG FLASHLIGHT
-- ====================================

RegisterNetEvent("dog:toggleFlashlight")
AddEventHandler("dog:toggleFlashlight", function(dogNetId, state)
    TriggerClientEvent("dog:setFlashlight", -1, dogNetId, state)
end)

-- ====================================
-- DOG ATTACK
-- ====================================

RegisterServerEvent("dog:attackPlayer")
AddEventHandler("dog:attackPlayer", function(targetId)
    TriggerClientEvent("dog:forceRagdoll", targetId)
end)

-- ====================================
-- DOG HOUSE SYSTEM
-- ====================================

RegisterNetEvent("evo-k9:loadHouses")
AddEventHandler("evo-k9:loadHouses", function()
    local src = source
    
    MySQL.Async.fetchAll("SELECT * FROM evo_k9_houses", {}, function(results)
        if not results or #results == 0 then
            TriggerClientEvent("evo-k9:receiveHouses", src, {})
            return
        end
        
        local houses = {}
        
        for _, row in ipairs(results) do
            customDebug("[DEBUG] row keys:", json.encode(row))
            
            local house = {
                id = row.id,
                name = row.name or "Unnamed",
                prop = row.prop,
                created_by = row.created_by,
                coords = json.decode(row.coords or "{}"),
                dog_spawn = json.decode(row.dog_spawn or "{}"),
                camera = json.decode(row.camera or "{}"),
                jobs = json.decode(row.jobs or "[]")
            }
            
            table.insert(houses, house)
        end
        
        TriggerClientEvent("evo-k9:receiveHouses", src, houses)
    end)
end)

RegisterNetEvent("evo-k9:server:DeleteDogHouse")
AddEventHandler("evo-k9:server:DeleteDogHouse", function(houseId)
    local src = source
    local player = Framework_GetPlayer(src)
    
    if not player then return end
    
    MySQL.Async.execute(
        "DELETE FROM evo_k9_houses WHERE id = @id",
        {["@id"] = houseId},
        function(affectedRows)
            if affectedRows > 0 then
                Framework_NotifyClient(src, _U("dog_house_deleted"), "success")
                TriggerClientEvent("evo-k9:client:removeGlobalHouse", -1, houseId)
                InvalidateHouseCache()
            end
        end
    )
end)

-- ====================================
-- ADMIN/DEV MANAGEMENT
-- ====================================

RegisterServerEvent("evo-k9:server:ManageDogDev")
AddEventHandler("evo-k9:server:ManageDogDev", function()
    local src = source
    
    MySQL.query("SELECT * FROM evo_k9_dogs", {}, function(results)
        if not results or #results == 0 then
            TriggerClientEvent("evo-k9:client:SendDogListDev", src, {})
            return
        end
        
        local dogList = {}
        local processedCount = 0
        local totalCount = #results
        
        for _, dog in ipairs(results) do
            -- Convert model hash to readable name
            if dog.model == "evok9_shepherd" then
                dog.model = "German Shepherd"
            elseif dog.model == "evok9_doberman" then
                dog.model = "Doberman"
            elseif dog.model == "evok9_pitbull" then
                dog.model = "Pitbull"
            elseif dog.model == "a_c_rottweiler" then
                dog.model = "Rottweiler"
            elseif dog.model == "a_c_husky" then
                dog.model = "Husky"
            elseif dog.model == "a_c_retriever" then
                dog.model = "Retriever"
            end
            
            FetchPlayerData(dog.citizenid, function(playerData)
                processedCount = processedCount + 1
                
                local ownerName
                if playerData and playerData.firstname then
                    ownerName = playerData.firstname .. " " .. playerData.lastname
                else
                    ownerName = "Unknown"
                end
                
                table.insert(dogList, {
                    id = dog.id,
                    name = dog.name,
                    breed = dog.model,
                    owner = ownerName
                })
                
                if processedCount == totalCount then
                    TriggerClientEvent("evo-k9:client:SendDogListDev", src, dogList)
                end
            end)
        end
    end)
end)

RegisterServerEvent("evo-k9:server:EditDogDev")
AddEventHandler("evo-k9:server:EditDogDev", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    
    MySQL.Async.fetchAll(
        "SELECT * FROM evo_k9_dogs WHERE id = @id",
        {["@id"] = dogId},
        function(results)
            if results and #results > 0 then
                local dog = results[1]
                
                -- Convert model to readable name
                if dog.model == "evok9_shepherd" then
                    dog.model = "German Shepherd"
                elseif dog.model == "evok9_doberman" then
                    dog.model = "Doberman"
                elseif dog.model == "evok9_pitbull" then
                    dog.model = "Pitbull"
                elseif dog.model == "a_c_rottweiler" then
                    dog.model = "Rottweiler"
                elseif dog.model == "a_c_husky" then
                    dog.model = "Husky"
                elseif dog.model == "a_c_retriever" then
                    dog.model = "Retriever"
                end
                
                FetchPlayerData(dog.citizenid, function(playerData)
                    local firstname = "Unknown"
                    local lastname = ""
                    
                    if playerData and playerData.firstname then
                        firstname = playerData.firstname
                    end
                    if playerData and playerData.lastname then
                        lastname = playerData.lastname
                    end
                    
                    local dogData = {
                        id = dog.id,
                        name = dog.name,
                        breed = dog.model,
                        attack = dog.attack,
                        defence = dog.defence,
                        stamina = dog.stamina,
                        smell = dog.smell,
                        owner = dog.citizenid,
                        ownerName = firstname .. " " .. lastname
                    }
                    
                    TriggerClientEvent("evo-k9:client:OpenDogEditMenuDev", src, dogData)
                end)
            else
                Framework_NotifyClient(src, _U("dog_not_found"), "error")
            end
        end
    )
end)

RegisterServerEvent("evo-k9:server:SaveDogEditDev")
AddEventHandler("evo-k9:server:SaveDogEditDev", function(dogData)
    local src = source
    local player = Framework_GetPlayer(src)
    
    if not player then return end
    
    local updateData = {
        id = dogData.id,
        name = dogData.name,
        attack = dogData.attack,
        defence = dogData.defence,
        stamina = dogData.stamina,
        smell = dogData.smell
    }
    
    MySQL.Async.execute(
        "UPDATE evo_k9_dogs SET name = @name, attack = @attack, defence = @defence, stamina = @stamina, smell = @smell WHERE id = @id",
        {
            ["@name"] = updateData.name,
            ["@attack"] = updateData.attack,
            ["@defence"] = updateData.defence,
            ["@stamina"] = updateData.stamina,
            ["@smell"] = updateData.smell,
            ["@id"] = updateData.id
        },
        function(affectedRows)
            if affectedRows > 0 then
                Framework_NotifyClient(src, _U("dog_details_updated_successfully"), "success")
            else
                Framework_NotifyClient(src, _U("failed_to_update_dog_details"), "error")
            end
        end
    )
end)

RegisterServerEvent("evo-k9:server:ReviveorDeleteDogEditDev")
AddEventHandler("evo-k9:server:ReviveorDeleteDogEditDev", function(dogId, action)
    local src = source
    
    if action == "revive" then
        MySQL.Async.execute(
            "UPDATE evo_k9_dogs SET health = 200 WHERE id = @id",
            {["@id"] = dogId},
            function(affectedRows)
                if affectedRows > 0 then
                    Framework_NotifyClient(src, _U("dog_revived_successfully"), "success")
                else
                    Framework_NotifyClient(src, _U("failed_to_revive_dog"), "error")
                end
            end
        )
    elseif action == "delete" then
        MySQL.Async.execute(
            "DELETE FROM evo_k9_dogs WHERE id = @id",
            {["@id"] = dogId},
            function(affectedRows)
                if affectedRows > 0 then
                    Framework_NotifyClient(src, _U("dog_deleted_successfully"), "success")
                else
                    Framework_NotifyClient(src, _U("failed_to_delete_dog"), "error")
                end
            end
        )
    end
end)

-- ====================================
-- RESOURCE NAME VALIDATION
-- ====================================

local function CheckResourceName()
    local currentName = GetCurrentResourceName()
    
    if currentName ~= EXPECTED_RESOURCE_NAME then
        customDebug("^1ERROR: The resource name has changed!^7")
        customDebug("^1Expected resource name: " .. EXPECTED_RESOURCE_NAME .. "^7")
        customDebug("^1Current resource name: " .. currentName .. "^7")
        
        TriggerClientEvent("chat:addMessage", -1, {
            args = {"^1ERROR: The resource name has changed! Check server console for details."}
        })
        
        StopResource(currentName)
        resourceNameError = true
    else
        resourceNameError = false
        customDebug("^2Resource name is correct. Starting the script.^7")
    end
end

Citizen.CreateThread(function()
    CheckResourceName()
end)

Citizen.CreateThread(function()
    while resourceNameError do
        CheckResourceName()
        Citizen.Wait(10000)
    end
end)

-- ====================================
-- PLAYER DISCONNECT HANDLER
-- ====================================

AddEventHandler("playerDropped", function(reason)
    local src = source
    
    customDebug("^3[INFO] Player disconnected (ID: " .. src .. "), despawning K9 if active")
    
    TriggerClientEvent("evo-k9:client:despawnOnDisconnect", src)
    
    -- Clean up dog network ID
    if activeDogNetworks[src] then
        local dogEntity = NetworkGetEntityFromNetworkId(activeDogNetworks[src])
        if dogEntity and dogEntity ~= 0 then
            DeleteEntity(dogEntity)
        end
        activeDogNetworks[src] = nil
    end
    
    -- Clean up cache
    if _lastUpdate then
        _lastUpdate[src] = nil
    end
    if _loadingHousesFor then
        _loadingHousesFor[src] = nil
    end
end)

-- ====================================
-- DOG NETWORK REGISTRATION
-- ====================================

RegisterNetEvent("evo-k9:server:RegisterDogNet")
AddEventHandler("evo-k9:server:RegisterDogNet", function(dogNetId)
    local src = source
    activeDogNetworks[src] = dogNetId
end)

RegisterNetEvent("evo-k9:server:UnregisterDogNet")
AddEventHandler("evo-k9:server:UnregisterDogNet", function()
    local src = source
    
    if activeDogNetworks[src] then
        local dogEntity = NetworkGetEntityFromNetworkId(activeDogNetworks[src])
        if dogEntity and dogEntity ~= 0 then
            DeleteEntity(dogEntity)
        end
    end
    
    activeDogNetworks[src] = nil
end)

-- ====================================
-- AREA SEARCH
-- ====================================

RegisterNetEvent("evo-k9:getPlayerCoords")
AddEventHandler("evo-k9:getPlayerCoords", function(playerId)
    local ped = GetPlayerPed(playerId)
    local coords = GetEntityCoords(ped)
    TriggerClientEvent("evo-k9:sendPlayerCoords", playerId, coords)
end)

RegisterServerEvent("evo-k9:searchArea")
AddEventHandler("evo-k9:searchArea", function(maxRadius, minRadius, dogNetId)
    local src = source
    local dogEntity = NetworkGetEntityFromNetworkId(dogNetId)
    
    if not dogEntity then return end
    
    local dogCoords = GetEntityCoords(dogEntity)
    local playersInRange = {}
    
    for _, playerId in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(playerId)
        local pedCoords = GetEntityCoords(ped)
        local distance = #(pedCoords - dogCoords)
        
        if distance <= maxRadius and distance >= minRadius then
            table.insert(playersInRange, {
                coords = pedCoords,
                playerId = playerId
            })
        end
    end
    
    TriggerClientEvent("evo-k9:returnPlayersInRange", src, playersInRange)
end)

-- ====================================
-- FETCH DOG DATA
-- ====================================

RegisterServerEvent("evo-k9:fetchDogData")
AddEventHandler("evo-k9:fetchDogData", function(dogId)
    local src = source
    local player = Framework_GetPlayer(src)
    
    if player then
        local citizenId = Framework_GetPlayerCitizenId(player)
        
        MySQL.Async.fetchAll(
            "SELECT name, health, hunger, thirst, stamina, smell, attack, defence, intelligence, model FROM evo_k9_dogs WHERE citizenid = @citizenid AND dogid = @dogid",
            {
                ["@citizenid"] = citizenId,
                ["@dogid"] = dogId
            },
            function(results)
                if results and #results > 0 then
                    local dog = results[1]
                    
                    TriggerClientEvent("evo-k9:receiveDogData", src, {
                        dogid = dogId,
                        name = dog.name,
                        health = dog.health,
                        hunger = dog.hunger,
                        thirst = dog.thirst,
                        stamina = dog.stamina,
                        smell = dog.smell,
                        attack = dog.attack,
                        defence = dog.defence,
                        intelligence = dog.intelligence,
                        model = dog.model
                    })
                end
            end
        )
    else
        customDebug("Player not found for source: " .. src)
    end
end)

-- ====================================
-- PREVIEW DOG
-- ====================================

RegisterNetEvent("evo-k9:SERVER:PREVIEW_DOG")
AddEventHandler("evo-k9:SERVER:PREVIEW_DOG", function(dogId)
    local src = source
    
    MySQL.Async.fetchAll(
        "SELECT model, name, outfit FROM evo_k9_dogs WHERE dogid = @dogid",
        {["@dogid"] = dogId},
        function(results)
            if results and results[1] then
                local dog = results[1]
                local model = dog.model
                local name = dog.name
                local outfit = json.decode(dog.outfit)
                
                TriggerClientEvent("evo-k9:client:DisplayPreviewDog", src, model, name, outfit)
            else
                CustomNotifyClient(src, "Dog data not found!", "error", 2000)
            end
        end
    )
end)

customDebug("^2[EVO-K9-V3] Server script loaded successfully!^7")