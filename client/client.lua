-- Initializing variables
local isDogSpawned = false
local isDogLeashed = false
local dogName = "Unname"
local isDogFollowing = false
local isDogSearching = false
local canSpawnDog = true
local isDogSitting = false
local sittingPosition = {}
sittingPosition.x = 0
local isDogInVehicle = false
local vector3Zero = vector3(0.0, 0.0, 0.0)
local isDogDead = false
local isDogInjured = false
local isSpawningDog = false
local dogEntity = nil
local currentLanguage = Config.language
local leashLength = Config.LeashLength
local leashOffset = 2.0
local leashHeightOffset = 10.0
local leashPositions = {}
local dogModel = nil
local dogCoords = nil
local dogHeading = nil
local playerJob = nil
local dogId = nil
local isDogInCombat = false
local isDogAttacking = false
local isDogDefending = false
local dogEntityNetId = nil
local dogHouses = {}
local isAggressiveMode = false
local aggressiveTarget = nil
local camera = nil
local previewDog = nil
local previewDog2 = nil
local previewDogEntity = nil
local previewCameraEntity = nil

-- Fetch player job from compatibility script
Citizen.CreateThread(function()
  if Compat_GetPlayerJob then
    playerJob = Compat_GetPlayerJob()
  end
end)

-- Track current outfit for shop/creation
-- NOTE: The custom K9 models (evok9_shepherd, evok9_pitbull, evok9_doberman)
-- ship with empty placeholder meshes at drawable 0 for body component slots so
-- we default those to drawable 1 here.  If you equip a different drawable via
-- the UI it will be stored in the DB and applied correctly at spawn time.
local currentDogOutfit = {
    head = { component = 0, color = 0 },
    mask = { component = 0, color = 0 },
    jbib = { component = 1, color = 0 },
    neck = { component = 1, color = 0 },
    accessories = { component = 1, color = 0 },
    arms = { component = 1, color = 0 },
    feet = { component = 1, color = 0 }
}

-- Function to validate if the dog entity exists
local function ValidateDogEntity()
  if isDogSpawned then
    local dogEntityHandle = NetworkGetEntityFromNetworkId(dogId)
    if not DoesEntityExist(dogEntityHandle) then
      customDebug("^1[ERROR] Dog entity lost, resetting state")
      isDogSpawned = false
      dogId = false
      isDogLeashed = false
      return false
    end
    return true
  end
  return false
end

-- Function to validate and cleanup existing dog before spawning
local function ValidateAndCleanupExistingDog()
  if isDogSpawned then
    local dogEntityHandle = NetworkGetEntityFromNetworkId(dogId)
    if DoesEntityExist(dogEntityHandle) then
      customDebug("^3[WARNING] Existing dog found, cleaning up before spawn")
      DespawnK9()
      Wait(500)
    end
  end
end

-- Function to check if dog spawn is valid
local function IsDogSpawnValid()
  if isSpawningDog then
    customDebug("^3[WARNING] Spawn already in progress, ignoring")
    return false
  end
  return true
end

-- Function to get a valid dog entity
local function GetValidDogEntity()
  if not dogId then
    return nil
  end
  local dogEntityHandle = NetworkGetEntityFromNetworkId(dogId)
  if not DoesEntityExist(dogEntityHandle) then
    customDebug("^1[ERROR] Dog entity not found, resetting state")
    isDogSpawned = false
    dogId = false
    isDogLeashed = false
    return nil
  end
  return dogEntityHandle
end

-- Function to handle an invalid dog entity
local function HandleInvalidDogEntity()
  customDebug("^3[WARNING] Invalid dog entity detected, cleaning up")
  DespawnK9()
  CustomNotify("Dog has been despawned due to invalid state", "error", 3000)
end

-- Function to safely perform operations on the dog entity
local function SafeDogOperation(operationName, operationFunction)
  if not dogId then
    customDebug("^3[WARNING] No dog spawned for operation: " .. operationName)
    return false
  end
  local dogEntityHandle = NetworkGetEntityFromNetworkId(dogId)
  if not DoesEntityExist(dogEntityHandle) then
    customDebug("^1[ERROR] Dog entity invalid for operation: " .. operationName)
    HandleInvalidDogEntity()
    return false
  end
  local success, result = pcall(operationFunction, dogEntityHandle)
  if not success then
    customDebug("^1[ERROR] Operation failed: " .. operationName .. " - " .. tostring(result))
    return false
  end
  return result
end

-- Function to handle localization
local function _U(text, ...)
  local locale = Locales[currentLanguage]
  if locale then
    local localizedText = Locales[currentLanguage][text]
    if localizedText then
      return string.format(localizedText, ...)
    end
  else
    return text
  end
end

-- Function for debugging
local function customDebug(...)
  if Config.DevMode then
    print("[EVO-K9] DEBUG:", ...)
  end
end

-- Dog stats table
local dogStats = {}
dogStats.health = 200
dogStats.hunger = 100
dogStats.thirst = 100
dogStats.stamina = 0
dogStats.smell = 0
dogStats.attack = 0
dogStats.model = ""
dogStats.id = ""
dogStats.name = ""

-- Sitting animation
local sittingAnimation = {}
sittingAnimation.dict = "creatures@rottweiler@amb@world_dog_sitting@idle_a"
sittingAnimation.anim = "idle_b"

-- Sleeping animation
local sleepingAnimation = {}
sleepingAnimation.dict = "creatures@rottweiler@amb@sleep_in_kennel@"
sleepingAnimation.anim = "sleep_in_kennel"

-- Indication animation
local indicationAnimation = {}
indicationAnimation.dict = "creatures@rottweiler@indication@"
indicationAnimation.anim = "indicate_high"

-- Function to load animation dictionary
local function loadAnimDict2(dict)
  RequestAnimDict(dict)
  while true do
    if HasAnimDictLoaded(dict) then
      break
    end
    Wait(100)
  end
end

-- Event to play animation
RegisterNetEvent("evo-k9:client:PlayAnimation2")
local function PlayAnimation(animDict, animName, duration, target)
  if animDict and animName then
    loadAnimDict2(animDict)
    if "dog" == target then
      local dogEntityHandle = NetworkGetEntityFromNetworkId(dogId)
      if dogEntityHandle then
        if DoesEntityExist(dogEntityHandle) then
          TaskPlayAnim(dogEntityHandle, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
          if 0 ~= duration then
            Wait(duration or 2000)
            ClearPedTasks(PlayerPedId())
          end
        end
      end
    else
      TaskPlayAnim(PlayerPedId(), animDict, animName, 1.0, 4.0, -1, 48, 0, false, false, false)
      if 0 ~= duration then
        Wait(duration or 2000)
        ClearPedTasks(PlayerPedId())
      end
    end
  end
end

-- Function to call dog animation
local function CallDogAnim(animation)
  TriggerServerEvent("evo-k9:server:GetAnimation", animation, "owner", "call", "player")
end

-- Function to update dog stats UI
local function UpdateDogStatsUIOnly()
  if not dogId then
    return
  end
  SendNUIMessage({
    action = "dogstats",
    show = "true",
    health = dogStats.health,
    hunger = dogStats.hunger,
    thirst = dogStats.thirst,
    stamina = dogStats.stamina,
    smell = dogStats.smell,
    defence = dogStats.defence,
    attack = dogStats.attack,
    model = dogStats.model,
    job = playerJob,
    dogname = dogStats.name,
  })
end

-- Function to persist dog stats to server
local function PersistDogStats(reason)
  if not dogStats then
    return
  end
  if not dogStats.dogid then
    return
  end
  TriggerServerEvent("evo-k9:server:SaveDogState", dogStats.dogid, {
    health = dogStats.health,
    hunger = dogStats.hunger,
    thirst = dogStats.thirst,
    stamina = dogStats.stamina,
    smell = dogStats.smell,
    attack = dogStats.attack,
    defence = dogStats.defence,
    intelligence = dogStats.intelligence,
  })
end

-- Function to update dog stats to server
local function UpdateDogStatsToServer()
  if dogId then
    UpdateDogStatsUIOnly()
  end
end

-- Event handler for resource stop
AddEventHandler("onClientResourceStop", function(resourceName)
  if resourceName == GetCurrentResourceName() then
    PersistDogStats("disconnect")
  end
end)

-- NUI callback to close action menu
local isActionMenuOpen = false
RegisterNUICallback("closeactionmnu", function(data, cb)
  SetNuiFocusKeepInput(false)
  SetNuiFocus(false, false)
  cb({})
end)

-- Key mapping for opening the HUD
RegisterKeyMapping("k9openhud", "K9 - Open HUD", "keyboard", "O")
RegisterCommand("k9openhud", function()
  local playerPed = PlayerPedId()
  -- Allow opening the HUD whenever a dog is spawned, not just when leashed.
  if not isDogSpawned and not (dogNetworkId and dogNetworkId ~= 0) then
    return
  end
  isActionMenuOpen = true
  SendNUIMessage({ action = "openhud" })
  -- Full NUI focus: capture both keyboard and mouse so clicks on the menu
  -- don't bleed through to the game (which was triggering punches /
  -- shooting / vehicle interactions when the player tried to interact
  -- with HUD buttons). The player can close the menu with O again or
  -- Escape, and clicking outside the menu won't fire game inputs.
  SetNuiFocus(true, true)
  SetNuiFocusKeepInput(false)
end, false)

-- Commands for radial menu
local isRadialMenuActive = false
RegisterCommand("+k9radial", function()
  -- Allow holding L for the radial menu whenever a dog is spawned.
  if isDogSpawned or (dogNetworkId and dogNetworkId ~= 0) then
    isRadialMenuActive = true
  end
end, false)

RegisterCommand("-k9radial", function()
  isRadialMenuActive = false
end, false)

-- Key mapping for radial menu
RegisterKeyMapping("+k9radial", "K9 - Radial Menu (Hold)", "keyboard", "L")

-- Thread to handle radial menu
Citizen.CreateThread(function()
  while true do
    Citizen.Wait(0)
    if isRadialMenuActive then
      if not isActionMenuOpen then
        isActionMenuOpen = true
        customDebug("Opening radial menu")
        SendNUIMessage({ action = "openradialmenu" })
        SetNuiFocus(true, true)
        SetNuiFocusKeepInput(true)
        SetCursorLocation(0.5, 0.5)
      end
      local keys = {}
      local key2 = 25
      local key3 = 140
      local key4 = 141
      local key5 = 142
      local key6 = 257
      local key7 = 263
      local key8 = 264
      keys[1] = 24
      keys[2] = key2
    end
  end
end)
-- Function to disable control actions
local function DisableControls()
  local controlsToDisable = {
    1,   -- LookLeftRight
    2,   -- LookUpDown
    36,  -- VehicleRadioWheel
    44,  -- VehicleNextRadio
    45,  -- VehiclePrevRadio
    47,  -- SelectWeapon
    59,  -- EnterExitModMenu
    75   -- VehicleRoof
  }

  for _, controlId in ipairs(controlsToDisable) do
    DisableControlAction(0, controlId, true)
  end
end

-- Event handler for NUI messages
RegisterNUICallback("radialmenu", function(data, cb)
  local action = data.action

  if action == "openradialmenu" then
    -- Check if radial menu is already open
    if not IsRadialMenuOpen then
      IsRadialMenuOpen = true
      customDebug("Opening radial menu")

      -- Send NUI message to open the radial menu
      SendNUIMessage({ action = "openradialmenu" })

      -- Set NUI focus to allow input
      SetNuiFocusKeepInput(true)
      SetNuiFocus(true, true)

      -- Disable controls while radial menu is open
      DisableControls()
    end
  else
    -- If action is not "openradialmenu", assume it's to close it
    if IsRadialMenuOpen then
      IsRadialMenuOpen = false
      customDebug("Closing radial menu")

      -- Send NUI message to close the radial menu
      SendNUIMessage({ action = "closeradialmenu" })

      -- Release NUI focus
      SetNuiFocusKeepInput(false)
      SetNuiFocus(false, false)
    end
  end
end)

-- Key mapping for K9 HUD left (Police Only)
RegisterKeyMapping("k9hudleft", "K9 - HUD Left", "keyboard", "LEFT")
RegisterCommand("k9hudleft", function()
  -- Check if K9 HUD is enabled and if the resource is allowed
  if IsK9HudEnabled and IsResourceAllowed then
    SendNUIMessage({ action = "hudleft" })
  end
end, false)

-- Key mapping for K9 HUD right (Police Only)
RegisterKeyMapping("k9hudright", "K9 - HUD Right", "keyboard", "RIGHT")
RegisterCommand("k9hudright", function()
  -- Check if K9 HUD is enabled
  if IsK9HudEnabled then
    SendNUIMessage({ action = "hudright" })
  end
end, false)

-- Key mapping for K9 HUD up (Police Only)
RegisterKeyMapping("k9hudup", "K9 - HUD Up", "keyboard", "UP")
RegisterCommand("k9hudup", function()
  -- Check if K9 HUD is enabled
  if IsK9HudEnabled then
    SendNUIMessage({ action = "hudup" })
  end
end, false)

-- Key mapping for K9 HUD down (Police Only)
RegisterKeyMapping("k9huddown", "K9 - HUD Down", "keyboard", "DOWN")
RegisterCommand("k9huddown", function()
  -- Check if K9 HUD is enabled
  if IsK9HudEnabled then
    SendNUIMessage({ action = "huddown" })
  end
end, false)

-- Key mapping for K9 HUD enter (Police Only)
RegisterKeyMapping("k9hudenter", "K9 - HUD Enter", "keyboard", "RETURN")
RegisterCommand("k9hudenter", function()
  -- Check if K9 HUD is enabled and if the resource is allowed
  if IsK9HudEnabled and IsResourceAllowed then
    customDebug("hudenter")
    SendNUIMessage({ action = "hudenter" })
  end
end, false)

-- Key mapping for K9 HUD backspace (Police Only)
RegisterKeyMapping("k9huback", "K9 - HUD Back", "keyboard", "BACK")
RegisterCommand("k9huback", function()
  -- Check if K9 HUD is enabled and if the resource is allowed
  if IsK9HudEnabled and IsResourceAllowed then
    SendNUIMessage({ action = "hudback" })
  end
end, false)

-- Function to handle dog attribute changes
local function HandleDogAttribute(operation, attribute, value)
  -- operation: "increase", "decrease", "get"
  -- attribute: string, name of the attribute
  -- value: number, amount to increase/decrease (optional)

  if dogStats[attribute] ~= nil then
    if operation == "increase" then
      dogStats[attribute] = dogStats[attribute] + (value or 0)
    elseif operation == "decrease" then
      dogStats[attribute] = dogStats[attribute] - (value or 0)
    elseif operation == "get" then
      return dogStats[attribute]
    end

    UpdateDogStatsUIOnly()
  end
end

-- Export the HandleDogAttribute function
exports("HandleDogAttribute", HandleDogAttribute)

-- Function to draw 2D text on the screen
local function Draw2DText(text, font, color, scale, x, y)
  SetTextFont(font)
  SetTextScale(scale, scale)
  SetTextColour(color[1], color[2], color[3], 255)
  SetTextEntry("STRING")
  SetTextDropShadow(0, 0, 0, 0, 255)
  SetTextDropShadow()
  SetTextEdge(4, 0, 0, 0, 255)
  SetTextOutline()
  AddTextComponentString(text)
  DrawText(x, y)
end

Draw2DText = Draw2DText

-- Function to convert rotation to direction vector
local function RotationToDirection(rotation)
  local radiansZ = math.pi / 180 * rotation.z
  local radiansX = math.pi / 180 * rotation.x
  local direction = {}

  direction.x = -math.sin(radiansZ) * math.abs(math.cos(radiansX))
  direction.y = math.cos(radiansZ) * math.abs(math.cos(radiansX))
  direction.z = math.sin(radiansX)

  return direction
end

RotationToDirection = RotationToDirection

-- Function to perform a raycast from the gameplay camera
local function RayCastGamePlayCamera(distance)
  local cameraRotation = GetGameplayCamRot()
  local cameraCoord = GetGameplayCamCoord()
  local direction = RotationToDirection(cameraRotation)

  local destination = {}
  destination.x = cameraCoord.x + direction.x * distance
  destination.y = cameraCoord.y + direction.y * distance
  destination.z = cameraCoord.z + direction.z * distance

  local rayHandle = StartShapeTestRay(
    cameraCoord.x, cameraCoord.y, cameraCoord.z,
    destination.x, destination.y, destination.z,
    -1,
    PlayerPedId(),
    0
  )

  local hit, endCoords, surfaceNormal, entityHandle = GetShapeTestResult(rayHandle)

  return hit, entityHandle
end

RayCastGamePlayCamera = RayCastGamePlayCamera

-- Event handler for petting the dog
RegisterNetEvent("evo-k9:client:petdoggo", function()
  PetdogAnim()
  Citizen.Wait(2500)
  PetDogStress()
end)

-- Function to play an animation
local function PlayAnimation(animDict, animName)
  RequestAnimDict(animDict)

  while not HasAnimDictLoaded(animDict) do
    Wait(0)
  end

  if not dogEntityNetId or dogEntityNetId == 0 then return end
  local dog = NetworkGetEntityFromNetworkId(dogEntityNetId)
  IsFollowing = false

  TaskPlayAnim(dog, animDict, animName, 8.0, -8.0, -1, 2, 0.0, 0, 0, 0)
end

-- Distance at which the dog will follow the player
local followDistance = 5.0

-- Function to handle dog following logic
local function ManageDogFollowing()
  local playerPed = PlayerPedId()

  -- Check if the dog is not already following
  if not IsFollowing then
    if not DogNetworkId or DogNetworkId == 0 then return end
    local dog = NetworkGetEntityFromNetworkId(DogNetworkId)

    -- Check if the dog entity exists and is a ped
    if dog then
      if IsEntityAPed(dog) then
        IsFollowing = true
        Compat_Notify(_U("start_leading"), "success", 4000)

        -- Send NUI message to display the "leading" tag
        SendNUIMessage({
          action = "recievetagtext",
          text = _U("leading_messagetag"),
          icon = "lasso"
        })

        -- Create a thread to handle the dog's following behavior
        Citizen.CreateThread(function()
          local currentAnimState = nil
          local lastAnimChange = 0

          while true do
            -- Break the loop if the dog is no longer following
            if not IsFollowing then
              break
            end

            local playerCoords = GetEntityCoords(playerPed)
            local playerHeading = GetEntityHeading(playerPed)
            local playerVelocity = GetEntityVelocity(playerPed)

            -- Calculate the player's speed
            local speed = math.sqrt(playerVelocity.x ^ 2 + playerVelocity.y ^ 2 + playerVelocity.z ^ 2)

            local animState = nil
            if speed < 0.2 then
              animState = "idle"
            elseif speed < 2.5 then
              animState = "walk"
            else
              animState = "run"
            end

            local gameTime = GetGameTimer()

            -- Update the dog's behavior based on the player's animation state
            if animState ~= currentAnimState then
              currentAnimState = animState
              lastAnimChange = gameTime

              if animState == "run" then
                customDebug("[K9] Player running - dog follows behind with offset")
                ClearPedTasks(dog)
                TaskFollowToOffsetOfEntity(dog, playerPed, -1.0, 1.0, 0.0, 4.0, -1, 1.0, true, true, false)
              elseif animState == "idle" then
                customDebug("[K9] Player idle - dog stops")
                ClearPedTasks(dog)
              elseif animState == "walk" then
                customDebug("[K9] Player walking - dog leads in front (start)")
                ClearPedTasks(dog)

                -- Calculate the position in front of the player
                local offsetX = followDistance * math.sin(math.rad(playerHeading - 180))
                local offsetY = followDistance * math.cos(math.rad(playerHeading))

                -- Task the dog to go to the calculated position
                TaskGoToCoordAnyMeans(dog, playerCoords.x + offsetX, playerCoords.y + offsetY, playerCoords.z, 1.0, 0, 0, 786603, 0)
              end
            end

            Citizen.Wait(500)
          end
        end)
      end
    end
  end
end

-- Function to validate the dog entity
local function ValidateDogEntity()
  if not dogEntityNetId or dogEntityNetId == 0 then return false end
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if not DoesEntityExist(dogEntity) then
    return false
  end

  return true
end

-- Register net event for following the owner
RegisterNetEvent("evo_k9:followowner")
AddEventHandler("evo_k9:followowner", function()
  isFollowingOwner = true
end)

-- Register net event for stopping the dog
RegisterNetEvent("evo_k9:stopdog")
AddEventHandler("evo_k9:stopdog", function()
  isFollowingOwner = false
  isLeadingDog = false
  isDogAttacking = false

  if not dogEntityNetId or dogEntityNetId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if DoesEntityExist(dogEntity) then
    ClearPedTasks(dogEntity)
  end
end)

-- Register net event for leading the dog
RegisterNetEvent("evo_k9:leaddog")
AddEventHandler("evo_k9:leaddog", function()
  local playerPed = PlayerPedId()
  if not dogEntityNetId or dogEntityNetId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if not DoesEntityExist(dogEntity) then
    CustomNotify(_U("dog_not_found_error"), "error", 3000)
    return
  end

  isLeadingDog = not isLeadingDog

  if isLeadingDog then
    isFollowingOwner = true
    isDogAttacking = false

    CustomNotify(_U("start_leading"), "success", 4000)
    customDebug("[K9] Leading started")

    Citizen.CreateThread(function()
      local previousMovement = nil
      local lastUpdate = 0

      while true do
        if not isFollowingOwner or not isLeadingDog then
          break
        end

        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local playerVelocity = GetEntityVelocity(playerPed)
        local playerSpeed = math.sqrt(playerVelocity.x^2 + playerVelocity.y^2 + playerVelocity.z^2)

        local currentMovement = nil

        if playerSpeed < 0.2 then
          currentMovement = "idle"
        elseif playerSpeed < 2.5 then
          currentMovement = "walk"
        else
          currentMovement = "run"
        end

        local currentTime = GetGameTimer()

        if currentMovement ~= previousMovement then
          previousMovement = currentMovement
          lastUpdate = currentTime

          if currentMovement == "run" then
            customDebug("[K9] Player running - dog follows behind")
            ClearPedTasks(dogEntity)
            TaskFollowToOffsetOfEntity(dogEntity, playerPed, -1.0, 1.0, 0.0, 4.0, -1, 1.0, true, true, false)
          elseif currentMovement == "idle" then
            customDebug("[K9] Player idle - dog stops")
            ClearPedTasks(dogEntity)
          elseif currentMovement == "walk" then
            customDebug("[K9] Player walking - sending new lead position")
            ClearPedTasks(dogEntity)

            local sinValue = math.sin(math.rad(playerHeading - 180))
            local cosValue = math.cos(math.rad(playerHeading))

            local targetX = playerCoords.x + (700 * sinValue)
            local targetY = playerCoords.y + (700 * cosValue)
            local targetZ = playerCoords.z

            TaskGoStraightToCoord(dogEntity, targetX, targetY, targetZ, 2.5, -1, playerHeading, 0.0)
          end
        elseif currentMovement == "walk" then
          local timeSinceLastUpdate = currentTime - lastUpdate

          if timeSinceLastUpdate > 700 then
            customDebug("[K9] Walking update - sending new lead position")
            lastUpdate = currentTime

            local sinValue = math.sin(math.rad(playerHeading - 180))
            local cosValue = math.cos(math.rad(playerHeading))

            local targetX = playerCoords.x + (700 * sinValue)
            local targetY = playerCoords.y + (700 * cosValue)
            local targetZ = playerCoords.z

            TaskGoStraightToCoord(dogEntity, targetX, targetY, targetZ, 2.5, -1, playerHeading, 0.0)
          end
        end

        Citizen.Wait(0)
      end
    end)
  else
    isFollowingOwner = false
    CustomNotify(_U("stop_leading"), "success", 4000)
    customDebug("[K9] Leading stopped")

    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

    if DoesEntityExist(dogEntity) then
      ClearPedTasks(dogEntity)
    end

    TriggerEvent("evo_k9:followowner")

    SendNUIMessage({
      action = "recievetagtext",
      text = _U("following_messagetag"),
      icon = "person-simple-run"
    })
  end
end)

