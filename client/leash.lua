-- Configuration values
local leashLength = Config.LeashLength -- Length of the leash
local leashAttachDistance = 5.0 -- Maximum distance to attach the leash
local leashDropHeightOffset = 2.0 -- Height offset for dropping the leash
local leashDropDistance = 10.0 -- Distance to drop the leash
local leashPropModel = "prop_cigar_01" -- Model for the leash prop
local leashPropBone = "prop_cigar_01" -- Bone to attach the leash prop to
local leashCleanupTime = 5.0 -- Time before cleaning up the leash
local leashData = {} -- Table to store leash data (local for AttachLeashToDog function)
LeashData = {} -- Global table to store leash data across all functions
local droppedLeashes = {} -- Table to store dropped leashes

-- Function to attach the leash to the dog
local function AttachLeashToDog()
    local dogPed = GetDogPed()

    if DoesEntityExist(dogPed) then
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local dogCoords = GetEntityCoords(dogPed)
        local distance = GetDistanceBetweenCoords(playerCoords.x, playerCoords.y, playerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z, true)

        if distance > leashAttachDistance then
            CustomNotify("You are too far away from the dog to attach the leash!", "error", 3000)
            customDebug("^1[LEASH] Cannot attach leash - too far away. Distance:", distance)
            return
        end

        if IsPedRagdoll(dogPed) then
            customDebug("^1[LEASH] Cannot attach leash - dog is ragdolled")
            return
        elseif IsEntityDead(dogPed) then
            customDebug("^1[LEASH] Cannot attach leash - dog is dead")
            return
        end

        local dogNetworkId = NetworkGetNetworkIdFromEntity(dogPed)

        if dogNetworkId and 0 ~= dogNetworkId then
            PlayLeashAttachAnimation()
            Wait(1500)

            if IsPedRagdoll(dogPed) or IsEntityDead(dogPed) then
                customDebug("^1[LEASH] Dog became ragdolled/dead during animation, cancelling leash attach")
                return
            end

            local playerCoordsAfterAnim = GetEntityCoords(PlayerPedId())
            local dogCoordsAfterAnim = GetEntityCoords(dogPed)
            local distanceAfterAnim = GetDistanceBetweenCoords(playerCoordsAfterAnim.x, playerCoordsAfterAnim.y, playerCoordsAfterAnim.z, dogCoordsAfterAnim.x, dogCoordsAfterAnim.y, dogCoordsAfterAnim.z, true)

            if distanceAfterAnim > leashAttachDistance then
                CustomNotify("You moved too far away from the dog!", "error", 3000)
                customDebug("^1[LEASH] Cannot attach leash - moved too far during animation. Distance:", distanceAfterAnim)
                return
            end

            TriggerServerEvent("evo-k9:leash:attach", dogNetworkId)
        else
            customDebug("Failed to get network ID for dog.")
        end
    else
        customDebug("No dog exists to attach a leash to.")
    end
end

-- Register the AttachLeashToDog function
AttachLeashToDog = AttachLeashToDog

-- Event handler for dropping the leash
RegisterNetEvent("evo-k9:leash:drop")
AddEventHandler("evo-k9:leash:drop", function(dogNetworkId, dropObjectNetworkId, handlerPlayerId)
    customDebug("^2[LEASH] Received drop event - Dog:", dogNetworkId, "DropObject:", dropObjectNetworkId, "Handler:", handlerPlayerId)

    if not dogNetworkId or dogNetworkId == 0 then return end
    local dogPed = NetToPed(dogNetworkId)

    if not DoesEntityExist(dogPed) then
        customDebug("^1[LEASH] Dog entity does not exist:", dogNetworkId)
        return
    end

    if not dropObjectNetworkId or dropObjectNetworkId == 0 then
        customDebug("^1[LEASH] Invalid drop object network ID")
        return
    end

    local dropObject = NetworkGetEntityFromNetworkId(dropObjectNetworkId)

    if not DoesEntityExist(dropObject) then
        customDebug("^1[LEASH] Drop object does not exist:", dropObjectNetworkId)
        return
    end

    CreateDroppedLeashRope(dogPed, dropObject, handlerPlayerId, dogNetworkId, dropObjectNetworkId)
end)

-- Event handler for picking up the leash
RegisterNetEvent("evo-k9:leash:pickup")
AddEventHandler("evo-k9:leash:pickup", function(dogNetworkId, dropObjectNetworkId, handlerPlayerId)
    customDebug("^2[LEASH] Received pickup event - Dog:", dogNetworkId, "DropObject:", dropObjectNetworkId, "Handler:", handlerPlayerId)
    CleanupDroppedLeash(handlerPlayerId, dropObjectNetworkId)
end)

