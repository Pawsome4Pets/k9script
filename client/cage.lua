local targetSystem = Config.target

if targetSystem == "ox_target" then
    -- ============================================================
    -- SPAWN K9 CAGE (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:SPAWNK9CAGE", function()
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local forwardVector = GetEntityForwardVector(playerPed)
        local spawnPos = playerCoords + (forwardVector * 1.5)
        
        -- Load cage model
        RequestModel("evo_dog-portable")
        while not HasModelLoaded("evo_dog-portable") do
            Wait(1)
        end
        
        -- Create cage object
        local cageObj = CreateObject("evo_dog-portable", spawnPos.x, spawnPos.y, spawnPos.z, true, true, true)
        
        -- Get network ID
        local netId = NetworkGetNetworkIdFromEntity(cageObj)
        while not netId or netId == 0 do
            Wait(10)
            netId = NetworkGetNetworkIdFromEntity(cageObj)
        end
        
        -- Setup networking
        NetworkRegisterEntityAsNetworked(cageObj)
        SetNetworkIdCanMigrate(netId, true)
        SetNetworkIdExistsOnAllMachines(netId, true)
        SetEntityHeading(cageObj, playerHeading)
        FreezeEntityPosition(cageObj, true)
        PlaceObjectOnGroundProperly(cageObj)
        
        -- Setup ox_target interactions
        customDebug("[DEBUG] Removing ox_target entity: NetID", netId)
        exports.ox_target:removeEntity(netId)
        exports.ox_target:removeModel(-774169109)
        Wait(500)
        
        customDebug("[DEBUG] Successfully removed ox_target entity:", netId)
        exports.ox_target:addModel(-774169109, {
            {
                type = "client",
                event = "evo-k9:CLIENT:OPEN_CAGE_DOOR",
                icon = "fas fa-door-open",
                label = "Open Cage Door",
                args = {cage = netId}
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                args = {cage = netId}
            }
        }, 2.5)
        
        customDebug("[DEBUG] Added ox_target to new cage: NetID", netId)
    end)

    -- ============================================================
    -- SPAWN K9 CAGE IN HAND (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:SPAWNK9CAGE_INHAND", function()
        local playerPed = PlayerPedId()
        local animDict = "anim@heists@box_carry@"
        local animName = "idle"
        local modelName = "evo_dog-portable"
        local boneIndex = 28422
        local attachOffset = {
            x = -0.01, y = -0.56, z = -0.5,
            xRot = 0.0, yRot = 0.0, zRot = 180.72
        }
        
        -- Load model
        RequestModel(modelName)
        while not HasModelLoaded(modelName) do
            Wait(1)
        end
        
        -- Load animation
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do
            Wait(1)
        end
        
        -- Play carrying animation
        TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 50, 0, false, false, false)
        
        -- Create and attach cage
        local cageObj = CreateObject(GetHashKey(modelName), 0, 0, 0, true, true, true)
        AttachEntityToEntity(
            cageObj, playerPed, 
            GetPedBoneIndex(playerPed, boneIndex),
            attachOffset.x, attachOffset.y, attachOffset.z,
            attachOffset.xRot, attachOffset.yRot, attachOffset.zRot,
            false, false, false, true, 2, true
        )
        
        -- Wait for player to place cage
        local carrying = true
        while carrying do
            Wait(0)
            
            local helpText = _U("put_cage_on_ground")
            SendNUIMessage({
                action = "drawtext",
                type = "show",
                content = helpText
            })
            
            if IsControlPressed(0, 38) then -- E key
                carrying = false
                DeleteObject(cageObj)
                ClearPedTasks(playerPed)
                TriggerEvent("evo-k9:CLIENT:SPAWNK9CAGE")
                
                SendNUIMessage({
                    action = "drawtext",
                    type = "hide",
                    content = helpText
                })
            end
        end
        
        TriggerServerEvent("evo-k9:server:removeitems", "k9cage")
        Compat_ItemBox("k9cage", "remove")
    end)

    -- ============================================================
    -- OPEN CAGE DOOR (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:OPEN_CAGE_DOOR", function(data)
        local netId = data.args and data.args.cage
        if not netId or netId == 0 then return end
        
        local cageEntity = NetworkGetEntityFromNetworkId(netId)
        if not DoesEntityExist(cageEntity) then return end
        
        local cageCoords = GetEntityCoords(cageEntity)
        local cageHeading = GetEntityHeading(cageEntity)
        
        -- Delete closed cage
        DeleteEntity(cageEntity)
        
        -- Load open cage model
        RequestModel("evo_dog-portable-open")
        while not HasModelLoaded("evo_dog-portable-open") do
            Wait(10)
        end
        
        -- Create open cage
        local openCage = CreateObject("evo_dog-portable-open", cageCoords.x, cageCoords.y, cageCoords.z, true, true, true)
        
        -- Get network ID
        local openNetId = NetworkGetNetworkIdFromEntity(openCage)
        while not openNetId or openNetId == 0 do
            Wait(10)
            openNetId = NetworkGetNetworkIdFromEntity(openCage)
        end
        
        -- Setup networking
        SetNetworkIdCanMigrate(openNetId, true)
        SetNetworkIdExistsOnAllMachines(openNetId, true)
        SetEntityHeading(openCage, cageHeading)
        FreezeEntityPosition(openCage, true)
        PlaceObjectOnGroundProperly(openCage)
        
        -- Setup ox_target for open cage
        exports.ox_target:addEntity(openNetId, {
            {
                name = "fetch_dog",
                event = "evo-k9:CLIENT:FETCH_AND_SPAWN_DOG",
                icon = "fas fa-paw",
                label = "Call Dog",
                groups = {"police"}
            },
            {
                name = "call_dog_inside",
                event = "evo-k9:CLIENT:Call_Dog_Cage",
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                args = {cage = openNetId}
            },
            {
                name = "close_cage",
                event = "evo-k9:CLIENT:CLOSE_CAGE_DOOR",
                icon = "fas fa-door-closed",
                label = "Close Cage Door",
                args = {cage = openNetId}
            }
        })
    end)

    -- ============================================================
    -- CLOSE CAGE DOOR (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:CLOSE_CAGE_DOOR", function(data)
        local netId = data.args and data.args.cage
        
        if not netId or netId == 0 then
            customDebug("[ERROR] CLOSE_CAGE_DOOR: Invalid or missing NetID!")
            return
        end
        
        local cageEntity = NetworkGetEntityFromNetworkId(netId)
        if not DoesEntityExist(cageEntity) then
            customDebug("[ERROR] CLOSE_CAGE_DOOR: Cage entity does not exist! NetID:", netId)
            return
        end
        
        -- Remove ox_target
        customDebug("[DEBUG] Removing ox_target before closing cage: NetID", netId)
        exports.ox_target:removeEntity(netId)
        exports.ox_target:removeModel(-774169109)
        Wait(500)
        customDebug("[DEBUG] Successfully removed ox_target for closing:", netId)
        
        local cageCoords = GetEntityCoords(cageEntity)
        local cageHeading = GetEntityHeading(cageEntity)
        
        -- Delete open cage
        DeleteEntity(cageEntity)
        
        -- Load closed cage model
        RequestModel("evo_dog-portable")
        while not HasModelLoaded("evo_dog-portable") do
            Wait(1)
        end
        
        -- Create closed cage
        local closedCage = CreateObject("evo_dog-portable", cageCoords.x, cageCoords.y, cageCoords.z, true, true, true)
        SetEntityHeading(closedCage, cageHeading)
        FreezeEntityPosition(closedCage, true)
        PlaceObjectOnGroundProperly(closedCage)
        NetworkRegisterEntityAsNetworked(closedCage)
        SetEntityAsMissionEntity(closedCage, true, true)
        
        -- Get network ID
        local closedNetId = NetworkGetNetworkIdFromEntity(closedCage)
        while not closedNetId or closedNetId == 0 do
            Wait(10)
            closedNetId = NetworkGetNetworkIdFromEntity(closedCage)
        end
        
        if not closedNetId or closedNetId == 0 then
            customDebug("[ERROR] CLOSE_CAGE_DOOR: Failed to get a valid NetID for the closed cage!")
            return
        end
        
        -- Setup networking
        SetNetworkIdCanMigrate(closedNetId, true)
        SetNetworkIdExistsOnAllMachines(closedNetId, true)
        
        -- Add ox_target for closed cage
        customDebug("[DEBUG] Adding ox_target for closed cage: NetID", closedNetId)
        exports.ox_target:addEntity(closedNetId, {
            {
                type = "client",
                event = "evo-k9:CLIENT:OPEN_CAGE_DOOR",
                icon = "fas fa-door-open",
                label = "Open Cage Door",
                args = {cage = closedNetId}
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                args = {cage = closedNetId}
            }
        })
        customDebug("[DEBUG] Successfully added ox_target to closed cage: NetID", closedNetId)
    end)

    -- ============================================================
    -- PICKUP CAGE (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:PICKUP_CAGE", function(data)
        local netId = data.args and data.args.cage
        if not netId or netId == 0 then return end
        
        local cageEntity = NetworkGetEntityFromNetworkId(netId)
        if not DoesEntityExist(cageEntity) then
            customDebug("[ERROR] PICKUP_CAGE: Cage does not exist! NetID:", netId)
            return
        end
        
        -- Remove ox_target
        customDebug("[DEBUG] Removing ox_target entity before pickup: NetID", netId)
        exports.ox_target:removeEntity(netId)
        exports.ox_target:removeModel(-774169109)
        Wait(500)
        customDebug("[DEBUG] Successfully removed ox_target for pickup:", netId)
        
        DeleteEntity(cageEntity)
        customDebug("[DEBUG] Cage entity deleted successfully: NetID", netId)
        
        TriggerServerEvent("evo-k9:server:addcageitem")
    end)

    -- ============================================================
    -- CALL DOG TO CAGE (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:Call_Dog_Cage", function(data)
        local netId = data.args and data.args.cage
        if not netId or netId == 0 then return end
        
        local cageEntity = NetworkGetEntityFromNetworkId(netId)
        if not DoesEntityExist(cageEntity) then return end
        
        local dogId = DOG_INFO.dogid
        local dogPed = GetDogPed()
        
        if DoesEntityExist(dogPed) then
            local cageCoords = GetEntityCoords(cageEntity)
            
            -- Send dog to cage
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            TaskGoStraightToCoord(dogPed, cageCoords.x, cageCoords.y, cageCoords.z, 100.0, -1, 0.0, 0.0)
            Wait(5000)
            
            -- Place dog in cage
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            SetEntityCoords(dogPed, cageCoords.x, cageCoords.y, cageCoords.z - 0.5, false, false, false, true)
            SetEntityHeading(dogPed, GetEntityHeading(cageEntity))
        end
        
        TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
    end)

    -- ============================================================
    -- FETCH AND SPAWN DOG FROM CAGE (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:FETCH_AND_SPAWN_DOG", function()
        local dogId = DOG_INFO.dogid
        
        if not dogId then
            TriggerServerEvent("evo-k9:SERVER:FETCH_DOG_IN_CAGE")
        else
            CustomNotify(_U("already_have_dog_outside"), "error", 2000)
        end
    end)

    -- ============================================================
    -- SPAWN DOG (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:SPAWN_DOG", function(data)
        local model = data.model
        local name = data.name
        local dogId = data.dogid
        local outfit = json.decode(data.outfit)
        
        TriggerEvent("evo-k9:CLIENT:SPAWN_K9", model, name, dogId, outfit, 1)
    end)

    -- ============================================================
    -- CAGE 2 VARIANTS (ox_target version)
    -- ============================================================
    RegisterNetEvent("evo-k9:CLIENT:SPAWNCAGE2", function()
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local forwardVector = GetEntityForwardVector(playerPed)
        local spawnPos = playerCoords + (forwardVector * 1.5)
        
        RequestModel("evo_dog-portable-2")
        while not HasModelLoaded("evo_dog-portable-2") do
            Wait(1)
        end
        
        local cageObj = CreateObject("evo_dog-portable-2", spawnPos.x, spawnPos.y, spawnPos.z, true, true, true)
        
        local netId = NetworkGetNetworkIdFromEntity(cageObj)
        while not netId or netId == 0 do
            Wait(10)
            netId = NetworkGetNetworkIdFromEntity(cageObj)
        end
        
        NetworkRegisterEntityAsNetworked(cageObj)
        SetNetworkIdCanMigrate(netId, true)
        SetNetworkIdExistsOnAllMachines(netId, true)
        SetEntityHeading(cageObj, playerHeading)
        FreezeEntityPosition(cageObj, true)
        PlaceObjectOnGroundProperly(cageObj)
        
        exports.ox_target:removeEntity(netId)
        exports.ox_target:removeModel("evo_dog-portable-2")
        Wait(500)
        
        exports.ox_target:addModel("evo_dog-portable-2", {
            {
                type = "client",
                event = "evo-k9:CLIENT:FETCH_AND_SPAWN_DOG_CAGE2",
                icon = "fas fa-paw",
                label = "Call Dog",
                args = {cage = netId}
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:Call_Dog_Cage2",
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                args = {cage = netId}
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE2",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                args = {cage = netId}
            }
        }, 2.5)
    end)

    RegisterNetEvent("evo-k9:CLIENT:SPAWNCAGE2_INHAND", function()
        local playerPed = PlayerPedId()
        local animDict = "anim@heists@box_carry@"
        local animName = "idle"
        local modelName = "evo_dog-portable-2"
        local boneIndex = 28422
        local attachOffset = {
            x = -0.01, y = -0.56, z = -0.5,
            xRot = 0.0, yRot = 0.0, zRot = 180.72
        }
        
        RequestModel(modelName)
        while not HasModelLoaded(modelName) do
            Wait(1)
        end
        
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do
            Wait(1)
        end
        
        TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 50, 0, false, false, false)
        
        local cageObj = CreateObject(GetHashKey(modelName), 0, 0, 0, true, true, true)
        AttachEntityToEntity(
            cageObj, playerPed,
            GetPedBoneIndex(playerPed, boneIndex),
            attachOffset.x, attachOffset.y, attachOffset.z,
            attachOffset.xRot, attachOffset.yRot, attachOffset.zRot,
            false, false, false, true, 2, true
        )
        
        local carrying = true
        while carrying do
            Wait(0)
            
            local helpText = _U("put_cage2_on_ground")
            SendNUIMessage({
                action = "drawtext",
                type = "show",
                content = helpText
            })
            
            if IsControlPressed(0, 38) then
                carrying = false
                DeleteObject(cageObj)
                ClearPedTasks(playerPed)
                TriggerEvent("evo-k9:CLIENT:SPAWNCAGE2")
                SendNUIMessage({
                    action = "drawtext",
                    type = "hide",
                    content = helpText
                })
            end
        end
        
        TriggerServerEvent("evo-k9:server:removeitems", "k9cage2")
        Compat_ItemBox("k9cage2", "remove")
    end)

    RegisterNetEvent("evo-k9:CLIENT:PICKUP_CAGE2", function(data)
        local netId = data.args and data.args.cage
        if not netId or netId == 0 then return end
        
        local cageEntity = NetworkGetEntityFromNetworkId(netId)
        if not DoesEntityExist(cageEntity) then return end
        
        exports.ox_target:removeEntity(netId)
        exports.ox_target:removeModel("evo_dog-portable-2")
        Wait(500)
        
        DeleteEntity(cageEntity)
        
        if dogisincage2 then
            DespawnK9()
            TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogid)
        end
        
        TriggerServerEvent("evo-k9:server:addcageitem2")
    end)

    RegisterNetEvent("evo-k9:CLIENT:Call_Dog_Cage2", function(data)
        local cageEntity = data.cage2
        local dogId = DOG_INFO.dogid
        local dogPed = GetDogPed()
        local cageCoords = GetEntityCoords(cageEntity)
        cagePos = cageCoords
        
        if DoesEntityExist(dogPed) then
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            TaskGoStraightToCoord(dogPed, cagePos.x, cagePos.y, cagePos.z, 100.0, -1, 0.0, 0.0)
            following = false
            dogisincage2 = true
            Wait(5000)
            
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            SetEntityCoords(dogPed, cagePos.x, cagePos.y, cagePos.z - 0.5, false, false, false, true)
            SetEntityHeading(dogPed, cageHeading)
        end
        
        TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
    end)

    RegisterNetEvent("evo-k9:CLIENT:FETCH_AND_SPAWN_DOG_CAGE2", function()
        local dogId = DOG_INFO.dogid
        
        if not dogId then
            TriggerServerEvent("evo-k9:SERVER:FETCH_DOG_IN_CAGE")
        else
            CustomNotify(_U("already_have_dog_outside"), "error", 2000)
        end
    end)