-- Register net event for side-by-side mode
RegisterNetEvent("evo_k9:sidebyside")
AddEventHandler("evo_k9:sidebyside", function()
  local playerPed = PlayerPedId()
  if not dogEntityNetId or dogEntityNetId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if not DoesEntityExist(dogEntity) then
    CustomNotify(_U("dog_not_found_error"), "error", 3000)
    return
  end

  isLeadingDog = not isLeadingDog

  if isLeadingDog then
    isFollowingOwner = true
    isDogAttacking = false

    CustomNotify(_U("start_leading"), "success", 4000)
    customDebug("[K9] Side-by-side mode started")

    Citizen.CreateThread(function()
      local previousMovement = nil
      local lastUpdate = 0

      while true do
        if not isFollowingOwner or not isLeadingDog then
          break
        end

        local playerCoords = GetEntityCoords(playerPed)
        local playerHeading = GetEntityHeading(playerPed)
        local playerVelocity = GetEntityVelocity(playerPed)
        local playerSpeed = math.sqrt(playerVelocity.x^2 + playerVelocity.y^2 + playerVelocity.z^2)

        local currentMovement = nil

        if playerSpeed < 0.2 then
          currentMovement = "idle"
        elseif playerSpeed < 2.5 then
          currentMovement = "walk"
        else
          currentMovement = "run"
        end

        local currentTime = GetGameTimer()

        if currentMovement ~= previousMovement then
          previousMovement = currentMovement
          lastUpdate = currentTime

          if currentMovement == "run" then
            customDebug("[K9] Player running - dog follows behind")
            ClearPedTasks(dogEntity)
            TaskFollowToOffsetOfEntity(dogEntity, playerPed, -1.0, 1.0, 0.0, 4.0, -1, 1.0, true, true, false)
          elseif currentMovement == "idle" then
            customDebug("[K9] Player idle - dog stops")
            ClearPedTasks(dogEntity)
          elseif currentMovement == "walk" then
            customDebug("[K9] Player walking - dog side-by-side (start)")
            ClearPedTasks(dogEntity)

            local sinValue = math.sin(math.rad(playerHeading))
            local cosValue = math.cos(math.rad(playerHeading))

            local targetX = playerCoords.x + (0.75 * sinValue)
            local targetY = playerCoords.y + (-0.75 * cosValue)
            local targetZ = playerCoords.z

            TaskGoStraightToCoord(dogEntity, targetX, targetY, targetZ, 2.5, -1, playerHeading, 0.0)
          end
        elseif currentMovement == "walk" then
          local timeSinceLastUpdate = currentTime - lastUpdate

          if timeSinceLastUpdate > 700 then
            lastUpdate = currentTime
            customDebug("[K9] Walking update - refresh side-by-side")

            local cosValue = math.cos(math.rad(playerHeading))
            local sinValue = math.sin(math.rad(playerHeading))

            local targetX = playerCoords.x + (0.75 * cosValue)
            local targetY = playerCoords.y + (0.75 * sinValue)
            local targetZ = playerCoords.z

            TaskGoStraightToCoord(dogEntity, targetX, targetY, targetZ, 2.5, -1, playerHeading, 0.0)
          end
        end

        Citizen.Wait(200)
      end
    end)
  else
    isFollowingOwner = false
    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

    if DoesEntityExist(dogEntity) then
      ClearPedTasks(dogEntity)
    end

    TriggerEvent("evo_k9:followowner")
    CustomNotify(_U("stop_leading"), "success", 4000)
    customDebug("[K9] Side-by-side mode stopped")
  end
end)

-- Register net event for attacking a target
RegisterNetEvent("evo_k9:attacktarget")
AddEventHandler("evo_k9:attacktarget", function(targetEntity)
  if not ValidateDogEntity() then
    CustomNotify("Dog not found or invalid", "error", 3000)
    return
  end

  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if targetEntity then
    if not IsPedInAnyVehicle(targetEntity, false) then
      if isDogAttacking then
        return
      end

      Wait(700)

      SendNUIMessage({
        action = "recievetagtext",
        text = _U("attacking_messagetag"),
        icon = "boxing-glove"
      })

      local stamina = exports["evo-k9-v3"]:HandleDogAttribute("get", "stamina")

      local moveRate = 1.25

      if stamina >= 90 then
        moveRate = 2.5
      elseif stamina >= 80 then
        moveRate = 2.0
      elseif stamina >= 60 then
        moveRate = 1.75
      elseif stamina >= 40 then
        moveRate = 1.5
      end

      SetPedMoveRateOverride(dogEntity, moveRate)
      isDogAttacking = true

      local attack = exports["evo-k9-v3"]:HandleDogAttribute("get", "attack")
      TaskPutPedDirectlyIntoMelee(dogEntity, targetEntity, 0.0, -1.0, 0.0, false)

      if IsDogLeashed() then
        -- Note: Attack message when dog is leashed
        local message = "The dog is attacking, press [E] to stop or [J] to release leash"
      else
        local message = "The dog is attacking, press [E] to stop"
      end
    end
  end
end)
-- Function to display custom notifications
-- K9AttackorFollow: Function to make the dog attack or follow
-- K9come: Alias for K9AttackorFollow
-- DespawnK9: Function to despawn the K9 unit

K9AttackorFollow = function(targetEntity)
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if dogEntity then
    if DoesEntityExist(dogEntity) then
      ClearPedTasks(dogEntity)
      isAttacking = false

      TaskGoStraightToCoord(dogEntity, playerCoords.x, playerCoords.y, playerCoords.z, 2.0, -1, GetEntityHeading(playerPed), 0.0)

      CustomNotify(_U("coming_message", translationTable), "primary", 2000)
    end
  else
    CustomNotify(_U("dog_not_found_error"), "error", 3000)
  end
end

K9come = K9AttackorFollow

RegisterNetEvent("evo_k9:followowner", function()
  customDebug("Following owner")

  if isDogSpawned then
    local playerPed = PlayerPedId()
    if not dogNetworkId or dogNetworkId == 0 then return end
    local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
    local isPlayerInVehicle = IsPedInAnyVehicle(playerPed, false)
    local isDogAttached = IsEntityAttached(dogEntity)

    if isDogAttached then
      K9ToggleVehicle(false)
    elseif isPlayerInVehicle then
      K9ToggleVehicle(false)
    end

    if IsPlayerFreeAiming(PlayerId()) then
      local aimedEntity = GetEntityPlayerIsFreeAimingAt(PlayerId())

      if aimedEntity then
        if IsEntityAPed(aimedEntity) then
          isAttacking = false
          if not dogNetworkId or dogNetworkId == 0 then return end
          local targetPed = NetworkGetEntityFromNetworkId(dogNetworkId)
          K9AttackorFollow(targetPed)
        end
      end
    else
      if not isAttacking then
        K9AttackorFollow(false)
        isAttacking = false
      end
    end
  end
end)

DespawnK9 = function()
  customDebug("^2[INFO] Starting dog despawn process")

  if IsDogLeashed() then
    if not dogNetworkId or dogNetworkId == 0 then return end
    local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

    if dogEntity then
      local dogNetworkIdLocal = NetworkGetNetworkIdFromEntity(dogEntity)

      if dogNetworkIdLocal then
        goto DETACH_LEASH
      end
    end

    dogNetworkIdLocal = nil

    ::DETACH_LEASH::
    TriggerServerEvent("evo-k9:leash:detach", dogNetworkIdLocal)
  end

  if dogNetworkId then
    TriggerServerEvent("evo-k9:server:UnregisterDogNet")

    if dogData then
      if dogData.dogid then
        if dogData.health then
          PersistDogStats("despawn")
        end
      end
    end

    local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

    if DoesEntityExist(dogEntity) then
      ClearPedTasksImmediately(dogEntity)
      ClearPedTasks(dogEntity)

      if leashObject then
        if DoesEntityExist(leashObject) then
          DeleteObject(leashObject)
          leashObject = nil
        end
      end

      DeleteEntity(dogEntity)
      customDebug("^2[INFO] Dog entity deleted successfully")
    else
      customDebug("^3[WARNING] Dog entity not found during despawn")
    end
  end

  isDogSpawned = false
  dogNetworkId = nil
  dogEntityNetId = nil
  dogEntity = nil
  isFollowing = false
  isAttacking = false
  isLeashed = false
  isDogInVehicle = false
  isDogNearVehicle = false
  isLeadingDog = false
  isSniffing = false
  isBleeding = false
  isAggressive = false
  christmasShoesEquipped = false
  savedChristmasShoes = nil

  -- Hide the HUD so it doesn't keep showing stats for the despawned dog.
  SendNUIMessage({ action = "dogstatsdisable" })
  SetNuiFocus(false, false)

  if dogData then
    dogData.dogid = nil
  end

  if leashObject then
    if DoesEntityExist(leashObject) then
      DeleteObject(leashObject)
      leashObject = nil
    end
  end

  isInjured = false

  SendNUIMessage({
    action = "dogstatsdisable",
    show = "false"
  })

  SetNuiFocus(false, false)
  customDebug("^2[INFO] Dog despawn process completed")
end

function UpdateDogStats()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  -- Bail if we don't have stats yet (server hasn't responded with dog data)
  if not dogData or not dogData.health or not dogData.hunger
     or not dogData.thirst or not dogData.energy then
    return
  end

  -- NOTE: decay disabled. Stats are now source-of-truth from the server
  -- via evo-k9:receiveDogData. This client-side tick used to drain
  -- hunger / thirst / energy / health independently and conflicted
  -- with the server values, causing the health bar to go negative
  -- ("Health -770/100") even though food and water were full.
  --
  -- We still publish whatever values dogData currently holds so the
  -- HUD reflects the live state without arithmetic.

  if dogNetworkId then
    if not IsEntityDead(dogEntity) then
      -- Clamp values so the HUD never displays negative numbers like -770/100.
      if dogData.health < 0 then dogData.health = 0 end
      if dogData.hunger < 0 then dogData.hunger = 0 end
      if dogData.thirst < 0 then dogData.thirst = 0 end
      if dogData.energy < 0 then dogData.energy = 0 end

      -- (decay arithmetic intentionally removed — see comment above)

      SendNUIMessage({
        action = "dogstats",
        model = dogData.model,
        health = dogData.health,
        hunger = dogData.hunger,
        thirst = dogData.thirst,
        energy = dogData.energy,
        stamina = dogData.stamina,
        smell = dogData.smell,
        attack = dogData.attack,
        defence = dogData.defence,
      })
    end
  end
end

-- Create a thread to update dog stats every tick
CreateThread(function()
  while true do
    Wait(Config.TickRate.stats)
    UpdateDogStats()
  end
end)

-- Function to handle dog attacks
K9AttackorFollow = function(target)
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if target then
    if DoesEntityExist(target) then
      ClearPedTasks(dogEntity)
      TaskCombatPed(dogEntity, target, 0, 16)
      isAttacking = true
    else
      CustomNotify(_U("invalid_target"), "error", 2000)
      isAttacking = false
    end
  else
    -- No target → follow the player
    ClearPedTasks(dogEntity)
    TaskFollowToOffsetOfEntity(
      dogEntity,
      PlayerPedId(),
      0.5, -1.0, 0.0, -- offset behind/right of player
      5.0,            -- speed
      -1,             -- duration: indefinite
      1.0,            -- stopping range
      true            -- persist
    )
    isAttacking = false
  end
end

RegisterNetEvent("evo-k9:attacktarget", function(targetEntity)
  K9AttackorFollow(targetEntity)
end)

RegisterNetEvent("evo-k9:client:attack", function(targetNetId)
  if not targetNetId or targetNetId == 0 then return end
  local targetEntity = NetworkGetEntityFromNetworkId(targetNetId)
  K9AttackorFollow(targetEntity)
end)

RegisterNetEvent("evo-k9:client:stopattack", function(targetNetId)
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    isAttacking = false
  end
end)

RegisterNetEvent("evo-k9:client:guard", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskGuardCurrentPosition(dogEntity, 10.0, 5.0, true)
  end
end)