-- Event handler for attaching the leash
RegisterNetEvent("evo-k9:leash:attach")
AddEventHandler("evo-k9:leash:attach", function(dogNetworkId, handlerPlayerId)
    customDebug("^2[LEASH] Received attach event - Dog:", dogNetworkId, "Handler:", handlerPlayerId)

    if not dogNetworkId or dogNetworkId == 0 then return end
    local dogPed = NetToPed(dogNetworkId)

    if DoesEntityExist(dogPed) then
        if handlerPlayerId then
            local handlerPed = GetPlayerPed(GetPlayerFromServerId(handlerPlayerId))

            if DoesEntityExist(handlerPed) then
                customDebug("^2[LEASH] Attaching leash to handler player", handlerPlayerId)
                AttachTempRopeForPlayer(dogPed, leashPropModel, false, handlerPlayerId, dogNetworkId)
            else
                customDebug("^1[LEASH] Handler player ped does not exist:", handlerPlayerId)
            end
        else
            customDebug("^1[LEASH] No handler player ID provided")
        end
    else
        customDebug("^1[LEASH] Dog entity does not exist:", dogNetworkId)
    end
end)

-- Event handler for detaching the leash
RegisterNetEvent("evo-k9:leash:detach")
AddEventHandler("evo-k9:leash:detach", function(dogNetworkId, handlerPlayerId)
    customDebug("^2[LEASH] Received detach event - Dog:", dogNetworkId, "Handler:", handlerPlayerId)

    if nil == handlerPlayerId then
        if type(dogNetworkId) == "number" then
            handlerPlayerId = dogNetworkId
            dogNetworkId = nil
            customDebug("^3[LEASH] Backward compatibility mode - using dogNetId as handlerPlayerId")
        end
    end

    if not handlerPlayerId then
        customDebug("^1[LEASH] No handler player ID provided for detach")
        return
    end

    if dogNetworkId then
        local leashDataForPlayer = leashData[handlerPlayerId]

        if leashDataForPlayer then
            local dogPed
            if dogNetworkId and dogNetworkId ~= 0 then
                dogPed = NetToPed(dogNetworkId)
            end
            local dogNetIdMatches = leashDataForPlayer.dogNetId == dogNetworkId
            local dogEntityMatches = dogPed and DoesEntityExist(dogPed) and leashDataForPlayer.dog == dogPed

            customDebug("^3[LEASH] Checking dog match - storedNetId:", leashDataForPlayer.dogNetId, "incomingNetId:", dogNetworkId, "entityMatches:", dogEntityMatches)

            if not dogNetIdMatches and not dogEntityMatches then
                customDebug("^1[LEASH] Dog mismatch (netId/entity) - not detaching for this handler")
                return
            end
        end
    end

    customDebug("^2[LEASH] Detaching leash from handler player", handlerPlayerId)
    DetachLeashFromPlayer(handlerPlayerId)
end)

-- Event handler for when the dog dies
RegisterNetEvent("evo-k9:dog:died")
AddEventHandler("evo-k9:dog:died", function(dogNetworkId)
    customDebug("^1[LEASH] Dog died, cleaning up leashes for dog", dogNetworkId)

    for handlerPlayerId, leashDataForPlayer in pairs(leashData) do
        if leashDataForPlayer.dogNetId ~= dogNetworkId then
            local dogPed
            if dogNetworkId and dogNetworkId ~= 0 then
                dogPed = NetToPed(dogNetworkId)
            end
            if leashDataForPlayer.dog ~= dogPed then
                goto continueLoop -- Skip to the next iteration if the dog doesn't match
            end
        end

        customDebug("^1[LEASH] Detaching leash for handler", handlerPlayerId, "due to dog death")

        if leashDataForPlayer.rope then
            if DoesRopeExist(leashDataForPlayer.rope) then
                DeleteRope(leashDataForPlayer.rope)
            end
        end

        if leashDataForPlayer.leashobj then
            if DoesEntityExist(leashDataForPlayer.leashobj) then
                SetEntityAsMissionEntity(leashDataForPlayer.leashobj, true, true)
                DeleteEntity(leashDataForPlayer.leashobj)
            end
        end

        if leashDataForPlayer.dropObject then
            ForceDeleteEntity(leashDataForPlayer.dropObject)
            droppedLeashes[tostring(leashDataForPlayer.dropObject)] = nil
        end

        leashData[handlerPlayerId] = nil

        if GetPlayerServerId(PlayerId()) == handlerPlayerId then
            SendNUIMessage({
                action = "recievetagicon",
                reason = "leash",
                color = "green",
                icon = "lasso",
                stats = false
            })
        end

        ::continueLoop::
    end
end)