else
    -- ============================================================
    -- NON-OX_TARGET VERSION (QB-Target or other)
    -- ============================================================
    
    RegisterNetEvent("evo-k9:CLIENT:SPAWNK9CAGE", function()
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local forwardVector = GetEntityForwardVector(playerPed)
        local spawnPos = playerCoords + (forwardVector * 1.5)
        
        RequestModel("evo_dog-portable")
        while not HasModelLoaded("evo_dog-portable") do
            Wait(1)
        end
        
        local cageObj = CreateObject("evo_dog-portable", spawnPos.x, spawnPos.y, spawnPos.z, true, true, true)
        SetEntityHeading(cageObj, playerHeading)
        FreezeEntityPosition(cageObj, true)
        PlaceObjectOnGroundProperly(cageObj)
        setupClosedCageTarget(cageObj)
    end)

    RegisterNetEvent("evo-k9:CLIENT:SPAWNK9CAGE_INHAND", function()
        local playerPed = PlayerPedId()
        local animDict = "anim@heists@box_carry@"
        local animName = "idle"
        local modelName = "evo_dog-portable"
        local boneIndex = 28422
        local attachOffset = {
            x = -0.01, y = -0.56, z = -0.5,
            xRot = 0.0, yRot = 0.0, zRot = 180.72
        }
        
        RequestModel(modelName)
        while not HasModelLoaded(modelName) do
            Wait(1)
        end
        
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do
            Wait(1)
        end
        
        TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 50, 0, false, false, false)
        
        local cageObj = CreateObject(GetHashKey(modelName), 0, 0, 0, true, true, true)
        AttachEntityToEntity(
            cageObj, playerPed,
            GetPedBoneIndex(playerPed, boneIndex),
            attachOffset.x, attachOffset.y, attachOffset.z,
            attachOffset.xRot, attachOffset.yRot, attachOffset.zRot,
            false, false, false, true, 2, true
        )
        
        local carrying = true
        while carrying do
            Wait(0)
            
            local helpText = _U("put_cage_on_ground")
            SendNUIMessage({
                action = "drawtext",
                type = "show",
                content = helpText
            })
            
            if IsControlPressed(0, 38) then
                carrying = false
                DeleteObject(cageObj)
                ClearPedTasks(playerPed)
                TriggerEvent("evo-k9:CLIENT:SPAWNK9CAGE")
                SendNUIMessage({
                    action = "drawtext",
                    type = "hide",
                    content = helpText
                })
            end
        end
        
        TriggerServerEvent("evo-k9:server:removeitems", "k9cage")
        Compat_ItemBox("k9cage", "remove")
    end)

    RegisterNetEvent("evo-k9:CLIENT:OPEN_CAGE_DOOR", function(data)
        local cageEntity = data.cage
        local cageCoords = GetEntityCoords(cageEntity)
        local cageHeading = GetEntityHeading(cageEntity)
        
        cagePos = cageCoords
        cageHeading = cageHeading
        cageisopen = true
        
        DeleteEntity(cageEntity)
        
        RequestModel("evo_dog-portable-open")
        while not HasModelLoaded("evo_dog-portable-open") do
            Wait(1)
        end
        
        local openCage = CreateObject("evo_dog-portable-open", cagePos.x, cagePos.y, cagePos.z, true, true, true)
        SetEntityHeading(openCage, cageHeading)
        FreezeEntityPosition(openCage, true)
        PlaceObjectOnGroundProperly(openCage)
        setupOpenCageTarget(openCage)
    end)

    RegisterNetEvent("evo-k9:CLIENT:CLOSE_CAGE_DOOR", function(data)
        local cageEntity = data.cage
        local cageCoords = GetEntityCoords(cageEntity)
        local cageHeading = GetEntityHeading(cageEntity)
        
        cagePos = cageCoords
        cageHeading = cageHeading
        
        DeleteEntity(cageEntity)
        
        RequestModel("evo_dog-portable")
        while not HasModelLoaded("evo_dog-portable") do
            Wait(1)
        end
        
        local closedCage = CreateObject("evo_dog-portable", cagePos.x, cagePos.y, cagePos.z, true, true, true)
        SetEntityHeading(closedCage, cageHeading)
        FreezeEntityPosition(closedCage, true)
        PlaceObjectOnGroundProperly(closedCage)
        setupClosedCageTarget(closedCage)
    end)

    RegisterNetEvent("evo-k9:CLIENT:PICKUP_CAGE", function(data)
        local cageEntity = data.cage
        cageisopen = false
        local dogId = DOG_INFO.dogid
        
        removeCageTargetEntity(cageEntity)
        DeleteEntity(cageEntity)
        
        if dogisincage then
            DespawnK9()
            TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
        end
        
        TriggerServerEvent("evo-k9:server:addcageitem")
    end)

    RegisterNetEvent("evo-k9:CLIENT:Call_Dog_Cage", function(data)
        local cageEntity = data.cage
        local dogId = DOG_INFO.dogid
        local dogPed = GetDogPed()
        
        if DoesEntityExist(dogPed) then
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            TaskGoStraightToCoord(dogPed, cagePos.x, cagePos.y, cagePos.z, 100.0, -1, 0.0, 0.0)
            following = false
            dogisincage = true
            Wait(5000)
            
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            SetEntityCoords(dogPed, cagePos.x, cagePos.y, cagePos.z - 0.5, false, false, false, true)
            SetEntityHeading(dogPed, cageHeading)
        end
        
        TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
    end)

    RegisterNetEvent("evo-k9:CLIENT:FETCH_AND_SPAWN_DOG", function()
        local dogId = DOG_INFO.dogid
        
        if not dogId then
            TriggerServerEvent("evo-k9:SERVER:FETCH_DOG_IN_CAGE")
        else
            CustomNotify(_U("already_have_dog_outside"), "error", 2000)
        end
    end)

    RegisterNetEvent("evo-k9:CLIENT:SPAWN_DOG", function(data)
        local model = data.model
        local name = data.name
        local dogId = data.dogid
        local outfit = json.decode(data.outfit)
        
        TriggerEvent("evo-k9:CLIENT:SPAWN_K9", model, name, dogId, outfit, 1)
    end)

    -- Cage 2 variants (non-ox_target)
    RegisterNetEvent("evo-k9:CLIENT:SPAWNCAGE2", function()
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local forwardVector = GetEntityForwardVector(playerPed)
        local spawnPos = playerCoords + (forwardVector * 1.5)
        
        RequestModel("evo_dog-portable-2")
        while not HasModelLoaded("evo_dog-portable-2") do
            Wait(1)
        end
        
        local cageObj = CreateObject("evo_dog-portable-2", spawnPos.x, spawnPos.y, spawnPos.z, true, true, true)
        SetEntityHeading(cageObj, playerHeading)
        FreezeEntityPosition(cageObj, true)
        PlaceObjectOnGroundProperly(cageObj)
        setupCage2Target(cageObj)
    end)

    RegisterNetEvent("evo-k9:CLIENT:SPAWNCAGE2_INHAND", function()
        local playerPed = PlayerPedId()
        local animDict = "anim@heists@box_carry@"
        local animName = "idle"
        local modelName = "evo_dog-portable-2"
        local boneIndex = 28422
        local attachOffset = {
            x = -0.01, y = -0.56, z = -0.5,
            xRot = 0.0, yRot = 0.0, zRot = 180.72
        }
        
        RequestModel(modelName)
        while not HasModelLoaded(modelName) do
            Wait(1)
        end
        
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do
            Wait(1)
        end
        
        TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 50, 0, false, false, false)
        
        local cageObj = CreateObject(GetHashKey(modelName), 0, 0, 0, true, true, true)
        AttachEntityToEntity(
            cageObj, playerPed,
            GetPedBoneIndex(playerPed, boneIndex),
            attachOffset.x, attachOffset.y, attachOffset.z,
            attachOffset.xRot, attachOffset.yRot, attachOffset.zRot,
            false, false, false, true, 2, true
        )
        
        local carrying = true
        while carrying do
            Wait(0)
            
            local helpText = _U("put_cage2_on_ground")
            SendNUIMessage({
                action = "drawtext",
                type = "show",
                content = helpText
            })
            
            if IsControlPressed(0, 38) then
                carrying = false
                DeleteObject(cageObj)
                ClearPedTasks(playerPed)
                TriggerEvent("evo-k9:CLIENT:SPAWNCAGE2")
                SendNUIMessage({
                    action = "drawtext",
                    type = "hide",
                    content = helpText
                })
            end
        end
        
        TriggerServerEvent("evo-k9:server:removeitems", "k9cage2")
        Compat_ItemBox("k9cage2", "remove")
    end)

    RegisterNetEvent("evo-k9:CLIENT:PICKUP_CAGE2", function(data)
        local cageEntity = data.cage2
        local dogId = DOG_INFO.dogid
        
        removeCage2TargetEntity(cageEntity)
        DeleteEntity(cageEntity)
        
        if dogisincage2 then
            DespawnK9()
            TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
        end
        
        TriggerServerEvent("evo-k9:server:addcage2item")
    end)

    RegisterNetEvent("evo-k9:CLIENT:Call_Dog_Cage2", function(data)
        local cageEntity = data.cage2
        local dogId = DOG_INFO.dogid
        local dogPed = GetDogPed()
        local cageCoords = GetEntityCoords(cageEntity)
        cagePos = cageCoords
        
        if DoesEntityExist(dogPed) then
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            TaskGoStraightToCoord(dogPed, cagePos.x, cagePos.y, cagePos.z, 100.0, -1, 0.0, 0.0)
            following = false
            dogisincage2 = true
            Wait(5000)
            
            ClearPedTasksImmediately(dogPed)
            ClearPedTasks(dogPed)
            SetEntityCoords(dogPed, cagePos.x, cagePos.y, cagePos.z - 0.5, false, false, false, true)
            SetEntityHeading(dogPed, cageHeading)
        end
        
        TriggerServerEvent("evo-k9:SERVER:SET_DOG_IN_CAGE", dogId)
    end)

    RegisterNetEvent("evo-k9:CLIENT:FETCH_AND_SPAWN_DOG_CAGE2", function()
        local dogId = DOG_INFO.dogid
        
        if not dogId then
            TriggerServerEvent("evo-k9:SERVER:FETCH_DOG_IN_CAGE")
        else
            CustomNotify(_U("already_have_dog_outside"), "error", 2000)
        end
    end)
end

-- ============================================================
-- SUMMARY
-- ============================================================
-- This script handles K9 cage management for FiveM
-- Features:
-- - Spawn cages in world or carry in hand
-- - Open/close cage doors
-- - Call dogs to/from cages
-- - Pickup and store cages
-- - Support for ox_target and other targeting systems
-- - Two cage variants (portable and portable-2)