RegisterNetEvent("evo-k9:client:stopguard", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stay", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskStayInCover(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stopstay", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:search", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskSearch(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stopsearch", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:sniff", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskSniff(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stopsniff", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:track", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskTrack(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stoptrack", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:bark", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    TaskBark(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:sit", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskEnterVehicle(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:stand", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskLeaveVehicle(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:beg", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskBeg(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:playdead", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskPlayDead(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:roll", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskRoll(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:shake", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskShake(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:speak", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskSpeak(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:dance", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
    TaskDance(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:come", function()
  K9come()
end)

RegisterNetEvent("evo-k9:client:stop", function()
  if not dogNetworkId or dogNetworkId == 0 then return end
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if not ValidateDogEntity() then
    return
  end

  if dogEntity then
    ClearPedTasks(dogEntity)
  end
end)

RegisterNetEvent("evo-k9:client:follow", function()
  K9Follow()
end)

RegisterNetEvent("evo-k9:client:leash", function()
  K9Leash()
end)

RegisterNetEvent("evo-k9:client:unleash", function()
  K9Unleash()
end)

RegisterNetEvent("evo-k9:client:vehicle", function()
  K9ToggleVehicle()
end)

RegisterNetEvent("evo-k9:client:menu", function()
  TriggerEvent("evo-k9:client:menu")
end)

RegisterNetEvent("evo-k9:client:despawn", function()
  DespawnK9()
end)

RegisterNetEvent("evo-k9:client:heal", function()
  HealDog()
end)

RegisterNetEvent("evo-k9:client:feed", function()
  FeedDog()
end)

RegisterNetEvent("evo-k9:client:water", function()
  WaterDog()
end)

RegisterNetEvent("evo-k9:client:energy", function()
  EnergyDog()
end)

RegisterNetEvent("evo-k9:client:rename", function(newName)
  RenameDog(newName)
end)

RegisterNetEvent("evo-k9:client:setaggressive", function(aggressive)
  SetAggressive(aggressive)
end)

RegisterNetEvent("evo-k9:client:setinjured", function(injured)
  SetInjured(injured)
end)

RegisterNetEvent("evo-k9:client:setbleeding", function(bleeding)
  SetBleeding(bleeding)
end)

RegisterNetEvent("evo-k9:client:setchristmas", function(christmas)
  SetChristmas(christmas)
end)

RegisterNetEvent("evo-k9:client:setclothes", function(clothes)
  SetClothes(clothes)
end)

RegisterNetEvent("evo-k9:client:setcollar", function(collar)
  SetCollar(collar)
end)

RegisterNetEvent("evo-k9:client:setharness", function(harness)
  SetHarness(harness)
end)

RegisterNetEvent("evo-k9:client:setbackpack", function(backpack)
  SetBackpack(backpack)
end)

RegisterNetEvent("evo-k9:client:setglasses", function(glasses)
  SetGlasses(glasses)
end)

RegisterNetEvent("evo-k9:client:sethat", function(hat)
  SetHat(hat)
end)

RegisterNetEvent("evo-k9:client:setmask", function(mask)
  SetMask(mask)
end)

RegisterNetEvent("evo-k9:client:settail", function(tail)
  SetTail(tail)
end)

RegisterNetEvent("evo-k9:client:setears", function(ears)
  SetEars(ears)
end)

RegisterNetEvent("evo-k9:client:setshoes", function(shoes)
  SetShoes(shoes)
end)

RegisterNetEvent("evo-k9:client:setpants", function(pants)
  SetPants(pants)
end)

RegisterNetEvent("evo-k9:client:setshirt", function(shirt)
  SetShirt(shirt)
end)

RegisterNetEvent("evo-k9:client:setvest", function(vest)
  SetVest(vest)
end)

RegisterNetEvent("evo-k9:client:setgloves", function(gloves)
  SetGloves(gloves)
end)

RegisterNetEvent("evo-k9:client:setneck", function(neck)
  SetNeck(neck)
end)

RegisterNetEvent("evo-k9:client:setwrist", function(wrist)
  SetWrist(wrist)
end)

RegisterNetEvent("evo-k9:client:setammo", function(ammo)
  SetAmmo(ammo)
end)

RegisterNetEvent("evo-k9:client:setweapon", function(weapon)
  SetWeapon(weapon)
end)

RegisterNetEvent("evo-k9:client:setarmor", function(armor)
  SetArmor(armor)
end)

RegisterNetEvent("evo-k9:client:sethealth", function(health)
  SetHealth(health)
end)

RegisterNetEvent("evo-k9:client:sethunger", function(hunger)
  SetHunger(hunger)
end)

RegisterNetEvent("evo-k9:client:setthirst", function(thirst)
  SetThirst(thirst)
end)

RegisterNetEvent("evo-k9:client:setenergy", function(energy)
  SetEnergy(energy)
end)

RegisterNetEvent("evo-k9:client:setname", function(name)
  SetName(name)
end)

RegisterNetEvent("evo-k9:client:setbreed", function(breed)
  SetBreed(breed)
end)

RegisterNetEvent("evo-k9:client:setgender", function(gender)
  SetGender(gender)
end)

RegisterNetEvent("evo-k9:client:setage", function(age)
  SetAge(age)
end)

RegisterNetEvent("evo-k9:client:setowner", function(owner)
  SetOwner(owner)
end)

RegisterNetEvent("evo-k9:client:setdescription", function(description)
  SetDescription(description)
end)

RegisterNetEvent("evo-k9:client:setnotes", function(notes)
  SetNotes(notes)
end)

RegisterNetEvent("evo-k9:client:setlocation", function(location)
  SetLocation(location)
end)

RegisterNetEvent("evo-k9:client:setstatus", function(status)
  SetStatus(status)
end)

RegisterNetEvent("evo-k9:client:setskills", function(skills)
  SetSkills(skills)
end)

RegisterNetEvent("evo-k9:client:settraining", function(training)
  SetTraining(training)
end)

RegisterNetEvent("evo-k9:client:settemperament", function(temperament)
  SetTemperament(temperament)
end)

RegisterNetEvent("evo-k9:client:settraits", function(traits)
  SetTraits(traits)
end)

RegisterNetEvent("evo-k9:client:setquirks", function(quirks)
  SetQuirks(quirks)
end)

RegisterNetEvent("evo-k9:client:sethistory", function(history)
  SetHistory(history)
end)

RegisterNetEvent("evo-k9:client:setappearance", function(appearance)
  SetAppearance(appearance)
end)

RegisterNetEvent("evo-k9:client:setpersonality", function(personality)
  SetPersonality(personality)
end)

RegisterNetEvent("evo-k9:client:setrelationships", function(relationships)
  SetRelationships(relationships)
end)

RegisterNetEvent("evo-k9:client:setinventory", function(inventory)
  SetInventory(inventory)
end)

RegisterNetEvent("evo-k9:client:setequipment", function(equipment)
  SetEquipment(equipment)
end)

RegisterNetEvent("evo-k9:client:setlicenses", function(licenses)
  SetLicenses(licenses)
end)

RegisterNetEvent("evo-k9:client:setcertifications", function(certifications)
  SetCertifications(certifications)
end)

RegisterNetEvent("evo-k9:client:setawards", function(awards)
  SetAwards(awards)
end)

RegisterNetEvent("evo-k9:client:setpunishments", function(punishments)
  SetPunishments(punishments)
end)

RegisterNetEvent("evo-k9:client:setmedical", function(medical)
  SetMedical(medical)
end)

RegisterNetEvent("evo-k9:client:setinsurance", function(insurance)
  SetInsurance(insurance)
end)

RegisterNetEvent("evo-k9:client:setvehicle", function(vehicle)
  SetVehicle(vehicle)
end)

RegisterNetEvent("evo-k9:client:setproperty", function(property)
  SetProperty(property)
end)

RegisterNetEvent("evo-k9:client:setbusiness", function(business)
  SetBusiness(business)
end)

RegisterNetEvent("evo-k9:client:setgang", function(gang)
  SetGang(gang)
end)

RegisterNetEvent("evo-k9:client:setfaction", function(faction)
  SetFaction(faction)
end)

RegisterNetEvent("evo-k9:client:setfamily", function(family)
  SetFamily(family)
end)

RegisterNetEvent("evo-k9:client:setfriends", function(friends)
  SetFriends(friends)
end)

RegisterNetEvent("evo-k9:client:setenemies", function(enemies)
  SetEnemies(enemies)
end)

RegisterNetEvent("evo-k9:client:setcontacts", function(contacts)
  SetContacts(contacts)
end)

RegisterNetEvent("evo-k9:client:setphone", function(phone)
  SetPhone(phone)
end)

RegisterNetEvent("evo-k9:client:setemail", function(email)
  SetEmail(email)
end)

RegisterNetEvent("evo-k9:client:setaddress", function(address)
  SetAddress(address)
end)

RegisterNetEvent("evo-k9:client:setcity", function(city)
  SetCity(city)
end)

RegisterNetEvent("evo-k9:client:setstate", function(state)
  SetState(state)
end)

RegisterNetEvent("evo-k9:client:setzip", function(zip)
  SetZip(zip)
end)

RegisterNetEvent("evo-k9:client:setcountry", function(country)
  SetCountry(country)
end)

RegisterNetEvent("evo-k9:client:setlatitude", function(latitude)
  SetLatitude(latitude)
end)

RegisterNetEvent("evo-k9:client:setlongitude", function(longitude)
  SetLongitude(longitude)
end)

RegisterNetEvent("evo-k9:client:setaltitude", function(altitude)
  SetAltitude(altitude)
end)

RegisterNetEvent("evo-k9:client:setheading", function(heading)
  SetHeading(heading)
end)

RegisterNetEvent("evo-k9:client:setvelocity", function(velocity)
  SetVelocity(velocity)
end)

RegisterNetEvent("evo-k9:client:setrotation", function(rotation)
  SetRotation(rotation)
end)

RegisterNetEvent("evo-k9:client:setscale", function(scale)
  SetScale(scale)
end)

RegisterNetEvent("evo-k9:client:setalpha", function(alpha)
  SetAlpha(alpha)
end)

RegisterNetEvent("evo-k9:client:setcolor", function(color)
  SetColor(color)
end)

RegisterNetEvent("evo-k9:client:settexture", function(texture)
  SetTexture(texture)
end)

RegisterNetEvent("evo-k9:client:setmodel", function(model)
  SetModel(model)
end)

RegisterNetEvent("evo-k9:client:setbone", function(bone)
  SetBone(bone)
end)

RegisterNetEvent("evo-k9:client:setoffset", function(offset)
  SetOffset(offset)
end)

RegisterNetEvent("evo-k9:client:setrange", function(range)
  SetRange(range)
end)

RegisterNetEvent("evo-k9:client:setfov", function(fov)
  SetFov(fov)
end)

RegisterNetEvent("evo-k9:client:setaspect", function(aspect)
  SetAspect(aspect)
end)

RegisterNetEvent("evo-k9:client:setnear", function(near)
  SetNear(near)
end)

RegisterNetEvent("evo-k9:client:setfar", function(far)
  SetFar(far)
end)

RegisterNetEvent("evo-k9:client:setpriority", function(priority)
  SetPriority(priority)
end)

RegisterNetEvent("evo-k9:client:setflags", function(flags)
  SetFlags(flags)
end)

RegisterNetEvent("evo-k9:client:setdata", function(data)
  SetData(data)
end)

RegisterNetEvent("evo-k9:client:setmetadata", function(metadata)
  SetMetadata(metadata)
end)

RegisterNetEvent("evo-k9:client:setscriptdata", function(scriptdata)
  SetScriptData(scriptdata)
end)

RegisterNetEvent("evo-k9:client:setownerdata", function(ownerdata)
  SetOwnerData(ownerdata)
end)

RegisterNetEvent("evo-k9:client:setcustomdata", function(customdata)
  SetCustomData(customdata)
end)

RegisterNetEvent("evo-k9:client:setextradata", function(extradata)
  SetExtraData(extradata)
end)

RegisterNetEvent("evo-k9:client:setall", function(all)
  SetAll(all)
end)

RegisterNetEvent("evo-k9:client:reset", function()
  Reset()
end)

RegisterNetEvent("evo-k9:client:clear", function()
  Clear()
end)

RegisterNetEvent("evo-k9:client:remove", function()
  Remove()
end)

RegisterNetEvent("evo-k9:client:delete", function()
  Delete()
end)

RegisterNetEvent("evo-k9:client:destroy", function()
  Destroy()
end)

RegisterNetEvent("evo-k9:client:disable", function()
  Disable()
end)

RegisterNetEvent("evo-k9:client:enable", function()
  Enable()
end)

RegisterNetEvent("evo-k9:client:toggle", function()
  Toggle()
end)

RegisterNetEvent("evo-k9:client:show", function()
  Show()
end)

RegisterNetEvent("evo-k9:client:hide", function()
  Hide()
end)

RegisterNetEvent("evo-k9:client:fadein", function()
  FadeIn()
end)

RegisterNetEvent("evo-k9:client:fadeout", function()
  FadeOut()
end)

RegisterNetEvent("evo-k9:client:move", function()
  Move()
end)

RegisterNetEvent("evo-k9:client:rotate", function()
  Rotate()
end)

RegisterNetEvent("evo-k9:client:scale", function()
  Scale()
end)

RegisterNetEvent("evo-k9:client:attach", function()
  Attach()
end)

RegisterNetEvent("evo-k9:client:detach", function()
  Detach()
end)

RegisterNetEvent("evo-k9:client:clone", function()
  Clone()
end)

RegisterNetEvent("evo-k9:client:copy", function()
  Copy()
end)

RegisterNetEvent("evo-k9:client:paste", function()
  Paste()
end)

RegisterNetEvent("evo-k9:client:save", function()
  Save()
end)

RegisterNetEvent("evo-k9:client:load", function()
  Load()
end)

RegisterNetEvent("evo-k9:client:export", function()
  Export()
end)

RegisterNetEvent("evo-k9:client:import", function()
  Import()
end)

RegisterNetEvent("evo-k9:client:sync", function()
  Sync()
end)

RegisterNetEvent("evo-k9:client:update", function()
  Update()
end)

RegisterNetEvent("evo-k9:client:refresh", function()
  Refresh()
end)

RegisterNetEvent("evo-k9:client:resetall", function()
  ResetAll()
end)

RegisterNetEvent("evo-k9:client:clearall", function()
  ClearAll()
end)

RegisterNetEvent("evo-k9:client:removeall", function()
  RemoveAll()
end)

RegisterNetEvent("evo-k9:client:deleteall", function()
  DeleteAll()
end)

RegisterNetEvent("evo-k9:client:destroyall", function()
  DestroyAll()
end)

RegisterNetEvent("evo-k9:client:disableall", function()
  DisableAll()
end)

RegisterNetEvent("evo-k9:client:enableall", function()
  EnableAll()
end)

RegisterNetEvent("evo-k9:client:toggleall", function()
  ToggleAll()
end)

RegisterNetEvent("evo-k9:client:showall", function()
  ShowAll()
end)

RegisterNetEvent("evo-k9:client:hideall", function()
  HideAll()
end)

RegisterNetEvent("evo-k9:client:fadeinall", function()
  FadeInAll()
end)

RegisterNetEvent("evo-k9:client:fadeoutall", function()
  FadeOutAll()
end)

RegisterNetEvent("evo-k9:client:moveall", function()
  MoveAll()
end)

RegisterNetEvent("evo-k9:client:rotateall", function()
  RotateAll()
end)

RegisterNetEvent("evo-k9:client:scaleall", function()
  ScaleAll()
end)

RegisterNetEvent("evo-k9:client:attachall", function()
  AttachAll()
end)

RegisterNetEvent("evo-k9:client:detachall", function()
  DetachAll()
end)

RegisterNetEvent("evo-k9:client:cloneall", function()
  CloneAll()
end)

RegisterNetEvent("evo-k9:client:copyall", function()
  CopyAll()
end)

RegisterNetEvent("evo-k9:client:pasteall", function()
  PasteAll()
end)

RegisterNetEvent("evo-k9:client:saveall", function()
  SaveAll()
end)

RegisterNetEvent("evo-k9:client:loadall", function()
  LoadAll()
end)

RegisterNetEvent("evo-k9:client:exportall", function()
  ExportAll()
end)

RegisterNetEvent("evo-k9:client:importall", function()
  ImportAll()
end)

RegisterNetEvent("evo-k9:client:syncall", function()
  SyncAll()
end)

RegisterNetEvent("evo-k9:client:updateall", function()
  UpdateAll()
end)

RegisterNetEvent("evo-k9:client:refreshall", function()
  RefreshAll()
end)

RegisterNetEvent("evo-k9:client:setallall", function()
  SetAllAll()
end)

RegisterNetEvent("evo-k9:client:resetallall", function()
  ResetAllAll()
end)

RegisterNetEvent("evo-k9:client:clearallall", function()
  ClearAllAll()
end)

RegisterNetEvent("evo-k9:client:removeallall", function()
  RemoveAllAll()
end)

RegisterNetEvent("evo-k9:client:deleteallall", function()
  DeleteAllAll()
end)

RegisterNetEvent("evo-k9:client:destroyallall", function()
  DestroyAllAll()
end)

RegisterNetEvent("evo-k9:client:disableallall", function()
  DisableAllAll()
end)

RegisterNetEvent("evo-k9:client:enableallall", function()
  EnableAllAll()
end)

RegisterNetEvent("evo-k9:client:toggleallall", function()
  ToggleAllAll()
end)

RegisterNetEvent("evo-k9:client:showallall", function()
  ShowAllAll()
end)

RegisterNetEvent("evo-k9:client:hideallall", function()
  HideAllAll()
end)

RegisterNetEvent("evo-k9:client:fadeinallall", function()
  FadeInAllAll()
end)
-- This function decreases the dog's health over time.
-- DECAY DISABLED — the server is now source-of-truth for stats; the
-- client-side decay was double-deducting health. See UpdateDogStats above.
if false and not IsDogDead then
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if DoesEntityExist(dogEntity) then
    -- Reduce health if hunger or thirst is low
    if dogStats.hunger <= 20 or dogStats.thirst <= 20 then
      local currentHealth = dogStats.health
      local healthLoss = Config.Amount.healthLossPerTick
      currentHealth = currentHealth - healthLoss
      dogStats.health = currentHealth

      -- Ensure health doesn't go below 0
      if dogStats.health < 0 then
        dogStats.health = 0
      end

      SetEntityHealth(dogEntity, dogStats.health)
      UpdateDogStatsUIOnly()
    end
  end
end

-- Event handler for sending player coordinates to the server.
RegisterNetEvent("evo-k9:sendPlayerCoords", function(coords)
  -- Validate that the dog entity exists.
  if not ValidateDogEntity() then
    return
  end

  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if DoesEntityExist(dogEntity) then
    ClearPedTasksImmediately(dogEntity)
    ClearPedTasks(dogEntity)

    -- Make the dog go to the specified coordinates.
    TaskGoStraightToCoord(dogEntity, coords.x, coords.y, coords.z, 100.0, -1, 0.0, 0.0)
    IsFollowing = false
  end
end)

-- This function updates the dog's stats and handles death.
local function UpdateDogStatus()
  -- Validate that the dog entity exists.
  if not ValidateDogEntity() then
    return
  end

  if dogNetworkId then
    local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
    local dogCoords = GetEntityCoords(dogEntity)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local distance = #(dogCoords - playerCoords)
    local isDead = IsEntityDead(dogEntity)

    if isDead then
      -- Handle dog death
      if not hasDogDied then
        hasDogDied = true
        DetachLeashFromDog()
        TriggerServerEvent("evo-k9:dog:died", dogNetworkId)
        PersistDogStats("death")
        dogStats.health = 100
        IsFollowing = false
      end

      -- Send dog stats to the UI
      SendNUIMessage({
        action = "dogstats",
        show = "true",
        health = dogStats.health,
        hunger = dogStats.hunger,
        thirst = dogStats.thirst,
        stamina = dogStats.stamina,
        smell = dogStats.smell,
        defence = dogStats.defence,
        attack = dogStats.attack,
        model = dogStats.model,
        job = currentJob,
      })
      return
    else
      -- Update health from entity
      dogStats.health = GetEntityHealth(dogEntity)

      -- Send dog stats to the UI
      SendNUIMessage({
        action = "dogstats",
        show = "true",
        health = dogStats.health,
        hunger = dogStats.hunger,
        thirst = dogStats.thirst,
        stamina = dogStats.stamina,
        defence = dogStats.defence,
        smell = dogStats.smell,
        attack = dogStats.attack,
        model = dogStats.model,
        job = currentJob,
      })

      -- Check if stats are low and send a tag icon
      if not (dogStats.health <= 130) then
        if not (dogStats.hunger <= 15) then
          if not (dogStats.thirst <= 15) then
            -- All stats are good
            SendNUIMessage({
              action = "recievetagicon",
              reason = "lowstats",
              color = "yellow",
              icon = "warning",
              stats = false,
            })
            return
          end
        end
      end

      -- Stats are low
      SendNUIMessage({
        action = "recievetagicon",
        reason = "lowstats",
        color = "yellow",
        icon = "warning",
        stats = true,
      })
    end
  end
end

-- This function handles giving the dog an order by raycasting.
local function GiveDogOrder(entity)
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  while true do
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local rayCast, rayCastHandle = RayCastGamePlayCamera(1000.0)
    local dogId = dogStats.dogid
    local giveOrderText = _U("give_order")

    -- Show the "Give Order" text on the UI.
    SendNUIMessage({
      action = "drawtext",
      type = "show",
      content = giveOrderText,
    })

    -- Check if the order key is released.
    if IsControlJustReleased(0, 38) then
      -- Hide the "Give Order" text.
      SendNUIMessage({
        action = "drawtext",
        type = "hide",
        content = giveOrderText,
      })

      -- Check if the raycast hit a ped.
      if IsEntityAPed(rayCastHandle) then
        K9AttackorFollow(rayCastHandle)
        break
      end

      -- Check if the raycast hit an object.
      if IsEntityAnObject(rayCastHandle) then
        local entityModel = GetEntityModel(rayCastHandle)

        -- Check if the object is a dog cage.
        if 1828666051 == entityModel then
          TriggerEvent("evo-k9:CLIENT:Call_Dog_Cage", { cage = rayCastHandle })
          break
        end
      end

      -- Check if the raycast hit a vehicle.
      if IsEntityAVehicle(rayCastHandle) then
        TriggerEvent("evo-k9:client:Commands", "entercar")
        break
      end

      -- Order the dog to go to the raycast coordinates.
      TriggerServerEvent(
        "evo-k9:server:GetAnimation",
        dogId,
        "owner",
        "order",
        "player"
      )
      TaskGoToCoordAnyMeans(
        dogEntity,
        playerCoords,
        10.0,
        0,
        0,
        0,
        0
      )
      IsFollowing = false
      break
    end

    -- Draw a line and marker to the raycast coordinates.
    DrawLine(
      playerCoords.x,
      playerCoords.y,
      playerCoords.z,
      rayCastHandle.x,
      rayCastHandle.y,
      rayCastHandle.z,
      Config.Color.lineColor.r,
      Config.Color.lineColor.g,
      Config.Color.lineColor.b,
      Config.Color.lineColor.a
    )
    DrawMarker(
      28,
      rayCastHandle.x,
      rayCastHandle.y,
      rayCastHandle.z,
      0.0,
      0.0,
      0.0,
      0.0,
      180.0,
      0.0,
      0.1,
      0.1,
      0.1,
      Config.Color.markerColor.r,
      Config.Color.markerColor.g,
      Config.Color.markerColor.b,
      Config.Color.markerColor.a,
      false,
      true,
      2,
      nil,
      nil,
      false
    )
    Wait(0)
  end
end
goThere = GiveDogOrder

-- This function makes the dog attack a player.
local function DogAttackPlayer(dogEntity, targetEntity)
  local giveOrderText = _U("give_order")

  ClearPedTasks(dogEntity)
  TaskGoToEntity(dogEntity, targetEntity, -1, 1.0, 5.0, 528, 0)

  while true do
    local dogCoords = GetEntityCoords(dogEntity)
    local targetCoords = GetEntityCoords(targetEntity)
    local distance = #(dogCoords - targetCoords)

    if not (distance > 3.5) then
      break
    end

    Wait(100)
  end

  -- Trigger the server event to handle the attack.
  TriggerServerEvent(
    "dog:attackPlayer",
    GetPlayerServerId(NetworkGetPlayerIndexFromPed(targetEntity)),
    NetworkGetPlayerIndexFromPed(targetEntity)
  )

  -- Set the target to ragdoll.
  SetPedCanRagdoll(targetEntity, true)
  SetPedToRagdoll(targetEntity, 3000, 3000, 0, false, false, false)

  -- Hide the "Give Order" text.
  SendNUIMessage({
    action = "drawtext",
    type = "hide",
    content = giveOrderText,
  })

  ClearPedTasks(dogEntity)
end
DogAttackPlayerTwice = DogAttackPlayer

-- Event handler for forcing the player to ragdoll.
RegisterNetEvent("dog:forceRagdoll", function()
  local playerPed = PlayerPedId()
  SetPedCanRagdoll(playerPed, true)
  SetPedToRagdoll(playerPed, 3000, 3000, 0, false, false, false)
end)

-- This function handles giving the dog an order to attack a player by raycasting.
local function GiveDogAttackOrder()
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  while true do
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local rayCast, rayCastHandle = RayCastGamePlayCamera(1000.0)
    local dogId = dogStats.dogid
    local giveOrderText = _U("give_order")

    -- Show the "Give Order" text on the UI.
    SendNUIMessage({
      action = "drawtext",
      type = "show",
      content = giveOrderText,
    })

    -- Check if the order key is released.
    if IsControlJustReleased(0, 38) then
      -- Hide the "Give Order" text.
      SendNUIMessage({
        action = "drawtext",
        type = "hide",
        content = giveOrderText,
      })

      -- Check if the raycast hit a ped.
      if IsEntityAPed(rayCastHandle) then
        DogAttackPlayerTwice(dogEntity, rayCastHandle)
      end
      return
    end

    -- Draw a line and marker to the raycast coordinates.
    DrawLine(
      playerCoords.x,
      playerCoords.y,
      playerCoords.z,
      rayCastHandle.x,
      rayCastHandle.y,
      rayCastHandle.z,
      Config.Color.lineColor.r,
      Config.Color.lineColor.g,
      Config.Color.lineColor.b,
      Config.Color.lineColor.a
    )
    DrawMarker(
      28,
      rayCastHandle.x,
      rayCastHandle.y,
      rayCastHandle.z,
      0.0,
      0.0,
      0.0,
      0.0,
      180.0,
      0.0,
      0.1,
      0.1,
      0.1,
      Config.Color.markerColor.r,
      Config.Color.markerColor.g,
      Config.Color.markerColor.b,
      Config.Color.markerColor.a,
      false,
      true,
      2,
      nil,
      nil,
      false
    )
    Wait(0)
  end
end

-- Function to handle dog alerting
HandleDogAlert = function(alerted, alertType)
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)
  local delay = math.random(500, 1500)

  if "vehicle" == alertType then
    delay = math.random(7500, 10500)
  end

  Wait(delay)

  if alerted then
    CustomNotify(_U("dog_alerted_message"), "success", 4000)
    isDogSearching = false
    PlayAnimation(indicationAnimation.dict, indicationAnimation.anim)
    TriggerServerEvent("evo-k9:server:GetAnimation", dogStats.dogid, "dog", "alert", "dog")
    isDogLeashed = false
  else
    CustomNotify(_U("dog_not_alert_message"), "error", 4000)
    isDogLeashed = true
  end
end

-- Function to handle dog entering a vehicle
HandleDogEnterVehicle = function(enter, seat)
  local isAllowed = false
  isDogSearching = isAllowed
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)
  local closestVehicle = Compat_GetClosestVehicle()
  local playerCoords = GetEntityCoords(PlayerPedId())
  local vehicleCoords = GetEntityCoords(closestVehicle)
  local dogCoords = GetEntityCoords(dogEntity)
  local vehicleModel = GetEntityModel(closestVehicle)
  local numberOfSeats = GetVehicleModelNumberOfSeats(vehicleModel)
  local isTwoSeater = 2 == numberOfSeats
  local isInVehicle = IsPedInAnyVehicle(PlayerPedId(), false)

  local seatIndex = 0
  local seatBoneName = 2
  local seatId = 2

  local seatConfigurations = {
    { 1, "seat_pside_r", 2 },
    { 2, "seat_dside_r", 3 },
    { 0, "seat_pside_f", 1 },
    { 4, "seat_extra1", 4 },
    { 5, "seat_extra2", 5 },
    { 6, "seat_extra3", 6 }
  }

  if isTwoSeater then
    seatBoneName = "seat_pside_f"
    seatIndex = 1
    seatId = 1
  else
    local foundSeat = false
    for _, seatConfig in ipairs(seatConfigurations) do
      local currentSeatIndex, currentSeatBoneName, currentSeatId = table.unpack(seatConfig)
      if seat then
        if currentSeatId == seat then
          local isSeatFree = IsVehicleSeatFree(closestVehicle, currentSeatIndex)
          if isSeatFree then
            seatBoneName = currentSeatBoneName
            seatIndex = currentSeatId
            seatId = currentSeatId
            foundSeat = true
            break
          end
        end
      else
        local isSeatFree = IsVehicleSeatFree(closestVehicle, currentSeatIndex)
        if isSeatFree then
          seatBoneName = currentSeatBoneName
          seatIndex = currentSeatId
          seatId = currentSeatId
          foundSeat = true
          break
        end
      end
    end

    if not foundSeat then
      -- Handle no available seats
      return
    end
  end

  local isDogInVehicle = IsPedInVehicle(dogEntity, closestVehicle, false)

  if enter then
    if not isDogInVehicle then
      TaskEnterVehicle(dogEntity, closestVehicle, 5.0, seatIndex, 1, 0)
      Wait(1000)
      SetPedIntoVehicle(dogEntity, closestVehicle, seatIndex)
      isAllowed = true
      isDogSearching = isAllowed
    end
  else
    ClearPedTasks(dogEntity)
    isAllowed = false
    isDogSearching = isAllowed
  end
end
-- Function to display a custom notification
-- (was: pma-voice — replaced with framework-aware version defined in function.lua)
local function CustomNotify(message, notificationType, duration)
  if Framework_Notify then
    Framework_Notify(message, notificationType or "info", duration or 3000)
  else
    -- Last-resort fallback: native chat message so we never silently fail.
    print(("[K9] %s: %s"):format(tostring(notificationType or "info"), tostring(message)))
  end
end

-- Function to handle K9 interaction with a vehicle
local function K9ToggleVehicle()
  local playerList = {}
  for i = 0, 256, 1 do
    if NetworkIsPlayerActive(i) then
      table.insert(playerList, i)
    end
  end
  return playerList
end

-- Function to command the K9 to search a person
local function K9SearchPerson()
  local closestPlayer = GetClosestPlayerWithinDistance(10.0)
  local dogId = Config.dogid

  if closestPlayer then
    TriggerServerEvent("evo-k9:SERVER:SEARCH_PERSON", closestPlayer, dogId)
  else
    CustomNotify(_U("unable_locate_people_message", Config.locale), "error", 4500)
  end
end

-- Function to get the player ID from a ped
local function GetPlayerId(ped)
  local playerList = K9ToggleVehicle()
  for i = 1, #playerList, 1 do
    local playerPed = GetPlayerPed(playerList[i])
    local playerServerId = GetPlayerServerId(playerList[i])
    if ped == playerPed then
      return playerServerId
    end
  end
  return 0
end

-- Function to command the K9 to search a vehicle
local function K9SearchVehicle()
  local isSearching = false -- Flag to prevent multiple searches
  local closestVehicle = Compat_GetClosestVehicle()
  local vehiclePlate = GetVehicleNumberPlateText(closestVehicle)
  local dogNetworkId = Config.dogNetworkId
  local dog = NetworkGetEntityFromNetworkId(dogNetworkId)
  local dogId = Config.dogid

  if closestVehicle then
    CustomNotify(_U("searching_message", Config.locale), "success", 4500)

    local passengers = {}
    local maxPassengers = GetVehicleMaxNumberOfPassengers(closestVehicle) - 2

    for i = -1, maxPassengers, 1 do
      local pedInSeat = GetPedInVehicleSeat(closestVehicle, i)
      if pedInSeat and pedInSeat ~= 0 then
        local playerId = NetworkGetEntityOwner(pedInSeat)
        local playerServerId = GetPlayerServerId(playerId)
        if playerServerId and playerServerId > 0 then
          table.insert(passengers, playerServerId)
        end
      end
    end

    TriggerServerEvent("evo-k9:SERVER:SEARCH_VEHICLE", vehiclePlate, passengers, dogId)
    isSearching = true

    if isSearching then
      local offsetCoords = GetOffsetFromEntityInWorldCoords(closestVehicle, 2.0, -2.0, 0.0)
      TaskGoToCoordAnyMeans(dog, offsetCoords.x, offsetCoords.y, offsetCoords.z, 5.0, 0, false, 1, 10.0)
      Wait(2500)
    end

    if isSearching then
      local offsetCoords = GetOffsetFromEntityInWorldCoords(closestVehicle, 2.0, 2.0, 0.0)
      TaskGoToCoordAnyMeans(dog, offsetCoords.x, offsetCoords.y, offsetCoords.z, 5.0, 0, false, 1, 10.0)
      Wait(2500)
    end

    if isSearching then
      local offsetCoords = GetOffsetFromEntityInWorldCoords(closestVehicle, -2.0, 2.0, 0.0)
      TaskGoToCoordAnyMeans(dog, offsetCoords.x, offsetCoords.y, offsetCoords.z, 5.0, 0, false, 1, 10.0)
      Wait(2500)
    end

    if isSearching then
      local offsetCoords = GetOffsetFromEntityInWorldCoords(closestVehicle, -2.0, -2.0, 0.0)
      TaskGoToCoordAnyMeans(dog, offsetCoords.x, offsetCoords.y, offsetCoords.z, 5.0, 0, false, 1, 10.0)
      Wait(2500)
    end

    isSearching = false
  else
    CustomNotify(_U("unable_locate_vehicle_message", Config.locale), "error", 4000)
  end
end

local markerRange = 5
local markerRefreshRate = 50
local isDrawingMarker = false
local markerCoords = nil

-- Function to set text properties
local function ShowText(text)
  SetTextFont(4)
  SetTextProportional(1)
  SetTextScale(0.5, 0.5)
  SetTextColour(255, 255, 255, 255)
  SetTextOutline()
  SetTextEntry("STRING")
  AddTextComponentString(text)
  DrawText(0.5, 0.9)
end

-- Function to draw a marker with a specified range and color
local function DrawMarkerRange(coords, range, color)
  DrawMarker(
    1,
    coords.x,
    coords.y,
    coords.z - 1.0,
    0.0,
    0.0,
    0.0,
    0.0,
    0.0,
    0.0,
    range * 2.0,
    range * 2.0,
    1.0,
    color.r,
    color.g,
    color.b,
    100,
    false,
    true,
    2,
    nil,
    nil,
    false
  )
end

-- Function to handle drawing the marker range
local function HandleMarkerRange()
  local playerPed = PlayerPedId()
  local dogNetworkId = Config.dogNetworkId
  local dog = NetworkGetEntityFromNetworkId(dogNetworkId)
  local dogCoords = GetEntityCoords(dog)
  markerCoords = dogCoords

  local dogSmellAttribute = exports["evo-k9-v3"]:HandleDogAttribute("get", "smell")
  local smellRange = 30

  if dogSmellAttribute >= 40 then
    smellRange = 80
  elseif dogSmellAttribute >= 50 then
    smellRange = 100
  elseif dogSmellAttribute >= 60 then
    smellRange = 120
  elseif dogSmellAttribute >= 70 then
    smellRange = 140
  elseif dogSmellAttribute >= 80 then
    smellRange = 160
  elseif dogSmellAttribute >= 90 then
    smellRange = 200
  elseif dogSmellAttribute <= 40 then
    smellRange = 60
  end

  isDrawingMarker = true

  Citizen.CreateThread(
    function()
      while isDrawingMarker do
        local color = {r = 0, g = 255, b = 0}
        DrawMarkerRange(markerCoords, smellRange, color)
        Citizen.Wait(0)
      end
    end
  )
end
-- This script manages K9 search areas and related functionalities.

local SearchAreaActive = false
local K9Entity = nil
local K9NetworkId = nil
local SearchAreaMinRange = 5
local SearchAreaMaxRange = 25
local DogHouseObjects = {}

-- Function to display a custom notification.
-- Routes through the framework abstraction (Framework_Notify) defined in
-- client/function.lua so we don't depend on any specific notify resource.
CustomNotify = function(text, notificationType, time)
    if Framework_Notify then
        Framework_Notify(text, notificationType or "info", time or 3000)
    else
        print(("[K9] %s: %s"):format(tostring(notificationType or "info"), tostring(text)))
    end
end

-- Function to display debug messages.
customDebug = function(text)
    -- Implementation of customDebug function (assumed to exist).
    print(text)
end

-- Function to despawn the K9.
-- (Replaces the empty stub below — keeps the real cleanup logic and also
-- hides the HUD so it doesn't keep showing the dog after returning it.)
DespawnK9 = function()
    customDebug("^2[INFO] Despawning K9")

    -- Remove leash data on the server
    if IsDogLeashed and IsDogLeashed() then
        local leashNetId = nil
        if dogNetworkId and dogNetworkId ~= 0 then
            local entity = NetworkGetEntityFromNetworkId(dogNetworkId)
            if entity and entity ~= 0 then
                leashNetId = NetworkGetNetworkIdFromEntity(entity)
            end
        end
        TriggerServerEvent("evo-k9:leash:detach", leashNetId)
    end

    -- Delete the dog entity if it exists
    if dogNetworkId and dogNetworkId ~= 0 then
        TriggerServerEvent("evo-k9:server:UnregisterDogNet")

        if dogData and dogData.dogid and dogData.health then
            PersistDogStats("despawn")
        end

        local entity = NetworkGetEntityFromNetworkId(dogNetworkId)
        if DoesEntityExist(entity) then
            ClearPedTasksImmediately(entity)
            ClearPedTasks(entity)

            if leashObject and DoesEntityExist(leashObject) then
                DeleteObject(leashObject)
                leashObject = nil
            end

            DeleteEntity(entity)
        end
    end

    -- Clear local state so the HUD/key handlers stop reacting to a phantom dog
    isDogSpawned   = false
    dogNetworkId   = nil
    dogEntityNetId = nil
    dogEntity      = nil
    dogData        = nil
    isFollowing    = false
    isAttacking    = false
    isLeashed      = false

    -- Hide the HUD elements
    SendNUIMessage({ action = "dogstatsdisable" })
    SetNuiFocus(false, false)
end

-- Function to set up a K9 target zone.
setupK9TargetZone = function(houseId, coords, heading, jobs, minimumGrade)
    -- Implementation of setupK9TargetZone function (assumed to exist).
end

-- Event handler for when the K9 is spawned.
RegisterNetEvent("evo-k9:k9Spawned")
AddEventHandler("evo-k9:k9Spawned", function(entityNetworkId)
    K9NetworkId = entityNetworkId
    K9Entity = NetworkGetEntityFromNetworkId(entityNetworkId)
end)

-- Event handler for when the K9 is despawned.
RegisterNetEvent("evo-k9:k9Despawned")
AddEventHandler("evo-k9:k9Despawned", function()
    DespawnK9()
end)

-- Function to handle K9 search area activation.
K9SearchArea = function(entityNetworkId)
    local k9Entity = NetworkGetEntityFromNetworkId(entityNetworkId)
    if not DoesEntityExist(k9Entity) then
        return
    end

    local minRange = SearchAreaMinRange
    local maxRange = SearchAreaMaxRange
    local adjustRangeActive = true

    while adjustRangeActive do
        Wait(0)
        DrawMarkerRange(entityNetworkId, minRange, {r = 0, g = 255, b = 0})
        DrawMarkerRange(entityNetworkId, maxRange, {r = 255, g = 0, b = 0})

        local text = "[◄ ►] Adjust Range - [E] Confirm | Min: " .. minRange .. " | Max: " .. maxRange
        SendNUIMessage({
            action = "drawtext",
            type = "show",
            content = text
        })

        if IsControlJustPressed(0, 174) then -- Left Arrow
            if minRange > 0 then
                minRange = minRange - 5
            end
        elseif IsControlJustPressed(0, 175) then -- Right Arrow
            if minRange < maxRange then
                minRange = minRange + 5
            end
        elseif IsControlJustPressed(0, 38) then -- E Key
            adjustRangeActive = false
            TriggerServerEvent("evo-k9:searchArea", maxRange, minRange, entityNetworkId, k9Entity)
            SendNUIMessage({
                action = "drawtext",
                type = "hide",
                content = text
            })
        end
    end
end

-- Event handler for returning players in range.
RegisterNetEvent("evo-k9:returnPlayersInRange")
AddEventHandler("evo-k9:returnPlayersInRange", function(players)
    for _, player in ipairs(players) do
        local playerId = player.playerId
        local coords = player.coords

        SearchAreaActive = true

        CustomNotify(_U("found_scent_message"), "success", 4000)

        local ped = NetworkGetEntityFromNetworkId(K9NetworkId)
        local currentCoords = GetEntityCoords(ped)

        ClearPedTasks(ped)
        TaskGoToCoordAnyMeans(ped, coords.x, coords.y, coords.z, 5.0, 0, false, 1, 10.0)

        while true do
            local distance = #(currentCoords - vector3(coords.x, coords.y, coords.z))
            if not (distance > 4) then
                break
            end

            Wait(1000)
            currentCoords = GetEntityCoords(ped)

            if SearchAreaActive then
                break
            end
        end

        if SearchAreaActive then
            break
        end

        Wait(2000)
    end
end)

-- Function to request network control of the K9.
local RequestK9Control = function()
    NetworkRequestControlOfNetworkId(K9NetworkId)

    while true do
        if NetworkHasControlOfNetworkId(K9NetworkId) then
            break
        end

        Wait(500)
        NetworkRequestControlOfNetworkId(K9NetworkId)
    end
end

-- Function to get the closest player within a distance.
local GetClosestPlayerWithinDistance = function(distance)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local closestPlayerId = -1
    local closestDistance = distance or 10.0

    for _, playerId in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(playerId)
        if ped ~= playerPed then
            local pedCoords = GetEntityCoords(ped)
            local dist = #(playerCoords - pedCoords)
            if closestDistance > dist then
                closestDistance = dist
                closestPlayerId = GetPlayerServerId(playerId)
            end
        end
    end

    if -1 ~= closestPlayerId then
        return closestPlayerId
    else
        return false
    end
end

-- Event handler for when a player unloads.
RegisterNetEvent("QBCore:Client:OnPlayerUnload")
AddEventHandler("QBCore:Client:OnPlayerUnload", function()
    DespawnK9()
end)

-- Event handler for receiving all houses.
RegisterNetEvent("evo-k9:client:receiveAllHouses")
AddEventHandler("evo-k9:client:receiveAllHouses", function(houses)
    if not houses then
        customDebug("^3[CLIENT] No houses to spawn")
        return
    end

    if #houses == 0 then
        customDebug("^3[CLIENT] No houses to spawn")
        return
    end

    customDebug(string.format("^2[CLIENT] Received %d houses, spawning client-side...", #houses))

    Citizen.CreateThread(function()
        for _, house in ipairs(houses) do
            local houseId = house.id
            local dogHouse = DogHouseObjects[houseId]

            if not dogHouse then
                local coords = house.coords
                local heading = coords.heading
                local prop = house.prop
                local modelHash = GetHashKey(prop)

                RequestModel(modelHash)
                while not HasModelLoaded(modelHash) do
                    Citizen.Wait(10)
                end

                local object = CreateObject(modelHash, coords.x, coords.y, coords.z - 1.0, false, false, false)
                local attempts = 0
                while not DoesEntityExist(object) and attempts < 50 do
                    Citizen.Wait(10)
                    attempts = attempts + 1
                end

                if DoesEntityExist(object) then
                    SetEntityHeading(object, heading)
                    FreezeEntityPosition(object, true)

                    DogHouseObjects[houseId] = {
                        object = object,
                        coords = coords,
                        heading = heading,
                        dogSpawn = house.dogSpawn,
                        camera = house.camera,
                        jobs = house.jobs or {},
                        minimumgrade = house.minimumgrade or 0,
                        zoneId = setupK9TargetZone(houseId, coords, heading, house.jobs or {}, house.minimumgrade or 0)
                    }

                    customDebug("^2[CLIENT] Spawned house " .. houseId)
                else
                    customDebug("^1[CLIENT ERROR] Failed to spawn house " .. houseId)
                end

                SetModelAsNoLongerNeeded(modelHash)
            end

            Citizen.Wait(50)
        end

        customDebug("^2[CLIENT] All houses spawned successfully!")
    end)
end)

-- Event handler for spawning a global house.
RegisterNetEvent("evo-k9:client:spawnGlobalHouse")
AddEventHandler("evo-k9:client:spawnGlobalHouse", function(house)
    local houseId = house.id
    local dogHouse = DogHouseObjects[houseId]

    if dogHouse then
        customDebug("^3[WARNING] Dog house ID " .. houseId .. " already spawned. Skipping...")
        return
    end

    Citizen.CreateThread(function()
        local coords = house.coords
        local heading = coords.heading
        local prop = house.prop
        local modelHash = GetHashKey(prop)

        RequestModel(modelHash)
        while not HasModelLoaded(modelHash) do
            Citizen.Wait(10)
        end

        local object = CreateObject(modelHash, coords.x, coords.y, coords.z - 1.0, false, false, false)
        local attempts = 0
        while not DoesEntityExist(object) and attempts < 50 do
            Citizen.Wait(10)
            attempts = attempts + 1
        end

        if not DoesEntityExist(object) then
            customDebug("^1[ERROR] Failed to create dog house object for ID: " .. houseId)
            SetModelAsNoLongerNeeded(modelHash)
            return
        end

        SetEntityHeading(object, heading)
        FreezeEntityPosition(object, true)

        customDebug("^2[DEBUG] Dog house " .. houseId .. " loaded successfully")
        Citizen.Wait(100)

        DogHouseObjects[houseId] = {
            object = object,
            coords = coords,
            heading = heading,
            dogSpawn = house.dogSpawn,
            camera = house.camera,
            jobs = house.jobs or {},
            minimumgrade = house.minimumgrade or 0,
            zoneId = setupK9TargetZone(houseId, coords, heading, house.jobs or {}, house.minimumgrade or 0)
        }
        SetModelAsNoLongerNeeded(modelHash)
    end)
end)

-- Event handler for removing a global house.
RegisterNetEvent("evo-k9:client:removeGlobalHouse")
AddEventHandler("evo-k9:client:removeGlobalHouse", function(houseId)
    local dogHouse = DogHouseObjects[houseId]

    if dogHouse then
        if DoesEntityExist(dogHouse.object) then
            DeleteEntity(dogHouse.object)
        end
        RemoveK9TargetZone(dogHouse.zoneId)
        DogHouseObjects[houseId] = nil
        customDebug("^2[DEBUG] Dog house " .. houseId .. " removed successfully")
    else
        customDebug("^3[WARNING] Dog house ID " .. houseId .. " not found. Skipping...")
    end
end)

-- Exported function to get the K9 entity.
exports("getK9Entity", function()
    return K9Entity
end)

-- Exported function to get the K9 network ID.
exports("getK9NetworkId", function()
    return K9NetworkId
end)
-- This script manages dog houses and dog spawning for a FiveM server.
-- It includes features for creating, removing, and managing dog entities,
-- as well as integrating with ox_target or qb-target for interaction.

--[[
  This function removes a dog house from the game.
  It deletes the entity associated with the dog house and removes the target zone.
  @param houseId The ID of the dog house to remove.
--]]
local function RemoveDogHouse(houseId)
  if dogHouses[houseId] then -- Check if the dog house exists in the dogHouses table
    local dogHouseData = dogHouses[houseId]

    -- Delete the entity if it exists
    if DoesEntityExist(dogHouseData.object) then
      DeleteEntity(dogHouseData.object)
    end

    -- Remove the target zone based on the configured target system
    if Config.UseOxTarget then
      exports.ox_target:removeZone("k9_house_" .. houseId)
    elseif Config.UseQBTarget then
      exports["qb-target"].RemoveZone("k9_house_" .. houseId)
    end

    dogHouses[houseId] = nil -- Remove the dog house from the dogHouses table
    customDebug("^1[DEBUG] Removed dog house ID: " .. houseId) -- Debug message
  else
    customDebug("^3[WARNING] Tried to remove non-existent dog house ID: " .. houseId) -- Warning message if the dog house doesn't exist
  end
end

-- Register a net event to clear all dog houses
RegisterNetEvent("evo-k9:client:clearAllHouses", function()
  customDebug("^3[DEBUG] Clearing all dog houses...")

  for houseId, dogHouseData in pairs(DogHouseObjects) do
    if DoesEntityExist(dogHouseData.object) then
      DeleteEntity(dogHouseData.object)
    end
    RemoveK9TargetZone(dogHouseData.zoneId)
    DogHouseObjects[houseId] = nil
  end

  customDebug("^2[DEBUG] All dog houses cleared successfully")
end)

-- Add an event handler for when the resource stops
AddEventHandler("onResourceStop", function(resourceName)
  if resourceName == GetCurrentResourceName() then
    for houseId, dogHouseData in pairs(DogHouseObjects) do
      if DoesEntityExist(dogHouseData.object) then
        DeleteEntity(dogHouseData.object)
      end
      RemoveK9TargetZone(dogHouseData.zoneId)
      DogHouseObjects[houseId] = nil
    end
  end
end)

--[[
  This function toggles the Christmas mode in the UI.
  @param enabled A boolean indicating whether Christmas mode should be enabled.
--]]
local function ToggleChristmasMode(enabled)
  SendNUIMessage({
    action = "toggleChristmasMode",
    enabled = enabled
  })

  customDebug(string.format("[ChristmasMode] UI state -> %s", enabled and "enabled" or "disabled"))
end

-- Function to enable Christmas mode
local function ChristmasMode()
  ToggleChristmasMode(true)
end

-- Add an event handler for when the resource starts
AddEventHandler("onResourceStart", function(resourceName)
  if resourceName == GetCurrentResourceName() then
    if Config.ChristmasMode then
      ChristmasMode()
    else
      ToggleChristmasMode(false)
    end

    -- After a /restart on a player who's already in-game, the player-loaded
    -- event won't fire again — so request the house list manually so target
    -- zones come back without a full server restart.
    Citizen.SetTimeout(1500, function()
      TriggerServerEvent('evo-k9:server:RequestDogHouses')
    end)
  end
end)

--[[
  This function finds the nearest dynamic dog house to the player.
  @return The ID of the nearest dog house and its data, or nil if none are found.
--]]
local function getNearestDynamicDogHouse()
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)

  local nearestHouseId = nil
  local nearestHouseData = nil
  local shortestDistance = math.huge
  local houseCount = 0

  -- Iterate through all dog houses and find the nearest one (regardless of distance)
  for houseId, houseData in pairs(DogHouseObjects) do
    houseCount = houseCount + 1
    if houseData and houseData.coords then
      local houseCoords = vector3(houseData.coords.x, houseData.coords.y, houseData.coords.z)
      local distance = #(playerCoords - houseCoords)

      if shortestDistance > distance then
        nearestHouseId = houseId
        nearestHouseData = houseData
        shortestDistance = distance
      end
    end
  end

  customDebug(string.format("^3[DEBUG] getNearestDynamicDogHouse: %d houses tracked, nearest = %s at %.2fm",
    houseCount, tostring(nearestHouseId), shortestDistance))

  return nearestHouseId, nearestHouseData
end

-- Create a thread to periodically check the dog entity
CreateThread(function()
  while true do
    Wait(10000) -- Wait 10 seconds

    if dogEntityNetId then -- Check if dogEntityNetId is not nil
      if isDogSpawned then -- Check if isDogSpawned is not nil
        local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

        if not DoesEntityExist(dogEntity) then
          customDebug("^1[ERROR] Periodic check: Dog entity lost, cleaning up")
          HandleInvalidDogEntity()
        end
      end
    end
  end
end)

-- Register a net event to open the shop menu
RegisterNetEvent("evo-k9:client:ShopMenu", function()
  SendNUIMessage({
    action = "dogshop",
    christmasMode = Config.ChristmasMode
  })
  SetNuiFocus(true, true)
end)

-- Register a net event to purchase an item
RegisterNetEvent("evo-k9:client:PurchaseItem", function(data)
  local item = data.item
  local price = data.price

  TriggerServerEvent("evo-k9:server:PurchaseItem", item)
end)

-- Register a net event to set the UI position
RegisterNetEvent("evo-k9:client:SetUIPosition", function()
  if dogEntityNetId then
    ExecuteCommand("k9ui")
  end
end)

-- Register a net event to return the dog
RegisterNetEvent("evo-k9:client:ReturnDoggo", function()
  if dogEntityNetId then
    DespawnK9()
    CustomNotify(_U("k9_returned_message"), "success", 4500)
  else
    CustomNotify(_U("cant_return_k9_message"), "error", 4500)
  end
end)

-- Register a net event to purchase a dog
RegisterNetEvent("evo-k9:client:PurchaseDog", function()
  if not dogEntityNetId then
    TriggerServerEvent("evo-k9:server:LoadDogs")
  else
    TriggerEvent("evo-k9:client:ReturnDoggo")
  end
end)

-- Register a net event to load the dogs
RegisterNetEvent("evo-k9:client:LoadDogs", function(dogData)
  local nearestHouseId, nearestHouseData = getNearestDynamicDogHouse()

  if not nearestHouseId then
    customDebug("^1[DEBUG] No nearby dog house found.^7")
    TriggerEvent("evo-k9:client:RemoveCamera")
    SetNuiFocus(false, false)
    return
  end

  local houseCoords = nearestHouseData.coords
  local cameraData = nearestHouseData.camera

  if not cameraData then
    cameraData = {}
  end

  if not cameraData.x then
    customDebug("^1[DEBUG] Camera data incomplete. Please reposition the camera during setup.^7")
    return
  end

  if not cameraData.y then
    customDebug("^1[DEBUG] Camera data incomplete. Please reposition the camera during setup.^7")
    return
  end

  if not cameraData.z then
    customDebug("^1[DEBUG] Camera data incomplete. Please reposition the camera during setup.^7")
    return
  end

  if not cameraData.rotZ then
    customDebug("^1[DEBUG] Camera data incomplete. Please reposition the camera during setup.^7")
    return
  end

  -- Destroy existing camera if it exists
  if camera then
    RenderScriptCams(false, true, 500, true, true)
    DestroyCam(camera, true)
    camera = nil
  end

  customDebug("^3[DEBUG] LoadDogs - Camera Recreation:")
  customDebug("^3[DEBUG] House coords:", houseCoords.x, houseCoords.y, houseCoords.z)
  customDebug("^3[DEBUG] Camera data:", json.encode(cameraData))

  -- Create the camera
  camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)

  SetCamCoord(camera, cameraData.x, cameraData.y, cameraData.z)

  local targetX = cameraData.targetX or houseCoords.x
  local targetY = cameraData.targetY or houseCoords.y
  local targetZ = cameraData.targetZ or houseCoords.z

  PointCamAtCoord(camera, targetX, targetY, targetZ)
  SetCamFov(camera, cameraData.fov or 25.0)
  SetCamActive(camera, true)
  RenderScriptCams(true, false, 1500, true, false)

  customDebug("^2[DEBUG] Camera recreated at position:", GetCamCoord(camera))
  customDebug("^2[DEBUG] Camera pointing at:", targetX, targetY, targetZ)

  -- Delete existing entities if they exist
  if previewDog then
    DeleteEntity(previewDog)
    previewDog = nil
  end

  if previewDog2 then
    DeleteEntity(previewDog2)
    previewDog2 = nil
  end

  -- Create the dog selection menu
  local dogs = {}
  dogs[1] = {
    title = "\240\159\144\186 | Your Dogs",
    description = "Select a dog to spawn or create a new one",
    header = true
  }

  local dogList = {}
  if dogData then
    for _, dog in pairs(dogData) do
      table.insert(dogList, {
      name = dog.name,
      dogid = dog.dogid,
      health = dog.health,
      hunger = dog.hunger,
      thirst = dog.thirst,
      rep = dog.rep,
      model = dog.model,
      colour = dog.colour,
      vest = dog.vest,
      stamina = dog.stamina,
      smell = dog.smell,
      attack = dog.attack,
      vestname = dog.vestname,
      outfit = dog.outfit
    })
    end
  end

  SendNUIMessage({
    action = "dogselect",
    dogs = dogList,
    job = playerJob,
    christmasMode = Config.ChristmasMode
  })
  SetNuiFocus(true, true)
end)

--[[
  This function destroys the camera used for dog selection.
--]]
local function DestroyDogSelectionCamera()
  if camera then
    RenderScriptCams(false, true, 500, true, true)
    DestroyCam(camera, true)
    camera = nil
  end
end
-- Function to clear the K9 camera
clearK9Camera = function()
  -- Dummy function, does nothing
end

-- Handler for RemoveCamera event (previously a dead event with no handler)
AddEventHandler("evo-k9:client:RemoveCamera", function()
  if previewDogEntity then
    DeleteEntity(previewDogEntity)
    previewDogEntity = nil
  end
  if camera then
    RenderScriptCams(false, false, 1500, true, false)
    DestroyCam(camera, false)
    camera = nil
  end
end)

-- Function to open the K9 shop menu
-- Function to open the K9 shop menu
OpenShopMenu = function(menuType)
  local action = menuType or "dogstore"
  print("^2[DEBUG] Opening K9 Menu: " .. tostring(action))
  
  SendNUIMessage({
    action = action,
    shopItems = Config.Shop.Items,
    sign = Config.CurrencySign or "$",
    christmasMode = Config.ChristmasMode
  })
  SetNuiFocus(true, true)
end

-- Event to open the shop menu
RegisterNetEvent("evo-k9:client:OpenShopMenu", function(menuType)
  print("^2[DEBUG] Event evo-k9:client:OpenShopMenu received with type: " .. tostring(menuType))
  OpenShopMenu(menuType)
end)

-- NUI callback to open the store
RegisterNUICallback("openstore", function(data, cb)
  OpenShopMenu()
  cb("ok")
end)

-- NUI callback for purchasing items
RegisterNUICallback("purchase", function(data, cb)
  local type = data.type
  local basket = data.basket
  local total = data.total

  TriggerServerEvent("evo-k9:server:PurchaseItems", type, basket, total)

  TriggerEvent("evo-k9:client:RemoveCamera")
  SetNuiFocus(false, false)
  cb("ok")
end)

RegisterNUICallback("closeuiMenu", function(data, cb)
  SetNuiFocus(false, false)
  TriggerEvent("evo-k9:client:RemoveCamera")
  cb("ok")
end)

RegisterNUICallback("closeui", function(data, cb)
  SetNuiFocus(false, false)
  TriggerEvent("evo-k9:client:RemoveCamera")
  cb("ok")
end)

RegisterNUICallback("closeshop", function(data, cb)
  SetNuiFocus(false, false)
  TriggerEvent("evo-k9:client:RemoveCamera")
  cb("ok")
end)

-- NUI callback for creating a dog preview
RegisterNUICallback("createdogprew", function(data, cb)
  local breed = data.breed
  local texture = data.texture
  local modelName = "unknown"

  if breed == 1 then
    modelName = "evok9_shepherd"
  elseif breed == 2 then
    modelName = "evok9_pitbull"
  elseif breed == 3 then
    modelName = "evok9_doberman"
  elseif breed == 4 then
    modelName = "a_c_rottweiler"
  elseif breed == 5 then
    modelName = "a_c_husky"
  elseif breed == 6 then
    modelName = "a_c_retriever"
  end

  TriggerEvent("evo-k9:client:CreatingPreviewDog", modelName, texture)
  cb("ok")
end)

-- NUI callback for deleting a dog
RegisterNUICallback("deletedog", function(data, cb)
  local dogData = data.dog
  local dogId = data.dog.dogid

  if dogData then
    SetNuiFocus(false, false)
    TriggerServerEvent("evo-k9:server:RemoveDog", dogId)
    TriggerEvent("evo-k9:client:RemoveCamera")
    Wait(600)
    TriggerServerEvent("evo-k9:server:LoadDogs")
  end

  cb("ok")
end)

-- NUI callback for previewing a dog
RegisterNUICallback("previewDog", function(data, cb)
  local dogData = data.dog

  if dogData then
    TriggerEvent("evo-k9:client:PreviewDog", dogData)
  end

  cb("ok")
end)

-- NUI callback for creating a new dog
RegisterNUICallback("createnewdog", function(data, cb)
  local name = data.name
  local breed = data.breed
  local texture = data.texture
  local modelName = "unknown"

  if breed == 1 then
    modelName = "evok9_shepherd"
  elseif breed == 2 then
    modelName = "evok9_pitbull"
  elseif breed == 3 then
    modelName = "evok9_doberman"
  elseif breed == 4 then
    modelName = "a_c_rottweiler"
  elseif breed == 5 then
    modelName = "a_c_husky"
  elseif breed == 6 then
    modelName = "a_c_retriever"
  end

  SetNuiFocus(false, false)

  TriggerEvent("evo-k9:client:RemoveCamera")

  TriggerServerEvent("evo-k9:server:CreateDog", name, modelName, texture, currentDogOutfit)
  Wait(300)
  TriggerServerEvent("evo-k9:server:LoadDogs")
  
  TriggerEvent("evo-k9:client:RemoveCamera")
  cb("ok")
end)

-- Function to get the nearest dog house
local function getNearestDogHouse()
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local nearestDogHouseIndex = -1
  local nearestDistance = -1

  for houseId, dogHouse in pairs(DogHouseObjects) do
    -- Check if dogHouse has coords directly or nested
    local dogHouseCoords = nil
    if dogHouse.coords then
        dogHouseCoords = vector3(dogHouse.coords.x, dogHouse.coords.y, dogHouse.coords.z)
    elseif dogHouse.Coords then
        dogHouseCoords = dogHouse.Coords
    end

    if dogHouseCoords then
        local distance = #(playerCoords - dogHouseCoords)

        if nearestDistance == -1 or nearestDistance > distance then
          nearestDogHouseIndex = houseId
          nearestDistance = distance
        end
    end
  end

  local nearestDogHouseData = nil
  if nearestDogHouseIndex ~= -1 then
      nearestDogHouseData = DogHouseObjects[nearestDogHouseIndex]
  end

  return nearestDogHouseIndex, nearestDogHouseData
end

-- NUI callback for spawning a selected dog
local function spawnSelectedDog(data, cb)
  local dogData = data.dog

  if previewCameraEntity then
    DeleteEntity(previewCameraEntity)
    previewCameraEntity = nil
  end

  if previewDogEntity then
    DeleteEntity(previewDogEntity)
    previewDogEntity = nil
  end

  TriggerEvent("evo-k9:client:SpawnDog", dogData)

  if camera then
    DestroyCam(camera, false)
    RenderScriptCams(false, false, 1500, true, false)
    camera = nil
  end

  SetNuiFocus(false, false)
  cb("ok")
end

RegisterNUICallback("spawnseldog", spawnSelectedDog)

-- NUI callback for saving a dog's outfit
RegisterNUICallback("saveoutfitdog", function(data, cb)
  local dogData = data.dog
  TriggerEvent("evo-k9:client:SaveDogData", dogData)
  SetNuiFocus(false, false)
  TriggerEvent("evo-k9:client:RemoveCamera")
  cb("ok")
end)

-- Event for creating a dog preview
RegisterNetEvent("evo-k9:client:CreatingPreviewDog", function(modelName, texture)
  -- Clean up existing camera and preview entities
  if camera then
    RenderScriptCams(false, true, 500, true, true)
    DestroyCam(camera, true)
    camera = nil
  end

  if previewCameraEntity then
    DeleteEntity(previewCameraEntity)
    previewCameraEntity = nil
  end

  if previewDogEntity then
    DeleteEntity(previewDogEntity)
    previewDogEntity = nil
  end

  -- Get player position and heading
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local playerHeading = GetEntityHeading(playerPed)
  
  -- Calculate position in front of player (Reduced distance to prevent wall clipping)
  local forwardVector = GetEntityForwardVector(playerPed)
  local spawnX = playerCoords.x + (forwardVector.x * 1.3)
  local spawnY = playerCoords.y + (forwardVector.y * 1.3)
  
  -- Try to find ground Z at the dog's position to prevent spawning underground/air
  -- Start checking from slightly above player to avoid hitting ceilings
  local foundGround, groundZ = GetGroundZFor_3dCoord(spawnX, spawnY, playerCoords.z + 1.0, 0)
  
  local spawnZ = playerCoords.z
  
  if foundGround then
      -- If the found ground is too far from player (e.g. > 2m up or down), it might be a roof or tunnel
      local diff = math.abs(groundZ - playerCoords.z)
      if diff < 2.0 then
          spawnZ = groundZ
          print("^3[DEBUG] Valid ground Z found:", groundZ)
      else
          print("^3[DEBUG] Ground Z found but too far (" .. diff .. "m), using player Z")
      end
  else
    print("^3[DEBUG] Ground Z NOT found, using player Z")
  end

  local modelHash = GetHashKey(modelName)
  print("^3[DEBUG] Model hash:", modelHash)

  RequestModel(modelHash)
  local timeout = 0
  while not HasModelLoaded(modelHash) and timeout < 10000 do
    Wait(10)
    timeout = timeout + 10
  end

  if not HasModelLoaded(modelHash) then
    print("^1[ERROR] Failed to load dog model (timeout):", modelName)
    return
  end
  
  print("^2[DEBUG] Model loaded successfully")

  -- Create preview dog facing the player
  previewDogEntity = CreatePed(6, modelHash, spawnX, spawnY, spawnZ, playerHeading + 180.0, false, true)
  
  if not DoesEntityExist(previewDogEntity) then
    print("^1[ERROR] Failed to create preview dog entity")
    return
  end
  
  print("^2[DEBUG] Preview dog created, entity:", previewDogEntity)

  SetPedDefaultComponentVariation(previewDogEntity)
  -- The custom K9 ped models ship empty placeholder meshes at drawable 0
  -- for every body slot (uppr/jbib/feet/etc.) so the default variation
  -- leaves the dog completely invisible. Force visible drawables here.
  SetPedComponentVariation(previewDogEntity, 1, 1, 0, 0)   -- berd (body fur)
  SetPedComponentVariation(previewDogEntity, 3, 1, 0, 0)   -- uppr (body)
  SetPedComponentVariation(previewDogEntity, 6, 1, 0, 0)   -- feet
  SetPedComponentVariation(previewDogEntity, 7, 1, 0, 0)   -- teef
  SetPedComponentVariation(previewDogEntity, 8, 1, 0, 0)   -- accs
  SetPedComponentVariation(previewDogEntity, 11, 1, 0, 0)  -- jbib
  -- Diagnostics: print current drawable for each slot
  local slotNames = { "head", "mask/berd", "", "uppr", "", "", "feet", "teef", "accs", "", "", "jbib" }
  for slot = 0, 11 do
    local drawable = GetPedDrawableVariation(previewDogEntity, slot)
    local numVariations = GetNumberOfPedDrawableVariations(previewDogEntity, slot)
    if numVariations > 0 then
      print(("^3[DIAG] Slot %d (%s): drawable=%d, available=%d"):format(slot, slotNames[slot + 1] or "?", drawable, numVariations))
    end
  end

  SetEntityInvincible(previewDogEntity, true)
  FreezeEntityPosition(previewDogEntity, true)
  SetBlockingOfNonTemporaryEvents(previewDogEntity, true)
  SetPedComponentVariation(previewDogEntity, 0, 0, texture, 0)

  print("^2[DEBUG] Dog configured, creating camera...")

  -- Create camera relative to the dog position
  camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
  
  -- Camera position: Offset to the RIGHT to view dog from side/front without player blocking
  -- Calculate true Right vector: (y, -x)
  local rightVector = vector3(forwardVector.y, -forwardVector.x, 0)
  
  -- Position: 0.8m to the RIGHT of player, and 0.5m FORWARD (in front of player line)
  -- This ensures camera is "past" the player body
  local camX = playerCoords.x + (forwardVector.x * 0.5) + (rightVector.x * 0.8)
  local camY = playerCoords.y + (forwardVector.y * 0.5) + (rightVector.y * 0.8)
  local camZ = spawnZ + 0.6 -- Camera at dog's body height
  
  SetCamCoord(camera, camX, camY, camZ)
  PointCamAtCoord(camera, spawnX, spawnY, spawnZ + 0.5) -- Look straight at dog's body/neck
  SetCamFov(camera, 50.0) -- Standard FOV
  SetCamActive(camera, true)
  RenderScriptCams(true, false, 1500, true, false)
  
  SetModelAsNoLongerNeeded(modelHash)

  print("^2[DEBUG] Camera created at position:", camX, camY, camZ)
  print("^2[DEBUG] Camera pointing at dog:", spawnX, spawnY, spawnZ + 0.5)
  print("^2[DEBUG] Preview dog setup complete!")
end)

-- Event for previewing a dog
RegisterNetEvent("evo-k9:client:PreviewDog", function(dogData)
  local nearestDogHouseIndex, dogHouseData = getNearestDogHouse()

  if not nearestDogHouseIndex or not dogHouseData then
    print("^1[DEBUG] No nearby dynamic dog house found for preview.^7")
    return
  end

  local dogSpawn = dogHouseData.dogSpawn
  if not dogSpawn then
    dogSpawn = {}
  end

  local heading = dogSpawn.heading
  if not heading then
    heading = 0.0
  end

  local cameraData = dogHouseData.camera
  if not cameraData then
    cameraData = {}
  end

  local spawnX = dogSpawn.x
  if not spawnX then
    spawnX = 0.0
  end

  local spawnY = dogSpawn.y
  if not spawnY then
    spawnY = 0.0
  end

  local spawnZ = dogSpawn.z
  if not spawnZ then
    spawnZ = 0.0
  end

  print("Dog spawn coordinates: ", spawnX, spawnY, spawnZ)

  local cameraX = cameraData.x or spawnX - 4.0
  local cameraY = cameraData.y or spawnY - 4.0
  local cameraZ = cameraData.z or spawnZ + 1.0
  local cameraRotZ = cameraData.rotZ or heading
  local cameraFov = cameraData.fov or 25.0

  if camera then
    RenderScriptCams(false, true, 500, true, true)
    DestroyCam(camera, true)
    camera = nil
  end

  if previewCameraEntity then
    DeleteEntity(previewCameraEntity)
    previewCameraEntity = nil
  end

  if previewDogEntity then
    DeleteEntity(previewDogEntity)
    previewDogEntity = nil
  end

  RequestModel(dogData.model)
  while not HasModelLoaded(dogData.model) do
    Wait(1)
  end

  previewDogEntity = CreatePed(6, dogData.model, spawnX, spawnY, spawnZ - 1.0, heading, false, true)
  SetPedDefaultComponentVariation(previewDogEntity)
  -- Force visible body drawables (variation 0 is an empty placeholder).
  SetPedComponentVariation(previewDogEntity, 1, 1, 0, 0)   -- berd (body fur)
  SetPedComponentVariation(previewDogEntity, 3, 1, 0, 0)   -- uppr (body)
  SetPedComponentVariation(previewDogEntity, 6, 1, 0, 0)   -- feet
  SetPedComponentVariation(previewDogEntity, 7, 1, 0, 0)   -- teef
  SetPedComponentVariation(previewDogEntity, 8, 1, 0, 0)   -- accs
  SetPedComponentVariation(previewDogEntity, 11, 1, 0, 0)  -- jbib
  SetEntityInvincible(previewDogEntity, true)
  FreezeEntityPosition(previewDogEntity, true)
  SetBlockingOfNonTemporaryEvents(previewDogEntity, true)
  SetPedComponentVariation(previewDogEntity, 0, 0, dogData.texture or 0, 0)

  camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
  SetCamCoord(camera, cameraX, cameraY, cameraZ)

  local targetX = dogHouseData.coords.x
  local targetY = dogHouseData.coords.y
  local targetZ = dogHouseData.coords.z

  PointCamAtCoord(camera, targetX, targetY, targetZ)
  SetCamFov(camera, cameraFov)
  SetCamActive(camera, true)
  RenderScriptCams(true, false, 1500, true, false)
end)
-- This script manages dog spawning, customization, and camera control in a FiveM environment.

local cameraEntity = nil -- Camera entity for dog preview
local dogEntity = nil -- Dog entity for preview
local lastDogEntity = nil -- Last dog entity reference
local flashlightData = nil -- Flashlight/teeth light data

-- Function to create a camera preview of the dog
local function createDogPreviewCamera(dogData, houseData, cameraSettings)

  local cameraX = cameraSettings.cameraX
  local cameraY = cameraSettings.cameraY
  local cameraZ = cameraSettings.cameraZ
  local cameraFOV = cameraSettings.cameraFOV

  -- Destroy existing camera if it exists
  if cameraEntity then
    DestroyCam(cameraEntity, true)
    RenderScriptCams(false, true, 500, true, true)
    cameraEntity = nil
  end

  customDebug("^3[DEBUG] PreviewDog - Camera Recreation:")
  customDebug("^3[DEBUG] House coords:", houseData.coords.x, houseData.coords.y, houseData.coords.z)
  customDebug("^3[DEBUG] Camera position will be:", cameraX, cameraY, cameraZ)
  customDebug("^3[DEBUG] Camera FOV:", cameraFOV)

  -- Create the camera
  cameraEntity = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)

  -- Set camera position
  SetCamCoord(cameraEntity, cameraX, cameraY, cameraZ)

  -- Determine target coordinates, using defaults if not provided
  local targetX = cameraSettings.targetX
  if not targetX then
    targetX = houseData.coords.x
  end

  local targetY = cameraSettings.targetY
  if not targetY then
    targetY = houseData.coords.y
  end

  local targetZ = cameraSettings.targetZ
  if not targetZ then
    targetZ = houseData.coords.z
  end

  -- Point the camera at the target
  PointCamAtCoord(cameraEntity, targetX, targetY, targetZ)

  -- Set the camera FOV
  SetCamFov(cameraEntity, cameraFOV)

  -- Activate the camera
  SetCamActive(cameraEntity, true)

  -- Render the camera
  RenderScriptCams(true, true, 0, true, true)

  -- Debug output for camera position and target
  local camX, camY, camZ = GetCamCoord(cameraEntity)
  customDebug("^2[DEBUG] Camera recreated at position:", camX, camY, camZ)
  customDebug("^2[DEBUG] Camera pointing at:", targetX, targetY, targetZ)

  -- Delete existing entities
  if dogEntity then
    DeleteEntity(dogEntity)
    dogEntity = nil
  end

  if lastDogEntity then
    DeleteEntity(lastDogEntity)
    lastDogEntity = nil
  end

  -- Request the model
  RequestModel(dogData.model)
  while true do
    if HasModelLoaded(dogData.model) then
      break
    end
    Wait(1)
  end

  -- Create the ped
  dogEntity = CreatePed(
    6,
    dogData.model,
    cameraSettings.pedX,
    cameraSettings.pedY,
    cameraSettings.pedZ - 1.0,
    cameraSettings.pedHeading,
    false,
    true
  )
  dogEntity = dogEntity
  -- Set entity properties
  SetPedDefaultComponentVariation(dogEntity)
  SetEntityInvincible(dogEntity, true)
  FreezeEntityPosition(dogEntity, true)
  SetBlockingOfNonTemporaryEvents(dogEntity, true)

  -- Apply outfit if defined
  if dogData.outfit then
    if type(dogData.outfit) == "table" then
      local components = {}
      local headComponent = {}
      headComponent.slot = 0
      headComponent.componentId = dogData.outfit.head and dogData.outfit.head.component or nil
      headComponent.color = dogData.outfit.head and dogData.outfit.head.color or nil

      local maskComponent = {}
      maskComponent.slot = 1
      maskComponent.componentId = dogData.outfit.mask and dogData.outfit.mask.component or nil
      maskComponent.color = dogData.outfit.mask and dogData.outfit.mask.color or nil

      local armsComponent = {}
      armsComponent.slot = 3
      armsComponent.componentId = dogData.outfit.arms and dogData.outfit.arms.component or nil
      armsComponent.color = dogData.outfit.arms and dogData.outfit.arms.color or nil

      local neckComponent = {}
      neckComponent.slot = 7
      neckComponent.componentId = dogData.outfit.neck and dogData.outfit.neck.component or nil
      neckComponent.color = dogData.outfit.neck and dogData.outfit.neck.color or nil

      local accessoriesComponent = {}
      accessoriesComponent.slot = 8
      accessoriesComponent.componentId = dogData.outfit.accessories and dogData.outfit.accessories.component or nil
      accessoriesComponent.color = dogData.outfit.accessories and dogData.outfit.accessories.color or nil

      local feetComponent = {}
      local christmasShoesEnabled = Config.ChristmasShoes
      local feetSlot = 6
      if christmasShoesEnabled and Config.ChristmasShoes.component then
        feetSlot = Config.ChristmasShoes.component
      end
      feetComponent.slot = feetSlot
      feetComponent.componentId = dogData.outfit.feet and dogData.outfit.feet.component or nil
      feetComponent.color = dogData.outfit.feet and dogData.outfit.feet.color or nil

      local jbibComponent = {}
      jbibComponent.slot = 11
      jbibComponent.componentId = dogData.outfit.jbib and dogData.outfit.jbib.component or nil
      jbibComponent.color = dogData.outfit.jbib and dogData.outfit.jbib.color or nil

      components[1] = headComponent
      components[2] = maskComponent
      components[3] = armsComponent
      components[4] = neckComponent
      components[5] = accessoriesComponent
      components[6] = feetComponent
      components[7] = jbibComponent

      for _, component in pairs(components) do
        if component.componentId then
          if component.color then
            SetPedComponentVariation(dogEntity, component.slot, component.componentId, component.color, 0)
          end
        end
      end
    end
  end

  -- The custom K9 models ship empty placeholder meshes at drawable 0
  -- for every body slot (uppr/jbib/feet/etc.), so if the outfit (or
  -- default variation) left any of these slots invisible, force a
  -- visible drawable now.
  local k9BodySlots = { 1, 3, 6, 7, 8, 11 }
  for _, slotId in ipairs(k9BodySlots) do
    if GetPedDrawableVariation(dogEntity, slotId) == 0 then
      SetPedComponentVariation(dogEntity, slotId, 1, 0, 0)
    end
  end
end

-- Register NUI callback for updating dog rotation
RegisterNUICallback(
  "updateDogRotation",
  function(data, cb)
    local rotationChange = data.rotationChange
    TriggerEvent("evo-k9:client:UpdateDogRotation", rotationChange)
    cb("ok")
  end
)

-- Register net event for updating dog rotation
RegisterNetEvent("evo-k9:client:UpdateDogRotation")
AddEventHandler(
  "evo-k9:client:UpdateDogRotation",
  function(rotationChange)
    if dogEntity then
      local currentHeading = GetEntityHeading(dogEntity)
      local newHeading = currentHeading + rotationChange
      if newHeading >= 360 then
        newHeading = newHeading - 360
      elseif newHeading < 0 then
        newHeading = newHeading + 360
      end
      SetEntityHeading(dogEntity, newHeading)
    end
  end
)

-- Dog configuration (from original code)
local dogModels = Config.Dogs.models
local dogColors = Config.Dogs.colours
local dogVest = Config.Dogs.vest
local dogVestName = Config.Dogs.vestname

-- Register net event for spawning a dog
RegisterNetEvent("evo-k9:client:SpawnDog")
AddEventHandler(
  "evo-k9:client:SpawnDog",
  function(data)
    TriggerServerEvent("evo-k9:SERVER:SPAWN_K9", data.dogid)

    -- Destroy existing camera if it exists
    if cameraEntity then
      DestroyCam(cameraEntity, false)
      RenderScriptCams(false, false, 0, true, true)
      cameraEntity = nil
    end
  end
)

-- Function to make one entity face another
local function makeEntityFaceEntity(entity1, entity2)
  local entity1Coords = GetEntityCoords(entity1, true)
  local entity2Coords = GetEntityCoords(entity2, true)

  local xDiff = entity2Coords.x - entity1Coords.x
  local yDiff = entity2Coords.y - entity1Coords.y

  local heading = GetHeadingFromVector_2d(xDiff, yDiff)
  SetEntityHeading(entity1, heading)
end

-- Register net event for reviving a dog
RegisterNetEvent("evo-k9:revivedog")
AddEventHandler(
  "evo-k9:revivedog",
  function()
    local dog = NetworkGetEntityFromNetworkId(dogNetworkId)
    if dog then
      SetEntityHealth(dog, 200)
      -- dogStats.health = 200 -- This line seems to reference a global variable, consider if it's needed
      ExecuteCommand("refreshk9")
    end
  end
)

-- Register net event for toggling dog flashlight
RegisterNetEvent("evo-k9:client:TEETH")
AddEventHandler(
  "evo-k9:client:TEETH",
  function()
    local dog = NetworkGetEntityFromNetworkId(dogNetworkId)
    if not dog then
      CustomNotify(_U("dog_not_found_error"), "error", 2000)
      return
    end

    if not DoesEntityExist(dog) then
      CustomNotify(_U("dog_not_found_error"), "error", 2000)
      return
    end

    local componentId = 7
    local drawableId = GetPedDrawableVariation(dog, componentId)
    local textureId = GetPedTextureVariation(dog, componentId)

    local playerPed = PlayerPedId()

    makeEntityFaceEntity(playerPed, dog)
    makeEntityFaceEntity(dog, playerPed)

    RequestAnimDict("mini@cpr@char_a@cpr_str")
    while true do
      if HasAnimDictLoaded("mini@cpr@char_a@cpr_str") then
        break
      end
      Wait(50)
    end

    TaskPlayAnim(
      playerPed,
      "mini@cpr@char_a@cpr_str",
      "cpr_pumpchest",
      8.0,
      -8.0,
      1200,
      49,
      0,
      false,
      false,
      false
    )
    Wait(1200)
    ClearPedTasks(playerPed)

    if flashlightData == nil then
      flashlightData = {}
      flashlightData.drawable = drawableId
      flashlightData.texture = textureId

      SetPedComponentVariation(dog, componentId, 4, 0, 0)
      CustomNotify(_U("k9_flashlight_mounted"), "success", 2000)
    else
      SetPedComponentVariation(dog, componentId, flashlightData.drawable or 0, flashlightData.texture or 0, 0)
      flashlightData = nil
      CustomNotify(_U("k9_flashlight_removed"), "inform", 2000)
    end
  end
)

-- Function to get Christmas shoe configuration
local function getChristmasShoeConfig()
  local config = Config.ChristmasShoes
  if not config then
    config = {}
  end

  local shoeData = {}
  shoeData.component = config.component or 6
  shoeData.drawable = config.drawable or 1
  shoeData.texture = config.texture or 0
  shoeData.palette = config.palette or 0

  return shoeData
end

-- Function to set ped component variation
local function setPedComponentVariationSafe(ped, componentId, drawableId, textureId, paletteId)
  if DoesEntityExist(ped) then
    if IsPedModel(ped, GetEntityModel(ped)) then
      SetPedComponentVariation(ped, componentId, drawableId, textureId, paletteId)
    end
  end
end
-- Function to handle healing or reviving a pet
local function request_healing_process(dogNetworkId, actionType)
  local hasItem = Compat_HasItem
  local requiredItem = "k9revivekit"
  hasItem = hasItem(requiredItem)

  if not hasItem then
    local notify = CustomNotify
    local message = _U("no_required_item_message")
    local notificationType = "error"
    local duration = 5000
    notify(message, notificationType, duration)
    return
  end

  local playerPed = PlayerPedId()
  local reviveTime = Config.Time.revive
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)

  if "Heal" == actionType then
    local multiplier = math.floor(1)
    reviveTime = reviveTime * multiplier
    makeEntityFaceEntity(dogEntity, playerPed)
  elseif "Revive" == actionType then
    local multiplier = math.floor(1)
    reviveTime = reviveTime * multiplier
  end

  makeEntityFaceEntity(playerPed, dogEntity)

  local animDict = "mini@cpr@char_a@cpr_str"
  RequestAnimDict(animDict)

  while true do
    if HasAnimDictLoaded(animDict) then
      break
    end
    Wait(100)
  end

  local animName = "cpr_pumpchest"
  local animFlag = 49
  TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, reviveTime * 1000, animFlag, 0, false, false, false)

  TriggerServerEvent("evo-k9:server:revivePet", dogData.dogid, actionType)

  isHealing = false
  ClearPedTasks(playerPed)
end

-- Event handler for setting dog attributes
RegisterNetEvent("evo-k9:setatributes", function()
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
  local attackAttribute = exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "get", "attack")
  local staminaAttribute = exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "get", "stamina")

  if not DoesEntityExist(dogEntity) then
    return
  end

  if attackAttribute >= 90 then
    SetPedArmour(dogEntity, 100)
  elseif attackAttribute >= 80 then
    SetPedArmour(dogEntity, 75)
  elseif attackAttribute >= 60 then
    SetPedArmour(dogEntity, 50)
  elseif attackAttribute >= 40 then
    SetPedArmour(dogEntity, 25)
  else
    SetPedArmour(dogEntity, 10)
  end

  if staminaAttribute >= 90 then
    SetPedMoveRateOverride(dogEntity, 2.5)
    SetPedMoveRateOverride(dogEntity, 2.5)
  elseif staminaAttribute >= 80 then
    SetPedMoveRateOverride(dogEntity, 2.0)
    SetPedMoveRateOverride(dogEntity, 2.0)
  elseif staminaAttribute >= 60 then
    SetPedMoveRateOverride(dogEntity, 1.75)
    SetPedMoveRateOverride(dogEntity, 1.75)
  elseif staminaAttribute >= 40 then
    SetPedMoveRateOverride(dogEntity, 1.5)
    SetPedMoveRateOverride(dogEntity, 1.5)
  else
    SetPedMoveRateOverride(dogEntity, 1.25)
    SetPedMoveRateOverride(dogEntity, 1.25)
  end