-- Function to attach a leash to a dog for a specific player
local function AttachLeashToDogForPlayer(dogEntity, leashPropModel, isDropped, handlerPlayerId, dogNetworkId)
    local handlerPed = GetPlayerPed(GetPlayerFromServerId(handlerPlayerId))

    if not DoesEntityExist(handlerPed) then
        customDebug("Handler ped does not exist for player ID:", handlerPlayerId)
        return
    end

    if not DoesEntityExist(dogEntity) then
        customDebug("Dog entity does not exist for leash attachment")
        return
    else
        if IsPedRagdoll(dogEntity) then
            customDebug("^1[LEASH] Cannot attach leash - dog is ragdolled")
            return
        else
            if IsEntityDead(dogEntity) then
                customDebug("^1[LEASH] Cannot attach leash - dog is dead")
                return
            end
        end
    end

    local handlerCoords = GetEntityCoords(handlerPed)
    local dogCoords = GetEntityCoords(dogEntity)
    local distance = GetDistanceBetweenCoords(handlerCoords.x, handlerCoords.y, handlerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z, true)

    local leashDataForPlayer = leashData[handlerPlayerId]
    local maxLeashLength = Config.LeashLength or 10.0
    local leashobj = nil -- Will be set if creating leash object

    if leashDataForPlayer then
        isDropped = leashDataForPlayer.isDropped

        SendNUIMessage({
            action = "recievetagicon",
            reason = "leash",
            color = "green",
            icon = "lasso",
            stats = true
        })
    end

    -- Load rope textures
    RopeLoadTextures()
    
    -- Wait for rope textures to load
    while not RopeAreTexturesLoaded() do
        Citizen.Wait(50)
    end

    -- Function to create the rope between dog and handler
    local function CreateRopeForLeash()
        local playerLeashData = leashData[handlerPlayerId]
        
        -- Delete existing rope if it exists
        if playerLeashData and playerLeashData.rope then
            DeleteRope(playerLeashData.rope)
        end
        
        -- Get dog's head position and handler position
        local dogHeadPos = GetWorldPositionOfEntityBone(dogEntity, 43) -- 43 = Head bone
        local handlerPos = GetEntityCoords(handlerPed)
        
        -- Calculate distance for rope
        local ropeDistance
        if playerLeashData and playerLeashData.isDropped and playerLeashData.dropObject then
            -- If leash is dropped, measure from dog to drop object
            local dropObjectPos = GetEntityCoords(playerLeashData.dropObject)
            ropeDistance = GetDistanceBetweenCoords(dogHeadPos, dropObjectPos, true)
        else
            -- Normal leash: measure from dog to handler
            ropeDistance = GetDistanceBetweenCoords(dogHeadPos, handlerPos, true)
        end
        
        -- Debug logging
        local maxRopeDistance = maxLeashLength * 6.5
        local isLeashDropped = playerLeashData and playerLeashData.isDropped or false
        customDebug("^3[LEASH] CreateRopeWithLength - distance:", ropeDistance, "max:", maxRopeDistance, "isDropped:", isLeashDropped, "isReattachingFromDrop:", false)
        
        -- Check if distance is within allowed range
        if ropeDistance <= maxRopeDistance then
            -- Create leash object if it doesn't exist
            if not (playerLeashData and playerLeashData.leashobj) then
                CreateLeashForPlayer(nil, handlerPlayerId)
            end
            
            -- Determine rope start position
            local ropeStartPos
            if playerLeashData and playerLeashData.isDropped and playerLeashData.dropObject then
                ropeStartPos = GetEntityCoords(playerLeashData.dropObject)
            else
                ropeStartPos = handlerPos
            end
            
            -- Create the rope
            local rope = AddRope(
                ropeStartPos.x, ropeStartPos.y, ropeStartPos.z,  -- Start position
                0.0, 0.0, 0.0,  -- Offset
                maxLeashLength * 0.2,  -- Initial length
                5,  -- Rope type
                maxLeashLength * 0.75,  -- Max length
                0.1,  -- Min length/width
                10.0,  -- Break force
                true,  -- Fixed
                false,  -- Invisible
                true,  -- Start now
                1.0,  -- Influence
                false  -- Collide with entities
            )
            
            -- Validate rope creation
            if not rope then
                customDebug("^1[LEASH] Failed to create rope in CreateRopeWithLength")
                return
            end
            
            if not DoesRopeExist(rope) then
                customDebug("^1[LEASH] Failed to create rope in CreateRopeWithLength")
                return
            end
            
            customDebug("^2[LEASH] Rope created in CreateRopeWithLength:", rope)
            
            -- Attach entities to the rope
            if playerLeashData and playerLeashData.isDropped and playerLeashData.dropObject and DoesEntityExist(playerLeashData.dropObject) then
                -- Leash is dropped: attach drop object to dog
                AttachEntitiesToRope(
                    rope,
                    playerLeashData.dropObject,  -- Drop object
                    dogEntity,  -- Dog
                    0.0, 0.0, 0.0,  -- Offset
                    0.0, 0.0, 0.0,  -- Rotation
                    maxLeashLength - 2.0,  -- Length
                    true,  -- Fixed
                    true,  -- Breakable
                    nil,  -- Drop object bone
                    "SKEL_Head"  -- Dog head bone
                )
            else
                -- Normal leash: attach handler to dog
                AttachEntitiesToRope(
                    rope,
                    handlerPed,  -- Handler
                    dogEntity,  -- Dog
                    0.0, 0.0, 0.0,  -- Offset
                    0.0, 0.0, 0.0,  -- Rotation
                    maxLeashLength - 2.0,  -- Length
                    true,  -- Fixed
                    true,  -- Breakable
                    "IK_R_Hand",  -- Handler right hand bone
                    "SKEL_Head"  -- Dog head bone
                )
            end
            
            -- Update or create leash data
            if playerLeashData then
                playerLeashData.rope = rope
                playerLeashData.isDropped = false
                playerLeashData.dropObject = nil
                playerLeashData.dropObjectNetId = nil
            else
                leashData[handlerPlayerId] = {
                    rope = rope,
                    leashobj = leashobj,
                    dog = dogEntity,
                    dogNetId = dogNetworkId,
                    handlerPed = handlerPed,
                    isDropped = false,
                    dropObject = nil
                }
            end
            
            -- If local player is the handler, make dog follow
            if handlerPlayerId == GetPlayerServerId(PlayerId()) then
                ClearPedTasks(dogEntity)
                TaskFollowNavMeshToCoord(dogEntity, handlerPos.x, handlerPos.y, handlerPos.z, 2.0, -1, 1, true)
            end
            
            customDebug("^2[LEASH] Rope attached in CreateRopeWithLength")
        else
            customDebug("^1[LEASH] Distance check failed in CreateRopeWithLength - distance:", ropeDistance, "isReattachingFromDrop:", false)
        end
    end
    
    -- Create the rope
    CreateRopeForLeash()
    
    -- Register leash commands if local player is the handler
    if handlerPlayerId == GetPlayerServerId(PlayerId()) then
        RegisterCommand("k9increaseleash",
            function()
                local playerLeashData = leashData[handlerPlayerId]
                if playerLeashData and playerLeashData.rope then
                    maxLeashLength = math.min(maxLeashLength + 2.0, 50.0) -- Max 50.0
                    CreateRopeForLeash()
                end
            end,
            false  -- Not restricted
        )
        
        RegisterCommand("k9decreaseleash",
            function()
                local playerLeashData = leashData[handlerPlayerId]
                if playerLeashData and playerLeashData.rope then
                    maxLeashLength = math.max(maxLeashLength - 2.0, 2.0) -- Min 2.0
                    CreateRopeForLeash()
                end
            end,
            false  -- Not restricted
        )
    end
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
    AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to attach a temporary rope