end)

-- Event handler for saving dog data
RegisterNetEvent("evo-k9:client:SaveDogData", function(dogData)
  local playerData = Compat_GetPlayerData()
  local citizenId = playerData.citizenid
  TriggerServerEvent("evo-k9:SERVER:SaveDogData", citizenId, dogData.dogid, dogData.outfit)
end)

-- Function to set dog outfit
local dogOutfit = {}
function SetDogOutfit(componentId, textureId)
  if not dogData then
    dogData = {}
  end

  if not dogData.outfit then
    dogData.outfit = {}
  end

  local feetOutfit = {}
  feetOutfit.component = componentId or 0
  feetOutfit.color = textureId or 0
  dogData.outfit.feet = feetOutfit

  if dogOutfit then
    if not dogOutfit.outfit then
      dogOutfit.outfit = {}
    end

    local feetOutfit = {}
    feetOutfit.component = componentId or 0
    feetOutfit.color = textureId or 0
    dogOutfit.outfit.feet = feetOutfit
  end

  if dogData.dogid then
    SaveDogData(dogData.dogid)
  end
end

-- Function to play leash attach animation
local function PlayLeashAnimation()
  if type(PlayLeashAttachAnimation) == "function" then
    PlayLeashAttachAnimation()
  else
    local playerPed = PlayerPedId()
    local animDict = "amb@medic@standing@tendtodead@base"
    RequestAnimDict(animDict)

    while true do
      if HasAnimDictLoaded(animDict) then
        break
      end
      Citizen.Wait(0)
    end

    TaskPlayAnim(playerPed, animDict, "base", 8.0, -8.0, 1500, 48, 0, false, false, false)
    Citizen.Wait(1500)
    ClearPedTasks(playerPed)
  end
end

-- Function to validate dog entity
local function ValidateDogEntity(dogEntity, maxDistance)
  if not dogEntity then
    local notify = CustomNotify
    local message = _U("dog_not_found_error")
    local notificationType = "error"
    local duration = 2000
    notify(message, notificationType, duration)
    return false
  end

  if not DoesEntityExist(dogEntity) then
    local notify = CustomNotify
    local message = _U("dog_not_found_error")
    local notificationType = "error"
    local duration = 2000
    notify(message, notificationType, duration)
    return false
  end

  if IsPedRagdoll(dogEntity) then
    local notify = CustomNotify
    local message = _U("dog_not_found_error")
    local notificationType = "error"
    local duration = 2000
    notify(message, notificationType, duration)
    return false
  end

  if IsEntityDead(dogEntity) then
    local notify = CustomNotify
    local message = _U("dog_not_found_error")
    local notificationType = "error"
    local duration = 2000
    notify(message, notificationType, duration)
    return false
  end

  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local dogCoords = GetEntityCoords(dogEntity)
  local distance = GetDistanceBetweenCoords(playerCoords.x, playerCoords.y, playerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z, true)

  if maxDistance < distance then
    local notify = CustomNotify
    local message = _U("glow_stick_closer_message")
    local notificationType = "error"
    local duration = 2000
    notify(message, notificationType, duration)
    return false
  end

  return true
end

-- Event handler for toggling Christmas shoes
RegisterNetEvent("evo-k9:client:toggleChristmasShoes", function()
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
  local outfitData = GetDogOutfit()
  local maxDistance = 3.0

  if not outfitData then
    return
  end

  if not outfitData.component then
    return
  end

  if not ValidateDogEntity(dogEntity, maxDistance) then
    return
  end

  PlayLeashAnimation()

  if not ValidateDogEntity(dogEntity, maxDistance) then
    return
  end

  if christmasShoesEquipped then
    local christmasShoes = savedChristmasShoes

    if not christmasShoes then
      christmasShoes = {}
      christmasShoes.drawable = 0
      christmasShoes.texture = 0
      christmasShoes.palette = 0
    end

    SetPedComponentVariation(dogEntity, outfitData.component, christmasShoes.drawable or 0, christmasShoes.texture or 0, christmasShoes.palette or 0)
    christmasShoesEquipped = false
    savedChristmasShoes = nil
    SetDogOutfit(christmasShoes.drawable or 0, christmasShoes.texture or 0)

    local notify = CustomNotify
    local message = _U("k9_christmas_shoes_removed")
    local notificationType = "inform"
    local duration = 2000
    notify(message, notificationType, duration)
    return
  end

  local christmasShoes = {}
  christmasShoes.drawable = GetPedDrawableVariation(dogEntity, outfitData.component)
  christmasShoes.texture = GetPedTextureVariation(dogEntity, outfitData.component)
  christmasShoes.palette = GetPedPaletteVariation and GetPedPaletteVariation(dogEntity, outfitData.component) or 0

  savedChristmasShoes = christmasShoes
  SetPedComponentVariation(dogEntity, outfitData.component, outfitData.drawable, outfitData.texture, outfitData.palette or 0)
  christmasShoesEquipped = true
  SetDogOutfit(outfitData.drawable, outfitData.texture)

  local notify = CustomNotify
  local message = _U("k9_christmas_shoes_equipped")
  local notificationType = "success"
  local duration = 2000
  notify(message, notificationType, duration)
end)