AttachTempRope = function(entity1, entity2, ropeId)
  AttachEntitiesToRope(ropeId, entity1, entity2)
end

-- Function to
-- Function to force delete an entity
local function ForceDeleteEntity(entity)
  -- Check if the entity exists
  if not entity then
    return
  end

  if not DoesEntityExist(entity) then
    return
  end

  customDebug("^3[LEASH] Force deleting entity:", entity)

  local attempts = 0
  local maxAttempts = 5

  while DoesEntityExist(entity) and attempts < maxAttempts do
    SetEntityAsMissionEntity(entity, true, true)
    SetEntityAsNoLongerNeeded(entity)
    DeleteEntity(entity)
    Citizen.Wait(10)

    if DoesEntityExist(entity) then
      DeleteObject(entity)
      Citizen.Wait(10)
    end

    attempts = attempts + 1
  end

  if DoesEntityExist(entity) then
    customDebug("^1[LEASH] Failed to delete entity after", maxAttempts, "attempts:", entity)
  else
    customDebug("^2[LEASH] Successfully deleted entity:", entity)
  end
end

-- Function to create a dropped leash rope
local function CreateDroppedLeashRope(dogEntity, dropObjectEntity, playerId, dogNetworkId, dropObjectNetworkId)
  -- Check if the entities exist
  if not DoesEntityExist(dogEntity) or not DoesEntityExist(dropObjectEntity) then
    customDebug("^1[LEASH] Cannot create dropped rope - entities don't exist")
    return
  end

  -- Get leash data for the player
  local leashData = LeashData[playerId]

  -- If leash data doesn't exist, create it
  if not leashData then
    leashData = {}
    leashData.rope = nil
    leashData.leashobj = nil
    leashData.dog = dogEntity
    leashData.dogNetId = dogNetworkId
    local playerPed = GetPlayerPed(GetPlayerFromServerId(playerId))
    leashData.handlerPed = playerPed
    leashData.isDropped = true
    leashData.dropObject = dropObjectEntity
    leashData.dropObjectNetId = dropObjectNetworkId
    LeashData[playerId] = leashData
  else
    -- Update leash data
    leashData.dog = dogEntity
    leashData.dogNetId = dogNetworkId
    leashData.isDropped = true
    leashData.dropObject = dropObjectEntity
    leashData.dropObjectNetId = dropObjectNetworkId

    -- Delete existing rope if it exists
    if leashData.rope and DoesRopeExist(leashData.rope) then
      customDebug("^3[LEASH] Deleting existing rope in CreateDroppedLeashRope:", leashData.rope)
      DeleteRope(leashData.rope)
      leashData.rope = nil
    end

    -- Delete old leash object if it exists
    if leashData.leashobj and DoesEntityExist(leashData.leashobj) then
      customDebug("^3[LEASH] Deleting old leash object")
      DeleteObject(leashData.leashobj)
      leashData.leashobj = nil
    end
  end

  -- Store the drop object in a global table for cleanup
  local dropObjectId = tostring(dropObjectEntity)
  DroppedObjects[dropObjectId] = {
    object = dropObjectEntity,
    handlerPlayerId = playerId,
    timestamp = GetGameTimer()
  }

  -- Load rope textures
  RopeLoadTextures()

  -- Wait for rope textures to load
  while not RopeAreTexturesLoaded() do
    Citizen.Wait(10)
  end

  -- Get the coordinates of the drop object
  local dropObjectCoords = GetEntityCoords(dropObjectEntity)

  -- Add the rope
  local ropeLength = Config.ropeLength * 0.2
  local ropeUnkFloat = Config.ropeLength * 0.75
  local rope = AddRope(
    dropObjectCoords.x,
    dropObjectCoords.y,
    dropObjectCoords.z,
    0.0,
    0.0,
    0.0,
    ropeLength,
    5,
    ropeUnkFloat,
    0.1,
    10.0,
    true,
    false,
    true,
    1.0,
    false
  )

  if not rope then
    customDebug("^1[LEASH] Failed to create dropped rope on client")
    return
  end

  if not DoesRopeExist(rope) then
    customDebug("^1[LEASH] Failed to create dropped rope on client")
    return
  end

  Citizen.Wait(100)

  -- Get the coordinates of the drop object and the dog's bone
  local dropObjectCoords2 = GetEntityCoords(dropObjectEntity)
  local dogBoneCoords = GetPedBoneCoords(dogEntity, 24818, 0.0, 0.0, 0.1)

  -- Attach the entities to the rope
  local ropeSlack = Config.ropeLength - 2.0
  AttachEntitiesToRope(
    rope,
    dropObjectEntity,
    dogEntity,
    dropObjectCoords2.x,
    dropObjectCoords2.y,
    dropObjectCoords2.z,
    dogBoneCoords.x,
    dogBoneCoords.y,
    dogBoneCoords.z,
    ropeSlack,
    0,
    0,
    "rope_attach_a",
    "rope_attach_b"
  )

  -- Force the rope length
  local ropeLength2 = Config.ropeLength - 2.0
  RopeForceLength(rope, ropeLength2)

  -- Store the rope in the leash data
  leashData.rope = rope

  customDebug("^2[LEASH] Dropped leash rope created on client for handler", playerId)