-- Event handler for spawning a K9
-- Server sends: (model, name, dogId, outfit)
-- Self-contained safe spawn that doesn't depend on the buggy SpawnDog() function
-- which references several non-existent natives.
RegisterNetEvent("evo-k9:CLIENT:SPAWN_K9", function(modelHash, dogName, dogId, outfit)
  if not IsDogSpawnValid() then
    CustomNotify("Dog spawn already in progress", "error", 3000)
    return
  end

  isDogSpawning = true
  customDebug("^2[INFO] Starting dog spawn process for " .. tostring(dogName) .. " (" .. tostring(modelHash) .. ")")
  ValidateAndCleanupExistingDog()

  -- Accept either a string model name or a hash number
  local modelHashNum = (type(modelHash) == "number") and modelHash or GetHashKey(modelHash)

  -- Determine spawn point: prefer the dog house dogSpawn position, fallback to player
  local nearestId, nearestData = getNearestDynamicDogHouse()
  local spawnX, spawnY, spawnZ, spawnHeading
  if nearestData and nearestData.dogSpawn then
    spawnX = nearestData.dogSpawn.x
    spawnY = nearestData.dogSpawn.y
    spawnZ = nearestData.dogSpawn.z - 0.2
    spawnHeading = nearestData.dogSpawn.heading or 0.0
  else
    local pp = PlayerPedId()
    local pc = GetEntityCoords(pp)
    local ph = GetEntityHeading(pp)
    local rad = math.rad(ph)
    spawnX = pc.x + 1.5 * math.sin(-rad)
    spawnY = pc.y + 1.5 * math.cos(-rad)
    spawnZ = pc.z
    spawnHeading = ph
  end

  -- Cleanup old peds with the same model nearby
  local playerCoords = GetEntityCoords(PlayerPedId())
  for _, ped in pairs(GetGamePool("CPed")) do
    if DoesEntityExist(ped) and not IsPedAPlayer(ped) and GetEntityModel(ped) == modelHashNum then
      if #(playerCoords - GetEntityCoords(ped)) < 50.0 then
        local netId = NetworkGetNetworkIdFromEntity(ped)
        if netId and netId ~= 0 then
          TriggerServerEvent("evo-k9:server:UnregisterDogNet", netId)
        end
        DeleteEntity(ped)
      end
    end
  end

  -- Load model with timeout
  RequestModel(modelHashNum)
  local timeout = 0
  while not HasModelLoaded(modelHashNum) and timeout < 5000 do
    Wait(10)
    timeout = timeout + 10
  end
  if not HasModelLoaded(modelHashNum) then
    customDebug("^1[ERROR] Failed to load dog model: " .. tostring(modelHash))
    CustomNotify("Failed to load dog model", "error", 3000)
    isDogSpawning = false
    return
  end

  -- Create the ped
  local dog = CreatePed(6, modelHashNum, spawnX, spawnY, spawnZ, spawnHeading, true, true)
  if not DoesEntityExist(dog) then
    customDebug("^1[ERROR] CreatePed returned an invalid entity")
    CustomNotify("Failed to create dog entity", "error", 3000)
    isDogSpawning = false
    return
  end

  -- Initialise default component variations so the custom ped model
  -- actually renders (without this call the dog spawns invisible
  -- because all component slots are unset).
  SetPedDefaultComponentVariation(dog)

  -- Configure ped (only verified natives)
  SetEntityAsMissionEntity(dog, true, true)
  SetBlockingOfNonTemporaryEvents(dog, true)
  SetPedFleeAttributes(dog, 0, false)
  SetPedRelationshipGroupHash(dog, GetHashKey("PLAYER_POLICE"))
  SetEntityHealth(dog, 200)
  SetEntityInvincible(dog, false)
  SetEntityCanBeDamaged(dog, true)
  SetPedDiesWhenInjured(dog, true)
  SetPedKeepTask(dog, true)
  SetPedArmour(dog, 100)
  SetEntityHeading(dog, spawnHeading)

  -- Apply outfit components
  if outfit and type(outfit) == "table" then
    local componentMap = {
      head = 0,
      mask = 1,
      arms = 3,
      neck = 7,
      accessories = 8,
      feet = 6,
      jbib = 11,
    }
    for slotName, slotData in pairs(outfit) do
      local slotId = componentMap[slotName]
      if slotId and slotData and slotData.component ~= nil and slotData.color ~= nil then
        SetPedComponentVariation(dog, slotId, slotData.component, slotData.color, 0)
      end
    end
  end

  -- The custom K9 models ship empty placeholder meshes at drawable 0
  -- for every body slot (uppr/jbib/feet/etc.), so if the outfit (or
  -- default variation) left any of these slots invisible, force a
  -- visible drawable now.
  local k9BodySlots = { 1, 3, 6, 7, 8, 11 }
  for _, slotId in ipairs(k9BodySlots) do
    if GetPedDrawableVariation(dog, slotId) == 0 then
      SetPedComponentVariation(dog, slotId, 1, 0, 0)
    end
  end

  -- Network registration & target zone
  local dogNetId = NetworkGetNetworkIdFromEntity(dog)
  if dogNetId and dogNetId ~= 0 then
    SetNetworkIdCanMigrate(dogNetId, true)
    SetNetworkIdExistsOnAllMachines(dogNetId, true)
  end

  -- Update local state used by other parts of the script
  dogEntity = dog
  dogEntityNetId = dogNetId
  dogNetworkId = dogNetId
  isDogSpawned = true
  dogData = {
    dogid = dogId,
    entity = dog,
    networkId = dogNetId,
    model = (type(modelHash) == "string") and modelHash or nil, -- breed name string for UI lookup
    modelHash = modelHashNum,
    outfit = outfit,
    DawgHash = modelHashNum,
    dogName = dogName,
    -- Default stats so the stats-tick thread doesn't crash before the
    -- server reply arrives.  These are overwritten the moment the
    -- server sends back evo-k9:client:dogData / equivalent.
    health = 200,
    hunger = 100,
    thirst = 100,
    energy = 100,
    rep = 0,
    stamina = 0,
    smell = 0,
    attack = 0,
  }

  -- Send dog name to UI
  SendNUIMessage({ action = "dogname", name = dogName })

  -- Hand off to server for DB-side bookkeeping
  if dogNetId and dogNetId ~= 0 then
    TriggerServerEvent("evo-k9:server:setDogNetworkId", dogId, dogNetId)
    TriggerServerEvent("evo-k9:server:RegisterDogNet", dogNetId)
  end
  TriggerServerEvent("evo-k9:SERVER:SET_DOG_CAGE_0", dogId)
  TriggerServerEvent("evo-k9:loadDogData", dogId)
  TriggerServerEvent("evo-k9:fetchDogData", dogId)

  -- Set up the on-dog target zone (Pet Dog / Carry Pet etc.)
  if setupK9TargetEntity then
    setupK9TargetEntity(dog, true)
  end

  -- Optional blip
  if Config.Blips and Config.Blips.enable then
    local blip = AddBlipForEntity(dog)
    SetBlipAsFriendly(blip, true)
    SetBlipSprite(blip, Config.Blips.sprite)
    SetBlipScale(blip, Config.Blips.scale)
    SetBlipColour(blip, Config.Blips.colour)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(dogName or "K9")
    EndTextCommandSetBlipName(blip)
  end

  SetModelAsNoLongerNeeded(modelHashNum)

  -- Make the dog follow the player by default
  if K9AttackorFollow then
    K9AttackorFollow(false)
  end

  isDogSpawning = false
  customDebug("^2[SUCCESS] Dog spawned successfully: " .. tostring(dogName))
end)
-- Function to spawn a dog
function SpawnDog(dogModelHash, dogName, dogId, outfit, spawnLocationOverride, spawnHeadingOverride, shouldLayDown)
  local dogModelHash = dogModelHash
  local dogName = dogName
  local dogId = dogId
  local outfit = outfit
  local spawnLocationOverride = spawnLocationOverride
  local spawnHeadingOverride = spawnHeadingOverride
  local shouldLayDown = shouldLayDown

  -- Check if a dog with the same model is already spawned nearby and clean it up
  local playerCoords = GetEntityCoords(PlayerPedId())
  local existingDog = nil
  do
    local closestDist = 999.0
    for _, ped in pairs(GetGamePool("CPed")) do
      if DoesEntityExist(ped) and not IsPedAPlayer(ped) and GetEntityModel(ped) == dogModelHash then
        local dist = #(playerCoords - GetEntityCoords(ped))
        if dist < closestDist then
          closestDist = dist
          existingDog = ped
        end
      end
    end
  end

  if existingDog and DoesEntityExist(existingDog) then
    local modelHash = GetEntityModel(existingDog)
    if modelHash == dogModelHash then
      local netId = NetworkGetNetworkIdFromEntity(existingDog)
      if netId then
        TriggerServerEvent("evo-k9:server:UnregisterDogNet", netId)
      end
      customDebug("^3[WARNING] Found existing dog nearby, cleaning up")
      DeleteEntity(existingDog)
      Wait(500)
    end
  end

  local dogOutfit = outfit
  local nearestDogHouse, dogHouseData = getNearestDynamicDogHouse()
  local spawnCoordinates = vector3(0, 0, 0)
  local spawnHeading = 0

  if dogHouseData then
    -- Use dog house spawn data if available
    if dogHouseData.dogSpawn then
      spawnCoordinates = vector3(
        dogHouseData.dogSpawn.x,
        dogHouseData.dogSpawn.y,
        dogHouseData.dogSpawn.z - 0.2
      )
      spawnHeading = dogHouseData.dogSpawn.heading or 0.0
      if not dogHouseData.dogSpawn.heading then
        spawnHeading = 0.0
      end
    end
  elseif spawnLocationOverride then
    -- Use override spawn location if available
    spawnCoordinates = vector3(
      spawnLocationOverride.x,
      spawnLocationOverride.y,
      spawnLocationOverride.z - 0.2
    )
    spawnHeading = spawnHeadingOverride
    local tempBool = true
    tempBool = tempBool
  else
    -- Otherwise, spawn near the player
    spawnCoordinates = GetEntityCoords(PlayerPedId())
    spawnHeading = GetEntityHeading(PlayerPedId())
  end

  local dogData = {}
  dogData.DawgHash = dogModelHash
  dogData.dogName = dogName
  dogData.dogid = dogId
  dogData.outfit = dogOutfit
  local dogDataFull = dogData
  local dogNameShort = dogName

  -- Send dog name to UI
  SendNUIMessage({
    action = "dogname",
    name = dogName,
  })

  -- Request the dog model
  RequestModel(dogModelHash)
  local loadAttempts = 0
  while not HasModelLoaded(dogModelHash) and loadAttempts < 100 do
    Wait(10)
    loadAttempts = loadAttempts + 1
  end

  if not HasModelLoaded(dogModelHash) then
    CustomNotify("Failed to load dog model", "error", 3000)
    local tempBool = false
    return
  end

  -- Delete existing dog entities if they exist
  if existingDog then
    DeleteEntity(existingDog)
    existingDog = nil
  end

  if existingDog then
    DeleteEntity(existingDog)
    existingDog = nil
  end

  -- Create the dog ped
  local dogPed = CreatePed(
    6, -- Ped Type: Animal
    dogModelHash,
    spawnCoordinates.x,
    spawnCoordinates.y,
    spawnCoordinates.z - 0.3,
    spawnHeading,
    true,
    true
  )

  if not DoesEntityExist(dogPed) then
    CustomNotify("Failed to create dog entity", "error", 3000)
    local tempBool = false
    return
  end

  local dogNetworkId = NetworkGetNetworkIdFromEntity(dogPed)
  local dogEntityFromNetworkId = NetworkGetEntityFromNetworkId(dogNetworkId)
  local dogNetworkIdCheck = dogNetworkId

  if not dogNetworkIdCheck then
    CustomNotify("Failed to create network ID for dog", "error", 3000)
    DeleteEntity(dogPed)
    local tempBool = false
    return
  end

  if 0 == dogNetworkIdCheck then
    CustomNotify("Failed to create network ID for dog", "error", 3000)
    DeleteEntity(dogPed)
    local tempBool = false
    return
  end

  SetPedDefaultComponentVariation(dogEntityFromNetworkId)
  SetBlockingOfNonTemporaryEvents(dogEntityFromNetworkId, true)
  SetPedFleeAttributes(dogEntityFromNetworkId, 0, false)
  SetPedRelationshipGroupHash(dogEntityFromNetworkId, GetHashKey("PLAYER_POLICE"))
  SetEntityHeading(dogEntityFromNetworkId, spawnHeading)

  local dogHealth = 200
  if dogDataFull then
    if dogDataFull.health then
      goto SET_HEALTH
    end
  end
  dogHealth = 200

  ::SET_HEALTH::
  SetEntityHealth(dogEntityFromNetworkId, dogHealth)
  setupK9TargetEntity(dogEntityFromNetworkId, true)

  -- Handle blips
  if Config.Blips.enable then
    local blip = AddBlipForEntity(dogEntityFromNetworkId)
    SetBlipAsFriendly(blip, true)
    SetBlipSprite(blip, Config.Blips.sprite)
    SetBlipScale(blip, Config.Blips.scale)
    SetBlipColour(blip, Config.Blips.colour)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(dogNameShort)
    EndTextCommandSetBlipName(blip)
  end

  -- Apply outfit if available
  if dogOutfit then
    if type(dogOutfit) == "table" then
      local components = {}
      components.slot = 0
      components.componentId = dogOutfit.head and dogOutfit.head.component or nil
      components.color = dogOutfit.head and dogOutfit.head.color or nil

      local mask = {}
      mask.slot = 1
      mask.componentId = dogOutfit.mask and dogOutfit.mask.component or nil
      mask.color = dogOutfit.mask and dogOutfit.mask.color or nil

      local arms = {}
      arms.slot = 3
      arms.componentId = dogOutfit.arms and dogOutfit.arms.component or nil
      arms.color = dogOutfit.arms and dogOutfit.arms.color or nil

      local neck = {}
      neck.slot = 7
      neck.componentId = dogOutfit.neck and dogOutfit.neck.component or nil
      neck.color = dogOutfit.neck and dogOutfit.neck.color or nil

      local accessories = {}
      accessories.slot = 8
      accessories.componentId = dogOutfit.accessories and dogOutfit.accessories.component or nil
      accessories.color = dogOutfit.accessories and dogOutfit.accessories.color or nil

      local feet = {}
      local christmasShoesComponent = 6
      if Config.ChristmasShoes then
        if Config.ChristmasShoes.component then
          goto SET_CHRISTMAS_SHOES
        end
      end
      christmasShoesComponent = 6

      ::SET_CHRISTMAS_SHOES::
      feet.slot = christmasShoesComponent
      feet.componentId = dogOutfit.feet and dogOutfit.feet.component or nil
      feet.color = dogOutfit.feet and dogOutfit.feet.color or nil

      local jbib = {}
      jbib.slot = 11
      jbib.componentId = dogOutfit.jbib and dogOutfit.jbib.component or nil
      jbib.color = dogOutfit.jbib and dogOutfit.jbib.color or nil

      local outfitComponents = {
        [1] = components,
        [2] = mask,
        [3] = arms,
        [4] = neck,
        [5] = accessories,
        [6] = feet,
        [7] = jbib,
      }

      for _, component in pairs(outfitComponents) do
        if component.componentId then
          if component.color then
            SetPedComponentVariation(
              dogPed,
              component.slot,
              component.componentId,
              component.color,
              0
            )
          end
        end
      end
    end
  end

  -- The custom K9 models ship empty placeholder meshes at drawable 0
  -- for every body slot (uppr/jbib/feet/etc.), so if the outfit (or
  -- default variation) left any of these slots invisible, force a
  -- visible drawable now.
  local k9BodySlots = { 1, 3, 6, 7, 8, 11 }
  for _, slotId in ipairs(k9BodySlots) do
    if GetPedDrawableVariation(dogEntityFromNetworkId, slotId) == 0 then
      SetPedComponentVariation(dogEntityFromNetworkId, slotId, 1, 0, 0)
    end
  end

  -- Check for christmas shoes
  if dogOutfit then
    if type(dogOutfit) == "table" then
      if dogOutfit.feet then
        if dogOutfit.feet.component ~= nil then
          christmasShoesEquipped = true
        end
      end
    end
  else
    christmasShoesEquipped = false
  end

  savedChristmasShoes = nil

  -- Register dog network ID with server
  TriggerServerEvent("evo-k9:server:RegisterDogNet", dogNetworkId)
  TriggerServerEvent("evo-k9:SERVER:SET_DOG_CAGE_0", dogId)
  TriggerServerEvent("evo-k9:loadDogData", dogId)
  TriggerServerEvent("evo-k9:fetchDogData", dogId)

  -- Handle initial dog state (lay down or follow)
  if shouldLayDown then
    Laydog()
    FreezeEntityPosition(dogPed, true)
    Wait(1000)
    FreezeEntityPosition(dogPed, false)
    Wait(1000)
    Laydog()
    local tempBool = false
    local tempBool = tempBool
  else
    K9AttackorFollow(false)
  end

  Wait(1000)

  -- Handle dog death
  if IsEntityDead(dogEntityFromNetworkId) then
    TriggerEvent("evo-k9:client:carryPet")
  end

  -- Update UI and debugging
  -- Cleanup deobfuscation status markers
  customDebug("^2[SUCCESS] Dog spawned successfully: " .. dogName)
end

-- Dummy function call to avoid errors
local tempTable = {
  ["mask"] = 1,
  ["neck"] = 7,
  ["jbib"] = 11,
  ["accessories"] = 8,
  ["arms"] = 3,
  ["feet"] = 6
}
RegisterNUICallback("dogclothe", function(data, cb)
  if not data then 
    customDebug("ERROR - No data received in dogclothe callback")
    cb({ success = false })
    return 
  end

  -- Robust parsing for string or table
  if type(data) == "string" then data = json.decode(data) end

  local clotheCategory = tostring(data.category or data.clothecategory or "")
  local clotheId = tonumber(data.id or data.clotheid or 0)
  local color = tonumber(data.color or 0)

  customDebug("DEBUG - dogclothe callback triggered")
  customDebug("  Category: " .. clotheCategory)
  customDebug("  Cloth ID: " .. tostring(clotheId))
  customDebug("  Color: " .. tostring(color))

  local slot = tempTable[clotheCategory]
  if slot == nil or clotheCategory == "" then
    customDebug("ERROR - Invalid category mapping for: " .. clotheCategory)
    cb({ success = false })
    return
  end

  local applied = false
  -- Check ALL potential preview entity variables
  if previewDog and DoesEntityExist(previewDog) then
    SetPedComponentVariation(previewDog, slot, clotheId, color, 0)
    applied = true
  end

  if previewDogEntity and DoesEntityExist(previewDogEntity) then
    SetPedComponentVariation(previewDogEntity, slot, clotheId, color, 0)
    applied = true
  end

  if dogEntity and DoesEntityExist(dogEntity) then
    SetPedComponentVariation(dogEntity, slot, clotheId, color, 0)
    applied = true
  end

  -- Also apply to active dog if it exists
  local activeDog = GetValidDogEntity()
  if activeDog and DoesEntityExist(activeDog) then
    SetPedComponentVariation(activeDog, slot, clotheId, color, 0)
    applied = true
  end

  -- Update global outfit state
  if currentDogOutfit[clotheCategory] then
      currentDogOutfit[clotheCategory] = { component = clotheId, color = color }
  else
      -- Fallback for direct breed/texture updates if they hit this callback
      currentDogOutfit.head = { component = 0, color = color }
  end

  if applied then
    cb({ success = true })
  else
    customDebug("ERROR - No valid dog entity found to apply variation")
    cb({ success = false })
  end
end)

RegisterNUICallback("editdog", function(data, cb)
    local dog = data.dog
    if dog and dog.outfit then
        -- Reset currentDogOutfit to match what the dog already has
        for k, v in pairs(dog.outfit) do
            if currentDogOutfit[k] then
                currentDogOutfit[k] = v
            end
        end
    end
    cb("ok")
end)
-- This script manages the K9 unit in the game.

-- Global variables
local isFlashlightEnabled = false
local flashlightEntityNetId = nil
local flashlightToggleState = false
local outfitData = nil
local dogEntity = nil
local renderCamera = nil

-- Configuration table for clothing categories and their corresponding component IDs.
local clothingCategories = {
  ["hats"] = 0,
  ["glasses"] = 1,
  ["ears"] = 2,
  ["neck"] = 3,
  ["bracelets"] = 6,
  ["watches"] = 7
}

-- Function to display custom notifications.
-- (Uses the framework-aware CustomNotify defined in client/function.lua —
-- this previously hard-coded pNotify which isn't installed on every server.)
-- The local override has been removed so the global Framework_Notify path
-- is used.

-- Function to output debug messages to the console.
-- @param ... Variable number of arguments to be concatenated and printed.
local function customDebug(...)
  local debugMessage = ""
  for i = 1, select('#', ...) do
    debugMessage = debugMessage .. tostring(select(i, ...))
  end
  print(debugMessage)
end

-- Function to handle an invalid dog entity.
local function HandleInvalidDogEntity()
  customDebug("^1[ERROR] Invalid dog entity detected, attempting cleanup")
  TriggerServerEvent("evo-k9:SERVER:InvalidateDog")
end

-- Function to handle clothing selection.
-- @param category The clothing category.
-- @param variation The variation ID.
-- @param color The color ID.
local function handleClothingSelection(category, variation, color)
  if not clothingCategories[category] then
    customDebug("ERROR - Invalid Clothe Category: " .. tostring(category))
    TriggerEvent("DoLongHudText", "Invalid Clothe Category", 2)
    TriggerEvent("chatMessage", "SYSTEM", "error", "Invalid Clothe Category")
    return
  end

  local componentId = clothingCategories[category]

  customDebug("DEBUG - Clothe Category: " .. category .. " (Mapped to Part: " .. componentId .. ") Selected Clothe: " .. variation)
  TriggerEvent("updateDogPart", componentId, variation, color)
end

-- Event handler for setting the flashlight state.
-- @param toggleState Whether the flashlight is enabled or disabled.
-- @param entityNetId The network ID of the entity with the flashlight.
RegisterNetEvent("dog:setFlashlight")
local function setFlashlightState(toggleState, entityNetId)
  isFlashlightEnabled = toggleState
  flashlightEntityNetId = entityNetId
end
AddEventHandler("dog:setFlashlight", setFlashlightState)

-- Function to check the dog's helmet and apply the flashlight.
local function CheckDogHelmetAndApplyLight()
  local dogEntityNetId = NetworkGetEntityFromNetworkId(dogNetworkId)
  if not dogEntityNetId then
    return
  end

  local drawableId = GetPedDrawableVariation(dogEntityNetId, 7)
  local textureId = GetPedTextureVariation(dogEntityNetId, 7)

  if not isFlashlightEnabled then
    if 4 == drawableId and 0 == textureId then
      TriggerServerEvent("dog:toggleFlashlight", true, dogNetworkId)
      SendNUIMessage({
        action = "recievetagicon",
        reason = "light",
        color = "blue",
        icon = "flashlight",
        stats = true
      })
    else
      TriggerServerEvent("dog:toggleFlashlight", false, dogNetworkId)
      SendNUIMessage({
        action = "recievetagicon",
        reason = "light",
        color = "blue",
        icon = "flashlight",
        stats = false
      })
    end
  else
    TriggerServerEvent("dog:toggleFlashlight", false, dogNetworkId)
    SendNUIMessage({
      action = "recievetagicon",
      reason = "light",
      color = "blue",
      icon = "flashlight",
      stats = false
    })
  end
end

-- Function to convert rotation angles to a vector.
-- @param rotation The rotation angles.
local function RotAnglesToVec(rotation)
  local zRad = math.rad(rotation.z)
  local xRad = math.rad(rotation.x)
  local absCosX = math.abs(math.cos(xRad))

  local sinZ = math.sin(zRad)
  sinZ = -sinZ * absCosX
  local cosZ = math.cos(zRad)
  cosZ = cosZ * absCosX
  local sinX, cosX = math.sin(xRad)

  return vector3(sinZ, cosZ, sinX, cosX)
end

-- Thread to handle the flashlight rendering.
CreateThread(function()
  while true do
    Wait(1)
    local shouldRenderLight = true

    if isFlashlightEnabled then
      if flashlightEntityNetId then
        shouldRenderLight = false
        local flashlightEntity = NetworkGetEntityFromNetworkId(flashlightEntityNetId)
        if DoesEntityExist(flashlightEntity) then
          local entityCoords = GetEntityCoords(flashlightEntity)
          local entityRotation = GetEntityRotation(flashlightEntity)
          local forwardVector = RotAnglesToVec(entityRotation)

          DrawSpotLight(
            entityCoords.x,
            entityCoords.y,
            entityCoords.z + 0.8,
            forwardVector.x,
            forwardVector.y,
            forwardVector.z - 0.2,
            255,
            255,
            255,
            10.0,
            18.0,
            10.0,
            15.0,
            50.0
          )
        end
      end
    end

    if shouldRenderLight then
      Wait(1000)
    end
  end
end)

-- Event handler for updating the dog's part.
-- @param part The part ID.
-- @param variation The variation ID.
-- @param color The color ID.
RegisterNetEvent("updateDogPart")
AddEventHandler("updateDogPart", function(part, variation, color)
  customDebug("DEBUG - updateDogPart called with:")
  customDebug("  part:", part)
  customDebug("  variation:", variation)
  customDebug("  color:", color)

  local dogEntity = dogEntity
  if not dogEntity then
    dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
  end

  if dogEntity then
    customDebug("DEBUG - Dog entity found, applying component variation")
    SetPedComponentVariation(dogEntity, part, variation, color, 0)

    if not outfitData then
      outfitData = {}
    end
    if not outfitData.outfit then
      outfitData.outfit = {}
    end

    local partNumber = nil
    for k, v in pairs(clothingCategories) do
      if v == part then
        partNumber = k
        break
      end
    end

    if partNumber then
      outfitData.outfit[partNumber] = {
        component = variation,
        color = color
      }
      customDebug("DEBUG - Updated outfit for component:", partNumber)
    else
      customDebug("ERROR - Invalid part number:", part)
      return
    end

    customDebug("DEBUG - Updated part:", partNumber, "to variation:", variation, "with color:", color)
  else
    customDebug("ERROR - Dog entity not found.")
  end
end)

-- Function to save the dog's data.
-- @param dogId The dog's ID.
local function SaveDogData(dogId)
  if not dogId then
    return
  end

  local dogData = {}
  dogData.dogid = dogId
  dogData.outfit = currentDogOutfit

  TriggerEvent("evo-k9:client:SaveDogData", dogData)
end

-- NUI callback for closing the menu.
RegisterNUICallback("closeMenu", function(data, cb)
  SetNuiFocus(false, false)
  cb({})
  RenderScriptCams(false, false, 0, true, true)
  DestroyCam(renderCamera, false)
  FreezeEntityPosition(DOG, false)
  FreezeEntityPosition(playerPed, false)
end)

-- NUI callback for closing the UI menu.
RegisterNUICallback("closeuiMenu", function(data, cb)
  SetNuiFocus(false, false)
  -- Clean up breed preview dog and its camera
  if previewDogEntity and type(previewDogEntity) == "number" and DoesEntityExist(previewDogEntity) then
    DeleteEntity(previewDogEntity)
  end
  previewDogEntity = nil

  if camera then
    RenderScriptCams(false, false, 1500, true, false)
    DestroyCam(camera, false)
    camera = nil
  end

  -- NOTE: do NOT delete the active K9 dog entity here. Closing the UI menu
  -- (e.g. after the dog selector or the dogshop UI) must not despawn the K9.
  -- Only the breed-preview entity (handled above) should be cleaned up.

  if renderCamera then
    DestroyCam(renderCamera, false)
    RenderScriptCams(false, false, 1500, true, false)
    renderCamera = nil
  end

  cb({})
end)

-- Command to refresh the K9 unit.
RegisterCommand("refreshk9", function()
  if isSpawning then
    CustomNotify("Dog spawn already in progress, please wait", "error", 3000)
    return
  end

  if not dogData then
    CustomNotify(_U("no_k9_data_message"), "error", 2000)
    return
  end

  if not dogData.DawgHash then
    CustomNotify(_U("no_k9_data_message"), "error", 2000)
    return
  end

  local playerPed = PlayerPedId()
  local dogEntityNetId = NetworkGetEntityFromNetworkId(dogNetworkId)
  customDebug("^2[INFO] Starting dog refresh process")
  DespawnK9()
  Wait(1000)

  if not dogData.DawgHash then
    CustomNotify("Invalid dog data, cannot refresh", "error", 3000)
    return
  end
  if not dogData.dogName then
    CustomNotify("Invalid dog data, cannot refresh", "error", 3000)
    return
  end
  if not dogData.dogid then
    CustomNotify("Invalid dog data, cannot refresh", "error", 3000)
    return
  end

  TriggerEvent("evo-k9:CLIENT:SPAWN_K9", dogData.DawgHash, dogData.dogName, dogData.dogid, dogData.outfit)
  CustomNotify(_U("k9_refreshed_message"), "success", 2000)
end)

-- Command to validate the K9 unit.
RegisterCommand("validatek9", function()
  customDebug("^2[INFO] Starting dog state validation")

  if not dogNetworkId then
    CustomNotify("No dog is currently spawned", "inform", 3000)
    return
  end

  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId)
  if not DoesEntityExist(dogEntity) then
    CustomNotify("Dog entity is invalid, cleaning up state", "error", 3000)
    HandleInvalidDogEntity()
    return
  end

  local dogCoords = GetEntityCoords(dogEntity)
  local playerCoords = GetEntityCoords(PlayerPedId())
  local distance = #(dogCoords - playerCoords)

  if distance > 100.0 then
    CustomNotify("Dog is too far away, consider using /refreshk9", "warning", 3000)
  else
    CustomNotify("Dog state is valid", "success", 3000)
  end

  customDebug("^2[INFO] Dog validation completed - Distance: " .. math.floor(distance) .. "m")
end)

-- Event handler for receiving dog data.
-- The argument is the dog data table sent by the server. We rename it to
-- `serverDogData` so we don't shadow the global `dogData` table that the
-- HUD/decay/etc. read from.
RegisterNetEvent("evo-k9:receiveDogData")
AddEventHandler("evo-k9:receiveDogData", function(serverDogData)
  if not serverDogData then return end

  -- Update outfit-only state used by the appearance editor
  if not outfitData then
    outfitData = {}
  end
  outfitData.dogid    = serverDogData.dogid
  outfitData.health   = serverDogData.health   or 200
  outfitData.hunger   = serverDogData.hunger   or 100
  outfitData.thirst   = serverDogData.thirst   or 100
  outfitData.stamina  = serverDogData.stamina  or 100
  outfitData.xp       = serverDogData.xp       or 0
  outfitData.level    = serverDogData.level    or 1
  outfitData.dogName  = serverDogData.dogName  or "K9"
  outfitData.DawgHash = serverDogData.DawgHash or "a_c_shepherd"
  outfitData.outfit   = serverDogData.outfit   or {}

  -- Mirror the live stats into the global dogData so the HUD and the
  -- (now-passive) UpdateDogStats tick reflect the server's values.
  if dogData then
    dogData.health  = serverDogData.health   or dogData.health  or 200
    dogData.hunger  = serverDogData.hunger   or dogData.hunger  or 100
    dogData.thirst  = serverDogData.thirst   or dogData.thirst  or 100
    dogData.energy  = serverDogData.energy   or serverDogData.stamina or dogData.energy  or 100
    dogData.stamina = serverDogData.stamina  or dogData.stamina or 0
    dogData.smell   = serverDogData.smell    or dogData.smell   or 0
    dogData.attack  = serverDogData.attack   or dogData.attack  or 0
    dogData.defence = serverDogData.defence  or dogData.defence or 0
    dogData.rep     = serverDogData.rep      or dogData.rep     or 0
  end

  -- Mirror to dogStats too (used by various legacy code paths)
  if dogStats then
    dogStats.health   = serverDogData.health   or dogStats.health   or 200
    dogStats.hunger   = serverDogData.hunger   or dogStats.hunger   or 100
    dogStats.thirst   = serverDogData.thirst   or dogStats.thirst   or 100
    dogStats.stamina  = serverDogData.stamina  or dogStats.stamina  or 0
    dogStats.smell    = serverDogData.smell    or dogStats.smell    or 0
    dogStats.attack   = serverDogData.attack   or dogStats.attack   or 0
    dogStats.defence  = serverDogData.defence  or dogStats.defence  or 0
    dogStats.dogid    = serverDogData.dogid    or dogStats.dogid
    dogStats.id       = serverDogData.dogid    or dogStats.id
    dogStats.name     = serverDogData.dogName  or dogStats.name
    dogStats.model    = serverDogData.model    or dogStats.model
  end

  customDebug("^5[INFO] Received dog data from server")
end)

-- Exported function to get the dog entity.
exports("GetDogEntity", function()
  return dogEntity
end)

-- Register net event for search results.
RegisterNetEvent("evo-k9:client:search_results", function(searchResults, targetEntity)
  if searchResults then
    DisplaySearchResults(searchResults, targetEntity)
  end
end)

-- Register key mapping for K9 commands.
RegisterKeyMapping("k9attackorfollow", "K9 - Attack / Follow", "keyboard", "G")

-- Register command for K9 attack or follow.
RegisterCommand("k9attackorfollow", function()
  if isDogSpawned then
    local playerPed = PlayerPedId()
    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)
    local isInVehicle = IsPedInAnyVehicle(playerPed, false)
    local isAttached = IsEntityAttached(dogEntity)

    if isAttached then
      K9ToggleVehicle(false)
    elseif isInVehicle then
      K9ToggleVehicle(false)
    end

    local isFreeAiming = IsPlayerFreeAiming(PlayerId())
    if isFreeAiming then
      local targetEntity = GetEntityPlayerIsFreeAimingAt(PlayerId())
      if targetEntity then
        if IsEntityAPed(targetEntity) then
          isDogLeashed = false
          local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)
          K9AttackorFollow(targetEntity)
        end
      end
    else
      if not isDogLeashed then
        K9AttackorFollow(false)
        isDogLeashed = false
      end
    end
  end
end, false)

-- Register net event for K9 commands.
RegisterNetEvent("evo-k9:client:Commands", function(command, vehicleNetId)
  if command == "sit" then
    Sitdog()
    loadAnimDict2(sittingAnimation.dict)
    PlayAnimation(sittingAnimation.dict, sittingAnimation.anim, 0, "dog")
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("idle_messagetag"),
      icon = "person"
    })
  elseif command == "laydown" then
    Laydog()
    loadAnimDict2(sleepingAnimation.dict)
    PlayAnimation(sleepingAnimation.dict, sleepingAnimation.anim, 0, "dog")
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("idle_messagetag"),
      icon = "person"
    })
  elseif command == "searchcar" then
    Search()
    SearchVehicle()
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("searching_messagetag"),
      icon = "magnifying-glass"
    })
  elseif command == "entercar" then
    Search()
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("incar_messagetag"),
      icon = "car-profile"
    })
    if vehicleNetId then
      K9ToggleVehicle(false, vehicleNetId)
    else
      K9ToggleVehicle(false)
    end
  elseif command == "searchdude" then
    Search()
    SearchPed()
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("searching_messagetag"),
      icon = "magnifying-glass"
    })
  elseif command == "gothere" then
    goThere()
  elseif command == "searcharea" then
    SearchArea()
    K9SearchArea()
    SendNUIMessage({
      action = "recievetagtext",
      text = _U("searching_messagetag"),
      icon = "magnifying-glass"
    })
  elseif command == "tackle" then
    goTacle()
  elseif command == "attack" then
    goAttack()
  elseif command == "leaddog" then
    leaddog()
  end
end)

-- Function to send NUI input.
local function SendNUIInput(action, icon, name, title, inputlabel, placeholder, type)
  local nuiMessage = {}
  nuiMessage.action = action
  nuiMessage.icon = icon
  nuiMessage.name = name
  nuiMessage.title = title
  nuiMessage.inputlabel = inputlabel
  nuiMessage.placeholder = placeholder
  nuiMessage.type = type
  SendNUIMessage(nuiMessage)
  SetNuiFocus(true, true)
end

-- Export SendNUIInput function.
exports("SendNUIInput", SendNUIInput)

-- Register NUI callback for submit input.
RegisterNUICallback("submitinput", function(data, cb)
  local inputType = data.type
  local inputName = data.name
  local inputValue = data.value

  customDebug(inputValue)

  if inputType == "confirm" then
    TriggerEvent("custom:inputConfirmed", inputName, inputValue)
  elseif inputType == "cancel" then
    SetNuiFocus(false, false)
  end

  SetNuiFocus(false, false)
  cb("ok")
end)

-- Add event handler for custom input confirmed.
AddEventHandler("custom:inputConfirmed", function(inputName, inputValue)
end)

-- Function for goBark.
local function goBark()
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  while true do
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local cameraData = RayCastGamePlayCamera(1000.0)
    local dogId = dogStats.id
    local giveOrderText = _U("give_order")

    SendNUIMessage({
      action = "drawtext",
      type = "show",
      content = giveOrderText
    })

    if IsControlJustReleased(0, 38) then
      SendNUIMessage({
        action = "drawtext",
        type = "hide",
        content = giveOrderText
      })

      if IsEntityAPed(cameraData) then
        attentionbark(dogEntity, cameraData)
      end
      return
    end

    DrawLine(playerCoords.x, playerCoords.y, playerCoords.z, cameraData.x, cameraData.y, cameraData.z,
      Config.Color.lineColor.r, Config.Color.lineColor.g, Config.Color.lineColor.b, Config.Color.lineColor.a)

    DrawMarker(28, cameraData.x, cameraData.y, cameraData.z, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.1, 0.1, 0.1,
      Config.Color.markerColor.r, Config.Color.markerColor.g, Config.Color.markerColor.b, Config.Color.markerColor.a,
      false, true, 2, nil, nil, false)

    Wait(0)
  end
end

-- Function for attention bark.
local function attentionbark(dogEntity, targetEntity)
  if DoesEntityExist(dogEntity) then
    makeEntityFaceEntity(dogEntity, targetEntity)
    Wait(500)

    RequestAnimDict("creatures@rottweiler@indication@")
    while true do
      if HasAnimDictLoaded("creatures@rottweiler@indication@") then
        break
      end
      Wait(100)
    end

    TaskPlayAnim(dogEntity, "creatures@rottweiler@indication@", "indicate_high", 8.0, -8.0, -1, 1, 0, false, false, false)
  else
    CustomNotify(_U("no_dog_assigned_message"), "error", 2000)
  end
end

-- Function for barkanimation.
local function barkanimation()
  local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId)

  if DoesEntityExist(dogEntity) then
    RequestAnimDict("creatures@rottweiler@indication@")
    while true do
      if HasAnimDictLoaded("creatures@rottweiler@indication@") then
        break
      end
      Wait(100)
    end

    TaskPlayAnim(dogEntity, "creatures@rottweiler@indication@", "indicate_high", 8.0, -8.0, -1, 1, 0, false, false, false)
    Wait(4000)
    ClearPedTasks(dogEntity)
  else
    CustomNotify(_U("no_dog_assigned_message"), "error", 2000)
  end
end

-- Register net event for carry pet — toggles between picking up and dropping the dog
RegisterNetEvent("evo-k9:client:carryPet", function()
  -- If already carrying, drop the dog
  if IsDogAttached then
    if DropDog then
      DropDog()
    elseif DetachDog then
      DetachDog()
    end
    return
  end

  -- Otherwise, find the active dog and attach it
  local netId = dogNetworkId or dogEntityNetId
  if not netId or netId == 0 then
    CustomNotify(_U("no_dog_assigned_message"), "error", 2000)
    return
  end

  local dog = NetworkGetEntityFromNetworkId(netId)
  if not DoesEntityExist(dog) then
    CustomNotify(_U("no_dog_nearby_message"), "error", 2000)
    return
  end

  -- Distance check so you can only pick up a dog within reach
  local playerCoords = GetEntityCoords(PlayerPedId())
  local dogCoords = GetEntityCoords(dog)
  if #(playerCoords - dogCoords) > 3.0 then
    CustomNotify(_U("no_dog_nearby_message"), "error", 2000)
    return
  end

  -- AttachDog is defined below this handler; resolve it lazily.
  if AttachDog then
    AttachDog(netId)
  else
    CustomNotify("Carry function not loaded yet", "error", 2000)
  end
end)
-- This script manages the K9 companion functionality, including attaching/detaching the dog,
-- playing animations, and handling dog stats like hunger.

-- Function to attach the dog to the player
-- Function to attach the dog to the player (global so the carryPet event
-- handler defined above can resolve it at runtime).
function AttachDog(networkId)
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local dogEntity = NetworkGetEntityFromNetworkId(networkId)

  if dogEntity then
    local dogEntityNetworkId = NetworkGetEntityFromNetworkId(networkId)
    if DoesEntityExist(dogEntityNetworkId) then
      if not IsDogAttached then
        IsDogAttached = true
        FreezeEntityPosition(dogEntityNetworkId, true)
        RequestAnimDict("anim@heists@box_carry@")
        RequestAnimDict("creatures@rottweiler@amb@sleep_in_kennel@")

        while true do
          if HasAnimDictLoaded("anim@heists@box_carry@") and HasAnimDictLoaded("creatures@rottweiler@amb@sleep_in_kennel@") then
            break
          end
          Wait(100)
        end

        TaskPlayAnim(playerPed, "anim@heists@box_carry@", "idle", 8.0, -8.0, -1, 49, 0, false, false, false)
        TaskPlayAnim(dogEntityNetworkId, "creatures@rottweiler@amb@sleep_in_kennel@", "sleep_in_kennel", 8.0, -8.0, -1, 1, 0, false, false, false)
        AttachEntityToEntity(dogEntityNetworkId, playerPed, GetPedBoneIndex(playerPed, 57597), 0.1, 0.65, 0.13, -90.1, 0, 0.0, false, false, false, true, 2, true)
      end
    else
      CustomNotify(_U("no_dog_nearby_message"), "error", 2000)
    end

    CreateThread(function()
      while true do
        if not IsDogAttached then
          break
        end
        Wait(100)
        local text = _U("put_dog_on_ground")
        SendNUIMessage({
          action = "drawtext",
          type = "show",
          content = text
        })

        if IsControlPressed(0, 47) then
          DropDog()
        end
      end
    end)
  else
    CustomNotify(_U("no_dog_assigned_message"), "error", 2000)
  end
end

-- Function to detach the dog from the player (global so the carryPet event
-- handler defined above can resolve it at runtime).
function DetachDog()
  local playerPed = PlayerPedId()
  local dogEntity = NetworkGetEntityFromNetworkId(dogNetworkId or 0)

  if DoesEntityExist(dogEntity) then
    IsDogAttached = false
    DetachEntity(dogEntity, true, true)
    ClearPedTasks(playerPed)
    ClearPedTasks(dogEntity)
    FreezeEntityPosition(dogEntity, false)
    IsDogAttached = false

    local text = _U("put_dog_on_ground")
    SendNUIMessage({
      action = "drawtext",
      type = "hide",
      content = text
    })
  else
    CustomNotify("No dog found!", "error", 2000)
  end
end

DropDog = DetachDog

-- Command to detach the dog
RegisterCommand("dropdog", function()
  DetachDog()
end, false)

-- Event to attach a glow stick to the dog
RegisterNetEvent("evo-k9:client:glowdog", function()
  if not HasGlowStickAttached then
    local playerPed = PlayerPedId()
    local dogEntity = NetworkGetEntityFromNetworkId(DogNetworkId)
    HasGlowStickAttached = true
    local glowStickModel = "ba_prop_battle_glowstick_01"
    local boneIndex = 28422
    local playerCoords = GetEntityCoords(playerPed)
    local dogCoords = GetEntityCoords(dogEntity)
    local distance = Vdist(playerCoords.x, playerCoords.y, playerCoords.z, dogCoords.x, dogCoords.y, dogCoords.z)
    local boneOffset = {0.07, 0.14, 0.0, -80.0, 20.0}

    if distance > 5.0 then
      CustomNotify(_U("glow_stick_closer_message"), "error", 2000)
      return
    end

    local glowStickObject = CreateObject(GetHashKey(glowStickModel), playerCoords.x, playerCoords.y, playerCoords.z, true, true, true)
    AttachEntityToEntity(glowStickObject, playerPed, GetPedBoneIndex(playerPed, boneIndex), boneOffset[1], boneOffset[2], boneOffset[3], boneOffset[4], boneOffset[5], 0.0, true, true, false, true, 1, true)
    makeEntityFaceEntity(playerPed, dogEntity)
    makeEntityFaceEntity(dogEntity, playerPed)
    Wait(1000)
    TaskStartScenarioInPlace(playerPed, "CODE_HUMAN_MEDIC_TEND_TO_DEAD", 0, true)
    Wait(4000)
    local glowStickObjectDog = CreateObject(GetHashKey(glowStickModel), dogCoords.x, dogCoords.y, dogCoords.z, true, true, true)
    GlowStickEntity = glowStickObjectDog
    AttachEntityToEntity(GlowStickEntity, dogEntity, GetPedBoneIndex(dogEntity, 31086), 0.2, 0.0, -0.06, 90.0, 0.0, 0.0, true, true, false, true, 1, true)
    ClearPedTasks(playerPed)
    DetachEntity(glowStickObject, true, true)
    SetEntityAsNoLongerNeeded(glowStickObject)
    DeleteObject(glowStickObject)
    CustomNotify(_U("glow_stick_attached_message"), "success", 2000)
    HasGlowStickAttached = true
  else
    if DoesEntityExist(GlowStickEntity) then
      DeleteObject(GlowStickEntity)
      GlowStickEntity = nil
    end
    HasGlowStickAttached = false
  end
end)
RegisterNetEvent("evo-k9:client:glowdog")

-- Function to play the K9 eating animation
local function PlayK9EatAnimation()
  local dogEntity = NetworkGetEntityFromNetworkId(DogNetworkId)

  if DoesEntityExist(dogEntity) then
    Laydog()
    PlayAnim(DogAnimation.dict, DogAnimation.anim)
    local dogCoords = GetEntityCoords(dogEntity)
    local foodObject = CreateObject(GetHashKey("prop_cs_burger_01"), dogCoords.x, dogCoords.y, dogCoords.z - 1.9, true, true, false)
    AttachEntityToEntity(foodObject, dogEntity, GetPedBoneIndex(dogEntity, 31086), 0.15, 0.0, -0.1, 0.0, 90.0, 0.0, true, true, false, true, 1, true)
    Wait(Config.AnimationTime or 5000)
    DeleteObject(foodObject)
  end
end

-- Function to play the K9 drinking animation
local function PlayK9DrinkAnimation()
  local dogEntity = NetworkGetEntityFromNetworkId(DogNetworkId)

  if DoesEntityExist(dogEntity) then
    Laydog()
    PlayAnim(DogAnimation.dict, DogAnimation.anim)
    local dogCoords = GetEntityCoords(dogEntity)
    local waterBowlObject = CreateObject(GetHashKey("prop_bowl_crisps"), dogCoords.x, dogCoords.y, dogCoords.z - 0.4, true, true, false)
    AttachEntityToEntity(waterBowlObject, dogEntity, GetPedBoneIndex(dogEntity, 31086), 0.15, 0.0, -0.1, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    Wait(Config.AnimationTime or 5000)
    DeleteObject(waterBowlObject)
  end
end

-- Event handler for using K9 food
RegisterNetEvent("evo-k9:useK9Food")
AddEventHandler("evo-k9:useK9Food", function()
  if Compat_HasItem("k9food") then
    if dogStats.hunger < 100 then
      PlayK9EatAnimation()
      dogStats.hunger = math.min(dogStats.hunger + Config.K9Food.hungerIncrease, 100)
      UpdateDogStatsUIOnly()
      Compat_ItemBox("k9food", "remove")
      TriggerServerEvent("evo-k9:server:removeitems", {item = "k9food", amount = 1})
    else
      CustomNotify(_U("dog_not_hungry_message"), "info", 2000)
    end
  else
    CustomNotify(_U("no_k9food_message"), "error", 2000)
  end
end)
-- Event handler for using K9 food
RegisterNetEvent("evo-k9:useK9Food")
AddEventHandler("evo-k9:useK9Food", function()
    local hasItem = Compat_HasItem("k9food") -- Check if the player has K9 food

    PlayK9EatAnimation() -- Play the K9 eating animation

    if dogStats.hunger < 100 then -- Check if the K9 is hungry
        if hasItem then
            -- Increase the K9's hunger, up to a maximum of 100
            dogStats.hunger = math.min(dogStats.hunger + Config.K9Food.hungerIncrease, 100)
            UpdateDogStatsUIOnly() -- Update the K9's stats on the UI

            TriggerServerEvent("evo-k9:server:removeitems", "k9food") -- Remove the K9 food from the player's inventory
            Compat_ItemBox("k9food", "remove") -- Update the item box
        else
            -- Notify the player that they don't have the required item
            CustomNotify(_U("no_required_item_message_error"), "error", 2000)
        end
    else
        -- Notify the player that the K9 is not hungry
        CustomNotify(_U("k9_not_hungry_message"), "error", 2000)
    end
end)

-- Event handler for using K9 drink
RegisterNetEvent("evo-k9:useK9Drink")
AddEventHandler("evo-k9:useK9Drink", function()
    local hasItem = Compat_HasItem("k9drink") -- Check if the player has K9 drink

    PlayK9DrinkAnimation() -- Play the K9 drinking animation

    if dogStats.thirst < 100 then -- Check if the K9 is thirsty
        if hasItem then
            -- Increase the K9's thirst, up to a maximum of 100
            dogStats.thirst = math.min(dogStats.thirst + Config.K9Drink.thirstIncrease, 100)
            UpdateDogStatsUIOnly() -- Update the K9's stats on the UI

            TriggerServerEvent("evo-k9:server:removeitems", "k9drink") -- Remove the K9 drink from the player's inventory
            Compat_ItemBox("k9drink", "remove") -- Update the item box
        else
            -- Notify the player that they don't have the required item
            CustomNotify(_U("no_required_item_message_error"), "error", 2000)
        end
    else
        -- Notify the player that the K9 is not thirsty
        CustomNotify(_U("k9_not_thirsty_message"), "error", 2000)
    end
end)

-- Function to check for K9 items and update the UI
CheckForK9Items = function()
    local playerPed = PlayerPedId() -- Get the player's ped

    local hasK9ReviveKit = Compat_HasItem("k9revivekit") -- Check if the player has a K9 revive kit
    local hasK9Food = Compat_HasItem("k9food") -- Check if the player has K9 food
    local hasK9Drink = Compat_HasItem("k9drink") -- Check if the player has K9 drink

    -- Send a message to the UI to update the K9 items
    SendNUIMessage({
        action = "updateK9Items",
        hasK9Food = hasK9Food,
        hasK9ReviveKit = hasK9ReviveKit,
        hasK9Drink = hasK9Drink,
        health = dogStats.health,
        hunger = dogStats.hunger,
        thirst = dogStats.thirst,
        stamina = dogStats.stamina,
        smell = dogStats.smell,
        attack = dogStats.attack,
        defence = dogStats.defence,
        intelligence = dogStats.intelligence
    })

    -- Send a message to the UI to disable the dog stats
    SendNUIMessage({
        action = "dogstatsdisable",
        show = "false"
    })
end

-- NUI callback for feeding the dog
RegisterNUICallback("feeddog", function(data, cb)
    TriggerEvent("evo-k9:useK9Food") -- Trigger the event to use K9 food
    cb({})
end)

-- NUI callback for watering the dog
RegisterNUICallback("waterdog", function(data, cb)
    TriggerEvent("evo-k9:useK9Drink") -- Trigger the event to use K9 drink
    cb({})
end)

-- NUI callback for healing the dog
RegisterNUICallback("healdog", function(data, cb)
    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId) -- Get the dog's entity from its network ID
    request_healing_process(dogEntity, item, "Revive") -- Request the healing process
    cb({})
end)