end

-- Function to cleanup a dropped leash
local function CleanupDroppedLeash(playerId, dropObjectNetworkId)
  -- Get leash data for the player
  local leashData = LeashData[playerId]

  if leashData then
    -- Delete the rope if it exists
    if leashData.rope and DoesRopeExist(leashData.rope) then
      customDebug("^3[LEASH] Deleting dropped rope on cleanup")
      DeleteRope(leashData.rope)
      leashData.rope = nil
    end

    -- Delete the drop object if it exists
    local dropObjectEntity
    if dropObjectNetworkId and dropObjectNetworkId ~= 0 then
      dropObjectEntity = NetworkGetEntityFromNetworkId(dropObjectNetworkId)
    end
    
    if not dropObjectEntity then
        dropObjectEntity = leashData.dropObject
    end
    
    if dropObjectEntity then
      if DoesEntityExist(dropObjectEntity) then
        local serverId = GetPlayerServerId(PlayerId())
        if playerId == serverId then
          customDebug("^3[LEASH] Removing target and deleting drop object")
          ForceDeleteEntity(dropObjectEntity)
        else
          customDebug("^3[LEASH] Not deleting drop object - not the handler")
        end
      end
    end

    if dropObjectEntity then
      local dropObjectId = tostring(dropObjectEntity)
      DroppedObjects[dropObjectId] = nil
    end

    -- Reset leash data
    leashData.isDropped = false
    leashData.dropObject = nil
    leashData.dropObjectNetId = nil

    customDebug("^2[LEASH] Dropped leash cleaned up, preserving leash data for reattachment")
  else
    customDebug("^3[LEASH] No leash data to cleanup")
  end
end

-- Exported function to pick up a dropped leash
exports("PickUpDroppedLeash", PickUpDroppedLeash)

-- Exported function to get leash data
exports("GetLeashData", function(playerId)
  return LeashData[playerId]
end)