-- Event handler for reviving the dog
RegisterNetEvent("evo-k9:client:reviveDog")
AddEventHandler("evo-k9:client:reviveDog", function()
    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId) -- Get the dog's entity from its network ID
    request_healing_process(dogEntity, "k9revivekit", "Revive") -- Request the healing process
end)

-- Key mappings for K9 commands
RegisterKeyMapping("k9_sit",         "K9 - Sit",          "keyboard", "")
RegisterKeyMapping("k9_laydown",     "K9 - Lay Down",     "keyboard", "")
RegisterKeyMapping("k9_searchcar",   "K9 - Search Car",   "keyboard", "")
RegisterKeyMapping("k9_entercar",    "K9 - Enter Car",    "keyboard", "")
RegisterKeyMapping("k9_searchdude",  "K9 - Search Person","keyboard", "")
RegisterKeyMapping("k9_gothere",     "K9 - Go There",     "keyboard", "")
RegisterKeyMapping("k9_searcharea",  "K9 - Search Area",  "keyboard", "")
RegisterKeyMapping("k9aggressive",   "K9 - Aggressive",   "keyboard", "")

-- Commands for K9 actions
RegisterCommand("k9_sit", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "sit") -- Trigger the sit command
    end
end, false)

RegisterCommand("k9_laydown", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "laydown") -- Trigger the laydown command
    end
end, false)

RegisterCommand("k9_searchcar", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "searchcar") -- Trigger the search car command
    end
end, false)

RegisterCommand("k9_entercar", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "entercar") -- Trigger the enter car command
    end
end, false)

RegisterCommand("k9_searchdude", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "searchdude") -- Trigger the search person command
    end
end, false)

RegisterCommand("k9_gothere", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "gothere") -- Trigger the go there command
    end
end, false)

RegisterCommand("k9_searcharea", function()
    if isDogSpawned then
        TriggerEvent("evo-k9:client:Commands", "searcharea") -- Trigger the search area command
    end
end, false)

RegisterCommand("k9aggressive", function()
    if isDogSpawned then
        isAggressiveMode = not isAggressiveMode -- Toggle the aggressive mode flag

        local aggressiveModeStatus = isAggressiveMode and "enabled" or "disabled"

        if aggressiveModeStatus == "enabled" then
            -- Send a message to the UI to show the aggressive mode icon
            SendNUIMessage({
                action = "recievetagicon",
                reason = "aggressive",
                color = "red",
                icon = "sword",
                stats = true
            })
        else
            -- Send a message to the UI to hide the aggressive mode icon
            SendNUIMessage({
                action = "recievetagicon",
                reason = "aggressive",
                color = "red",
                icon = "sword",
                stats = false
            })
        end

        -- Notify the player of the aggressive mode status
        CustomNotify(_U("aggressive_mode_status", aggressiveModeStatus), "info", 3000)
    end
end, false)

-- Event handler for game events
AddEventHandler("gameEventTriggered", function(eventName, eventData)
    if eventName == "CEventNetworkEntityDamage" then
        if isAggressiveMode then -- Check if aggressive mode is enabled
            local damagedEntity = eventData[1]
            local attackerEntity = eventData[2]
            local playerPed = PlayerPedId()

            if damagedEntity == playerPed and attackerEntity then
                if DoesEntityExist(attackerEntity) then
                    if IsEntityAPed(attackerEntity) then
                        aggressiveTarget = attackerEntity
                        customDebug("[K9] Player damaged by ped (Aggressive Mode ON): " .. attackerEntity)
                    end
                end
            end
        end
    end
end)

-- Thread for K9 aggressive mode
CreateThread(function()
    while true do
        Wait(200)

        if isAggressiveMode then -- Check if aggressive mode is enabled
            if dogEntityNetId then -- Check if the K9 exists
                if aggressiveTarget then -- Check if there is a target entity
                    local dogEntity = NetworkGetEntityFromNetworkId(dogEntityNetId) -- Get the dog's entity from its network ID

                    if DoesEntityExist(dogEntity) then
                        if not IsEntityDead(dogEntity) then
                            if not IsEntityDead(aggressiveTarget) then
                                ClearPedTasks(dogEntity) -- Clear the dog's current tasks
                                K9AttackorFollow(aggressiveTarget) -- Command the dog to attack or follow the target

                                -- Notify the player that the K9 is attacking a threat
                                CustomNotify(_U("k9_attacking_threat"), "info", 3000)

                                aggressiveTarget = nil -- Reset the target entity
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- NUI callback for dog actions
RegisterNUICallback("dogaction", function(data, cb)
    local menu = data.menu
    local option = data.option

    customDebug("Selected menu: " .. menu .. ", option: " .. option)

    if menu == "move" then
        if option == "follow" then
            TriggerEvent("evo_k9:followowner") -- Trigger the follow owner event
        elseif option == "lead" then
            leaddog() -- Call the lead dog function
        elseif option == "bystep" then
            TriggerEvent("evo_k9:sidebyside") -- Trigger the side by side event
        elseif option == "gothere" then
            TriggerEvent("evo-k9:client:Commands", "gothere") -- Trigger the go there command
        elseif option == "come" then
            K9come() -- Call the K9 come function
        elseif option == "jump" then
            DogJumpForward() -- Call the dog jump forward function
        end
    elseif menu == "vehicle" then
        if option == "passenger" then
            TriggerEvent("evo-k9:client:Commands", "entercar", 1) -- Trigger the enter car command as passenger
        elseif option == "rback" then
            TriggerEvent("evo-k9:client:Commands", "entercar", 2) -- Trigger the enter car command in the right back seat
        elseif option == "lback" then
            TriggerEvent("evo-k9:client:Commands", "entercar", 3) -- Trigger the enter car command in the left back seat
        elseif option == "trunk" then
            TriggerEvent("evo-k9:client:Commands", "entercar", 4) -- Trigger the enter car command in the trunk
        end
    elseif menu == "person" then
        if option == "attack" then
            TriggerEvent("evo-k9:client:Commands", "attack") -- Trigger the attack command
        elseif option == "tackle" then
            TriggerEvent("evo-k9:client:Commands", "tackle") -- Trigger the tackle command
        elseif option == "search" then
            TriggerEvent("evo-k9:client:Commands", "searchdude") -- Trigger the search person command
        elseif option == "attention" then
            goBark() -- Call the go bark function
        end
    elseif menu == "search" then
        if option == "person" then
            TriggerEvent("evo-k9:client:Commands", "searchdude") -- Trigger the search person command
        elseif option == "area" then
            TriggerEvent("evo-k9:client:Commands", "searcharea") -- Trigger the search area command
        elseif option == "vehicle" then
            TriggerEvent("evo-k9:client:Commands", "searchcar") -- Trigger the search car command
        end
    elseif menu == "leash" then
        if option == "on" then
            TriggerEvent("evo_k9:leashdog") -- Trigger the leash dog event
        elseif option == "off" then
            TriggerEvent("evo_k9:unleashdog") -- Trigger the unleash dog event
        end
    elseif menu == "stance" then
        if option == "sit" then
            TriggerEvent("evo-k9:client:Commands", "sit") -- Trigger the sit command
        elseif option == "laydown" then
            TriggerEvent("evo-k9:client:Commands", "laydown") -- Trigger the laydown command
        elseif option == "stand" then
            TriggerEvent("evo_k9:standup") -- Trigger the stand up event
        end
    elseif menu == "misc" then
        if option == "stay" then
            TriggerEvent("evo_k9:stay") -- Trigger the stay event
        elseif option == "aggressive" then
            ExecuteCommand("k9aggressive") -- Execute the k9aggressive command
        elseif option == "dismiss" then
            TriggerEvent("evo_k9:dismissdog") -- Trigger the dismiss dog event
        end
    end

    cb({})
end)

-- ====================================
-- HOUSE MANAGEMENT & DEV MENU
-- ====================================







-- NUI callback: handles the "Create" button in /k9manage
-- Arrow keys move prop, Scroll rotates, Shift+Scroll adjusts height, E confirms
RegisterNUICallback("createhouse", function(data, cb)
    local houseData = data and data.house
    if not houseData or not houseData.model or not houseData.name or houseData.name == "" then
        cb({})
        return
    end

    local propModel = Config.HouseProps and Config.HouseProps[houseData.model]
    if not propModel then
        cb({})
        return
    end

    local houseName    = houseData.name
    local minimumGrade = tonumber(houseData.minimumgrade) or 0
    local jobs         = houseData.departments or {}

    SetNuiFocus(false, false)
    cb({})

    CreateThread(function()
        local model = GetHashKey(propModel)
        RequestModel(model)
        local t = 0
        while not HasModelLoaded(model) do
            Wait(100)
            t = t + 1
            if t > 100 then return end  -- 10-second timeout
        end

        local playerPed = PlayerPedId()
        local coords    = GetEntityCoords(playerPed)
        local heading   = GetEntityHeading(playerPed)
        local rad       = math.rad(heading)

        -- Freeze player in place while placing
        FreezeEntityPosition(playerPed, true)

        -- Spawn ghost prop 3 units in front of player
        local initX = coords.x + 3.0 * math.sin(rad)
        local initY = coords.y + 3.0 * math.cos(rad)
        local initZ = coords.z

        local placementProp = CreateObject(model, initX, initY, initZ, false, false, false)
        SetEntityHeading(placementProp, heading)
        SetEntityAlpha(placementProp, 160, false)
        SetEntityCollision(placementProp, false, false)
        PlaceObjectOnGroundProperly(placementProp)

        local propX       = initX
        local propY       = initY
        local propZ       = GetEntityCoords(placementProp).z
        local propHeading = heading
        local moveStep    = 0.08
        local rotStep     = 3.0
        local heightStep  = 0.05

        SendNUIMessage({
            action  = "drawtext",
            type    = "show",
            content = "↑↓←→ Move  |  A/D or Scroll Rotate  |  Shift+Scroll Height  |  [E] Place"
        })

        Wait(500)  -- clear any buffered key presses from form submission

        local placed = false
        while not placed do
            Wait(0)

            -- Consume arrow keys so they don't rotate the camera
            DisableControlAction(0, 172, true)
            DisableControlAction(0, 173, true)
            DisableControlAction(0, 174, true)
            DisableControlAction(0, 175, true)

            -- Arrow key XY movement (absolute world axes)
            if IsDisabledControlPressed(0, 172) then propY = propY + moveStep end  -- UP    → +Y
            if IsDisabledControlPressed(0, 173) then propY = propY - moveStep end  -- DOWN  → -Y
            if IsDisabledControlPressed(0, 174) then propX = propX - moveStep end  -- LEFT  → -X
            if IsDisabledControlPressed(0, 175) then propX = propX + moveStep end  -- RIGHT → +X

            -- A/D: rotate prop
            if IsControlPressed(0, 34) then propHeading = (propHeading - rotStep) % 360.0 end  -- A
            if IsControlPressed(0, 35) then propHeading = (propHeading + rotStep) % 360.0 end  -- D

            -- Scroll: rotate / height (Shift+Scroll)
            local shift = IsControlPressed(0, 21)
            if IsControlJustPressed(0, 241) then  -- scroll up
                if shift then propZ = propZ + heightStep
                else propHeading = (propHeading + rotStep) % 360.0 end
            end
            if IsControlJustPressed(0, 242) then  -- scroll down
                if shift then propZ = propZ - heightStep
                else propHeading = (propHeading - rotStep) % 360.0 end
            end

            SetEntityCoords(placementProp, propX, propY, propZ, false, false, false)
            SetEntityHeading(placementProp, propHeading)

            DrawMarker(28, propX, propY, propZ + 0.05,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                2.0, 2.0, 0.4,
                0, 200, 100, 120,
                false, false, 2, false, false, false, false)

            if IsControlJustReleased(0, 38) then  -- E = confirm
                placed = true
            end
        end

        SendNUIMessage({ action = "drawtext", type = "hide", content = "" })
        FreezeEntityPosition(playerPed, false)

        local finalCoords  = GetEntityCoords(placementProp)
        local finalHeading = GetEntityHeading(placementProp)

        SetEntityAlpha(placementProp, 255, false)

        local fRad     = math.rad(finalHeading)
        local dogSpawn = vector3(
            finalCoords.x + 2.0 * math.sin(fRad),
            finalCoords.y + 2.0 * math.cos(fRad),
            finalCoords.z
        )

        StartDogSpawnPlacement(
            finalCoords, finalHeading,
            propModel, jobs,
            dogSpawn, finalHeading,
            houseName, minimumGrade,
            placementProp
        )

        SetModelAsNoLongerNeeded(model)
    end)
end)

-- Function to start the dog spawn placement process
StartDogSpawnPlacement = function(houseCoords, houseHeading, prop, jobs, dogSpawnCoords, dogHeading, name, minimumGrade, housePropEntity)
  local currentFov = 50.0
  local currentHeightOffset = 0.0
  local currentDistance = -3.0
  local currentCamHeading = houseHeading

  -- Debug message indicating the start of camera setup
  customDebug("^3[DEBUG] Starting camera setup...")

  -- Debug message displaying initial values
  customDebug("^3[DEBUG] Initial values:", json.encode({
    houseCoords = houseCoords,
    houseHeading = houseHeading,
    dogSpawn = dogSpawnCoords,
    dogHeading = dogHeading
  }))

  -- Create the camera
  local camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)

  -- Debug message displaying camera settings
  customDebug("^3[DEBUG] Created camera with initial settings:", json.encode({
    fov = currentFov,
    height = currentHeightOffset,
    distance = currentDistance,
    camHeading = currentCamHeading
  }))

  -- Function to update the camera position and rotation
  local updateCamera = function()
    local headingRad = math.rad(currentCamHeading)
    local cameraX = houseCoords.x + currentDistance * math.cos(headingRad)
    local cameraY = houseCoords.y + currentDistance * math.sin(headingRad)
    local cameraZ = houseCoords.z + currentHeightOffset

    -- Set camera coordinates
    SetCamCoord(camera, cameraX, cameraY, cameraZ)

    -- Point the camera at the house coordinates
    SetCamCoord(camera, cameraX, cameraY, cameraZ)
    PointCamAtCoord(camera, houseCoords.x, houseCoords.y, houseCoords.z + 1.8)

    -- Set camera rotation
    SetCamRot(camera, -10.0, 0.0, currentCamHeading)

    -- Set camera FOV
    SetCamFov(camera, currentFov)

    -- Debug message displaying updated camera settings
    customDebug("^5[DEBUG] Camera updated:", json.encode({
      position = vector3(cameraX, cameraY, cameraZ),
      heading = currentCamHeading,
      fov = currentFov
    }))
  end

  -- Initial camera update
  updateCamera()

  -- Activate the camera
  SetCamActive(camera, true)
  RenderScriptCams(true, true, 0, true, true)

  -- Debug message indicating camera activation
  customDebug("^3[DEBUG] Camera activated and rendering")

  -- Wait for a short duration
  Wait(500)

  -- Display instructions to the user
  local instructionText = "[\226\134\145\226\134\147] Distance - [\226\134\144\226\134\146] Rotate (A/D) - [Scroll] FOV - [Shift + Scroll] Height - [E] Confirm"
  SendNUIMessage({
    action = "drawtext",
    type = "show",
    content = instructionText
  })

  -- Create a thread to handle camera adjustments and confirmation
  CreateThread(function()
    while true do
      -- Adjust camera height
      if IsControlPressed(0, 21) then
        if IsControlJustReleased(0, 241) then
          currentHeightOffset = currentHeightOffset + 0.1
          customDebug("^5[DEBUG] Height increased:", currentHeightOffset)
        elseif IsControlJustReleased(0, 242) then
          currentHeightOffset = currentHeightOffset - 0.1
          customDebug("^5[DEBUG] Height decreased:", currentHeightOffset)
        end
      else
        -- Adjust camera FOV
        if IsControlJustReleased(0, 241) then
          currentFov = math.min(currentFov + 2.0, 90.0)
          customDebug("^5[DEBUG] FOV increased:", currentFov)
        elseif IsControlJustReleased(0, 242) then
          currentFov = math.max(currentFov - 2.0, 10.0)
          customDebug("^5[DEBUG] FOV decreased:", currentFov)
        end
      end

      -- Adjust camera distance
      if IsControlPressed(0, 172) then
        currentDistance = currentDistance + 0.1
        customDebug("^5[DEBUG] Distance increased:", currentDistance)
      end

      if IsControlPressed(0, 173) then
        currentDistance = currentDistance - 0.1
        customDebug("^5[DEBUG] Distance decreased:", currentDistance)
      end

      -- Adjust camera heading
      if IsControlPressed(0, 34) then
        currentCamHeading = currentCamHeading + 2.0
        customDebug("^5[DEBUG] Camera heading increased:", currentCamHeading)
      end

      if IsControlPressed(0, 9) then
        currentCamHeading = currentCamHeading - 2.0
        customDebug("^5[DEBUG] Camera heading decreased:", currentCamHeading)
      end

      -- Update the camera
      updateCamera()

      -- Confirm placement
      if IsControlJustReleased(0, 38) then
        local finalCameraCoords = GetCamCoord(camera)
        local finalCameraRotation = GetCamRot(camera, 2)

        -- Debug message displaying final camera settings
        customDebug("^2[DEBUG] Camera setup confirmed with final values:", json.encode({
          coords = finalCameraCoords,
          rotation = finalCameraRotation,
          fov = currentFov
        }))

        -- Debug message displaying the point the camera was looking at
        customDebug("^2[DEBUG] Camera was pointing at during setup:", houseCoords.x, houseCoords.y, houseCoords.z + 1.8)

        -- Hide the instruction text
        SendNUIMessage({
          action = "drawtext",
          type = "hide",
          content = instructionText
        })

        -- Deactivate and destroy the camera
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(camera, true)

        -- Debug message indicating camera destruction
        customDebug("^3[DEBUG] Camera destroyed and rendering stopped")

        -- Phase 3: Walk to dog spawn point — marker tracks player position
        FreezeEntityPosition(PlayerPedId(), false)

        SendNUIMessage({
          action  = "drawtext",
          type    = "show",
          content = "Walk to the dog spawn point  |  [E] Confirm"
        })

        -- Wait for E from camera phase to fully clear
        Wait(300)
        while IsControlPressed(0, 38) do Wait(0) end
        Wait(100)

        local spawnX, spawnY, spawnZ = 0.0, 0.0, 0.0
        local spawnDone = false
        while not spawnDone do
          Wait(0)
          local pos = GetEntityCoords(PlayerPedId())
          spawnX = pos.x
          spawnY = pos.y
          spawnZ = pos.z

          DrawMarker(1, spawnX, spawnY, spawnZ,
            0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
            1.5, 1.5, 0.4,
            255, 165, 0, 180,
            false, false, 2, false, false, false, false)

          if IsControlJustPressed(0, 38) then
            spawnDone = true
          end
        end

        SendNUIMessage({ action = "drawtext", type = "hide", content = "" })

        -- Prepare data to be sent to the server
        local dogHouseData = {}
        dogHouseData.name = name
        dogHouseData.minimumgrade = minimumGrade
        dogHouseData.prop = prop

        dogHouseData.coords = {
          x = houseCoords.x,
          y = houseCoords.y,
          z = houseCoords.z + 1,
          heading = houseHeading
        }

        dogHouseData.dogSpawn = {
          x = spawnX,
          y = spawnY,
          z = spawnZ,
          heading = dogHeading
        }

        dogHouseData.camera = {
          x = finalCameraCoords.x,
          y = finalCameraCoords.y,
          z = finalCameraCoords.z,
          rotZ = finalCameraRotation.z,
          fov = currentFov,
          targetX = houseCoords.x,
          targetY = houseCoords.y,
          targetZ = houseCoords.z + 1.8
        }

        dogHouseData.jobs = jobs

        customDebug("^6[DEBUG] Final data saved to server:", json.encode(dogHouseData))

        -- Save the dog house to the database
        TriggerServerEvent("evo-k9:server:SaveDogHouse", dogHouseData)

        -- Clean up the temporary placement prop (if provided)
        if housePropEntity and DoesEntityExist(housePropEntity) then
            DeleteEntity(housePropEntity)
        end
        break
      end

      -- Wait for a short duration
      Wait(0)
    end
  end)
end

-- Function to start the camera setup
local function StartCameraSetup(houseData)
  local cameraData = houseData.camera
  local encodedCameraData = json.encode(cameraData)
  TriggerServerEvent("evo-k9:server:SaveDogHouse", encodedCameraData, cameraData.x, cameraData.y, cameraData.z)

  if DoesEntityExist(houseData.houseProp) then
    DeleteEntity(houseData.houseProp)
    customDebug("^3[DEBUG] House prop deleted")
  end

  if DoesEntityExist(houseData.previewDog) then
    DeleteEntity(houseData.previewDog)
    customDebug("^3[DEBUG] Preview dog deleted")
  end
end

-- Register a net event to receive house data
RegisterNetEvent("evo-k9:receiveHouses")
AddEventHandler("evo-k9:receiveHouses", function(houseData)
  local jobList = {}
  for jobName, jobConfig in pairs(Config.Jobs) do
    table.insert(jobList, {
      name = jobName,
      label = jobConfig.label,
      icon = jobConfig.icon,
      color = jobConfig.color
    })
  end

  local houseList = {}
  for houseId, house in pairs(houseData) do
    table.insert(houseList, {
      name = house.name,
      jobs = house.jobs,
      id = house.id
    })
    customDebug("^2[DEBUG] House added to list:", house.name, "with jobs:", json.encode(house.jobs))
  end

  SendNUIMessage({
    action = "developershow",
    jobs = jobList,
    houses = houseList
  })

  SetNuiFocus(true, true)
end)

-- Register a NUI callback to delete a house
RegisterNUICallback("deletehousedev", function(data, cb)
  local houseId = data.houseId
  TriggerServerEvent("evo-k9:server:DeleteDogHouse", houseId)
  SetNuiFocus(false, false)
end)

-- Register a NUI callback to manage a dog
RegisterNUICallback("managedogdev", function(data, cb)
  TriggerServerEvent("evo-k9:server:ManageDogDev", data)
end)

-- Register a NUI callback to edit a dog
RegisterNUICallback("editdogdev", function(data, cb)
  local dogId = data.dogid
  TriggerServerEvent("evo-k9:server:EditDogDev", dogId)
  customDebug("^3[DEBUG] Edit dog request sent for dog ID:", dogId)
end)

-- Register a net event to open the dog edit menu
RegisterNetEvent("evo-k9:client:OpenDogEditMenuDev")
AddEventHandler("evo-k9:client:OpenDogEditMenuDev", function(dogData)
  customDebug("^3[DEBUG] Opening dog edit menu with data:", json.encode(dogData))
  SendNUIMessage({
    action = "dogEditDev",
    dog = dogData
  })
  SetNuiFocus(true, true)
end)

-- Register a NUI callback to save the dog edit menu
RegisterNUICallback("SaveDogEditMenu", function(data, cb)
  local dogData = {}
  dogData.id = data.id
  dogData.name = data.name
  dogData.attack = math.min(data.attack, 100)
  dogData.defence = math.min(data.defence, 100)
  dogData.stamina = math.min(data.stamina, 100)
  dogData.smell = math.min(data.smell, 100)

  customDebug("^3[DEBUG] Saving dog edit with data:", json.encode(dogData))
  TriggerServerEvent("evo-k9:server:SaveDogEditDev", dogData)

  cb({ success = true })
end)

-- Register a NUI callback to revive or delete a dog
RegisterNUICallback("ReviveorDeleteDogEditDev", function(data, cb)
  local dogId = data.dogid
  local action = data.action

  if "revive" == action then
    TriggerServerEvent("evo-k9:server:ReviveorDeleteDogEditDev", dogId, action)
    TriggerEvent("evo-k9:revivedog")
    customDebug("^3[DEBUG] Revive dog request sent for dog ID:", dogId)
  elseif "delete" == action then
    TriggerServerEvent("evo-k9:server:ReviveorDeleteDogEditDev", dogId, action)
    customDebug("^3[DEBUG] Delete dog request sent for dog ID:", dogId)
  end

  cb({ success = true })
end)

-- Register a net event to send the dog list
RegisterNetEvent("evo-k9:client:SendDogListDev")
AddEventHandler("evo-k9:client:SendDogListDev", function(dogList)
  SendNUIMessage({
    action = "dogManageList",
    dogs = dogList
  })
  SetNuiFocus(true, true)
end)


-- End of file cleanup