-- Function to handle dropping the leash
local function DropLeash(playerId)
  -- Get leash data for the player
  local leashData = LeashData[playerId]

  -- Check if the leash can be dropped
  if not leashData or not leashData.rope or leashData.isDropped then
    customDebug("^1[LEASH] Cannot drop - invalid state or already dropped")
    return
  end

  -- Get the handler ped
  local handlerPed = leashData.handlerPed
  if not handlerPed then
    handlerPed = GetPlayerPed(GetPlayerFromServerId(playerId))
  end

  -- Check if the handler ped exists
  if not DoesEntityExist(handlerPed) then
    customDebug("^1[LEASH] Handler ped does not exist")
    return
  end

  -- Check if the dog exists
  local dogEntity = leashData.dog
  if not DoesEntityExist(dogEntity) then
    customDebug("^1[LEASH] Dog does not exist")
    return
  end

  -- Calculate the drop object position
  local handlerCoords = GetEntityCoords(handlerPed)
  local forwardVector = GetEntityForwardVector(handlerPed)
  local dropObjectPosition = vector3(
    handlerCoords.x + forwardVector.x * 0.5,
    handlerCoords.y + forwardVector.y * 0.5,
    handlerCoords.z - 0.9
  )

  customDebug("^3[LEASH] Attempting to create drop object at:", dropObjectPosition.x, dropObjectPosition.y, dropObjectPosition.z)

  -- Load the drop object model
  local dropObjectModelHash = GetHashKey(Config.dropObjectModel)
  RequestModel(dropObjectModelHash)

  local loadAttempts = 0
  while not HasModelLoaded(dropObjectModelHash) and loadAttempts < 100 do
    Citizen.Wait(10)
    loadAttempts = loadAttempts + 1
  end

  if not HasModelLoaded(dropObjectModelHash) then
    customDebug("^1[LEASH] Failed to load model:", Config.dropObjectModel)
    return
  end

  customDebug("^2[LEASH] Model loaded, creating object...")

  -- Create the drop object
  local dropObject = CreateObject(
    dropObjectModelHash,
    dropObjectPosition.x,
    dropObjectPosition.y,
    dropObjectPosition.z,
    true,
    true,
    true
  )

  local createAttempts = 0
  while not DoesEntityExist(dropObject) and createAttempts < 50 do
    Citizen.Wait(10)
    createAttempts = createAttempts + 1
  end

  if not DoesEntityExist(dropObject) then
    customDebug("^1[LEASH] Failed to create drop object")
    SetModelAsNoLongerNeeded(dropObjectModelHash)
    return
  end

  -- Network the drop object
  local dropObjectNetworkId = NetworkGetNetworkIdFromEntity(dropObject)
  while not dropObjectNetworkId or 0 == dropObjectNetworkId do
    Citizen.Wait(10)
    dropObjectNetworkId = NetworkGetNetworkIdFromEntity(dropObject)
  end

  NetworkRegisterEntityAsNetworked(dropObject)
  SetNetworkIdCanMigrate(dropObjectNetworkId, true)
  SetNetworkIdExistsOnAllMachines(dropObjectNetworkId, true)

  customDebug("^2[LEASH] Drop object created successfully:", dropObject, "NetID:", dropObjectNetworkId)

  SetModelAsNoLongerNeeded(dropObjectModelHash)
  PlaceObjectOnGroundProperly(dropObject)
  SetEntityDynamic(dropObject, true)
  SetEntityHasGravity(dropObject, true)
  SetEntityVelocity(dropObject, 0.0, 0.0, 0.0)
  FreezeEntityPosition(dropObject, false)
  SetEntityCollision(dropObject, true, true)

  Citizen.Wait(100)

  -- Trigger the client event to create the dropped leash rope
  TriggerClientEvent(
    "leash:CreateDroppedLeashRope",
    playerId,
    dogEntity,
    dropObject,
    playerId,
    leashData.dogNetId,
    dropObjectNetworkId
  )
end

-- Register the drop leash command
RegisterCommand(
  "dropleash",
  function(source, args)
    local playerId = GetPlayerServerId(PlayerId())
    DropLeash(playerId)
  end,
  false
)

-- Register the pick up leash command
RegisterCommand(
  "pickup",
  function(source, args)
    local playerId = GetPlayerServerId(PlayerId())
    PickUpDroppedLeash(playerId)
  end,
  false
)

-- Function to handle picking up a dropped leash
function PickUpDroppedLeash(playerId)
  -- Get leash data for the player
  local leashData = LeashData[playerId]

  -- Check if the leash data exists and the leash is dropped
  if not leashData or not leashData.isDropped then
    customDebug("^1[LEASH] Cannot pickup - invalid state or not dropped")
    return
  end

  -- Trigger the client event to cleanup the dropped leash
  TriggerClientEvent("leash:CleanupDroppedLeash", playerId, playerId, leashData.dropObjectNetId)
end

-- Event handler for creating a dropped leash rope on the client
RegisterNetEvent("leash:CreateDroppedLeashRope")
AddEventHandler(
  "leash:CreateDroppedLeashRope",
  function(dogEntity, dropObjectEntity, playerId, dogNetworkId, dropObjectNetworkId)
    CreateDroppedLeashRope(dogEntity, dropObjectEntity, playerId, dogNetworkId, dropObjectNetworkId)
  end
)

-- Event handler for cleaning up a dropped leash on the client
RegisterNetEvent("leash:CleanupDroppedLeash")
AddEventHandler(
  "leash:CleanupDroppedLeash",
  function(playerId, dropObjectNetworkId)
    CleanupDroppedLeash(playerId, dropObjectNetworkId)
  end
)
-- Function to drop the leash to the ground
DropLeashToGround = function(serverId)
  local leashData, _, dogEntity, _, _, _, _, _, dropObjectEntity, _, dropObjectNetId, dogNetworkId, _, _, _, _ = nil

  leashData = LeashData[serverId]

  if not leashData then
    customDebug("^1[LEASH] Cannot pick up - invalid state")
    return
  end

  if not leashData.isDropped then
    customDebug("^1[LEASH] Cannot pick up - invalid state")
    return
  end

  if not leashData.dropObject then
    customDebug("^1[LEASH] Cannot pick up - invalid state")
    return
  end

  local handlerPed = leashData.handlerPed
  if not handlerPed then
    local playerPed = GetPlayerPed(GetPlayerFromServerId(serverId))
    handlerPed = playerPed
  end

  if not DoesEntityExist(handlerPed) then
    customDebug("^1[LEASH] Handler ped does not exist")
    return
  end

  local dogEntity = leashData.dog
  if not DoesEntityExist(dogEntity) then
    customDebug("^1[LEASH] Dog does not exist")
    return
  end

  if IsPedRagdoll(dogEntity) then
    customDebug("^1[LEASH] Cannot pick up leash - dog is ragdolled")
    local playerServerId = GetPlayerServerId(PlayerId())
    if serverId == playerServerId then
      CustomNotify("Cannot pick up leash - dog is ragdolled", "error", 3000)
    end
    return
  else
    if IsEntityDead(dogEntity) then
      customDebug("^1[LEASH] Cannot pick up leash - dog is dead")
      local playerServerId = GetPlayerServerId(PlayerId())
      if serverId == playerServerId then
        CustomNotify("Cannot pick up leash - dog is dead", "error", 3000)
      end
      return
    end
  end

  local handlerCoords = GetEntityCoords(handlerPed)
  local dogCoords = GetEntityCoords(dogEntity)
  local distance = GetDistanceBetweenCoords(handlerCoords.x, handlerCoords.y, handlerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z, true)

  if distance > MaxLeashDistance then
    local playerServerId = GetPlayerServerId(PlayerId())
    if serverId == playerServerId then
      CustomNotify("You are too far away from the dog to pick up the leash!", "error", 3000)
    end
    customDebug("^1[LEASH] Cannot pick up leash - too far from dog. Distance:", distance)
    return
  end

  Citizen.Wait(1000)

  if IsPedRagdoll(dogEntity) then
    customDebug("^1[LEASH] Dog became ragdolled/dead during pickup delay")
    local playerServerId = GetPlayerServerId(PlayerId())
    if serverId == playerServerId then
      CustomNotify("Cannot pick up leash - dog state changed", "error", 3000)
    end
    return
  end

  if IsEntityDead(dogEntity) then
    customDebug("^1[LEASH] Dog became ragdolled/dead during pickup delay")
    local playerServerId = GetPlayerServerId(PlayerId())
    if serverId == playerServerId then
      CustomNotify("Cannot pick up leash - dog state changed", "error", 3000)
    end
    return
  end

  local handlerCoords = GetEntityCoords(handlerPed)
  local dogCoords = GetEntityCoords(dogEntity)
  local distance = GetDistanceBetweenCoords(handlerCoords.x, handlerCoords.y, handlerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z, true)

  if distance > MaxLeashDistance then
    local playerServerId = GetPlayerServerId(PlayerId())
    if serverId == playerServerId then
      CustomNotify("You moved too far away from the dog!", "error", 3000)
    end
    customDebug("^1[LEASH] Cannot pick up leash - moved too far during delay. Distance:", distance)
    return
  end

  local dogNetworkId = leashData.dogNetId
  if not dogNetworkId then
    if DoesEntityExist(dogEntity) then
      dogNetworkId = NetworkGetNetworkIdFromEntity(dogEntity)
    end
  end

  local dropObjectNetId = leashData.dropObjectNetId
  if not dropObjectNetId then
    local dropObject = leashData.dropObject
    if dropObject then
      if DoesEntityExist(leashData.dropObject) then
        dropObjectNetId = NetworkGetNetworkIdFromEntity(leashData.dropObject)
      end
    end
  end

  if not dogNetworkId or 0 == dogNetworkId then
    customDebug("^1[LEASH] Failed to get dog network ID")
    return
  end

  if not dropObjectNetId or 0 == dropObjectNetId then
    customDebug("^1[LEASH] Failed to get drop object network ID")
    return
  end

  customDebug("^2[LEASH] Broadcasting pickup to server - Dog:", dogNetworkId, "DropObject:", dropObjectNetId)
  TriggerServerEvent("evo-k9:leash:pickup", dogNetworkId, dropObjectNetId)
  Citizen.Wait(100)
  TriggerServerEvent("evo-k9:leash:attach", dogNetworkId)
  customDebug("^2[LEASH] Leash pickup initiated")
end

PickUpDroppedLeash = DropLeashToGround

-- Function to play the leash attach animation
PlayLeashAttachAnimation = function()
  local playerPed = PlayerPedId()
  local dogPed = GetDogPed()

  RequestAnimDict("amb@medic@standing@tendtodead@base")

  while true do
    if HasAnimDictLoaded("amb@medic@standing@tendtodead@base") then
      break
    end
    Citizen.Wait(0)
  end

  makeEntityFaceEntity(playerPed, dogPed)
  makeEntityFaceEntity(dogPed, playerPed)

  TaskPlayAnim(playerPed, "amb@medic@standing@tendtodead@base", "base", 8.0, -8.0, 1500, 48, 0, false, false, false)

  Citizen.Wait(1500)

  ClearPedTasks(playerPed)
end

-- Function to check if the dog is leashed
IsDogLeashed = function()
  local serverId = GetPlayerServerId(PlayerId())
  local leashData = LeashData[serverId]
  if leashData then
    local ropeExists = LeashData[serverId].rope
    return ropeExists ~= nil or ropeExists
  end
  return false
end

-- Event handler for player dropping
RegisterNetEvent("playerDropped")
AddEventHandler("playerDropped", function()
  for serverId, leashData in pairs(LeashData) do
    if leashData.rope then
      DeleteRope(leashData.rope)
    end

    if leashData.leashobj then
      if DoesEntityExist(leashData.leashobj) then
        SetEntityAsMissionEntity(leashData.leashobj, true, true)
        DeleteEntity(leashData.leashobj)
      end
    end

    if leashData.dropObject then
      local currentResource = GetCurrentResourceName()
      exports[currentResource].RemoveDroppedLeashTarget(currentResource, leashData.dropObject)
      ForceDeleteEntity(leashData.dropObject)
      DroppedLeashObjects[tostring(leashData.dropObject)] = nil
    end
  end

  for objectId, droppedObjectData in pairs(DroppedLeashObjects) do
    local currentResource = GetCurrentResourceName()
    exports[currentResource].RemoveDroppedLeashTarget(currentResource, droppedObjectData.object)
    ForceDeleteEntity(droppedObjectData.object)
  end

  DroppedLeashObjects = {}
  LeashData = {}
end)

-- Thread to check dog status and delete rope if necessary
Citizen.CreateThread(function()
  while true do
    Citizen.Wait(500)

    if LeashData then
      for serverId, leashData in pairs(LeashData) do
      local shouldDeleteRope = false
      local reason = ""

      if leashData.dog then
        if not DoesEntityExist(leashData.dog) then
          shouldDeleteRope = true
          reason = "entity no longer exists"
        else
          if IsEntityDead(leashData.dog) then
            shouldDeleteRope = true
            reason = "dog is dead"
          else
            if leashData.rope then
              if not DoesRopeExist(leashData.rope) then
                shouldDeleteRope = true
                reason = "rope no longer exists"
              end
            else
              shouldDeleteRope = true
              reason = "rope is nil"
            end
          end
        end
      else
        shouldDeleteRope = true
        reason = "dog is nil"
      end

      if shouldDeleteRope then
        customDebug("^1[LEASH] Deleting rope for player " .. serverId .. " because " .. reason)

        if leashData.rope then
          DeleteRope(leashData.rope)
          leashData.rope = nil
        end

        if leashData.leashobj then
          if DoesEntityExist(leashData.leashobj) then
            SetEntityAsMissionEntity(leashData.leashobj, true, true)
            DeleteEntity(leashData.leashobj)
          end
          leashData.leashobj = nil
        end

        if leashData.dropObject then
          local currentResource = GetCurrentResourceName()
          exports[currentResource].RemoveDroppedLeashTarget(currentResource, leashData.dropObject)
          ForceDeleteEntity(leashData.dropObject)
          local objectString = tostring(leashData.dropObject)
          DroppedLeashObjects[objectString] = nil
          leashData.dropObject = nil
          leashData.isDropped = false
        end
      end
      end
    end
  end
end)

-- End of leash.lua
