-- Resolve the active K9 ped from the global state populated by client.lua's
-- spawn flow. Defined as a global so every callsite below works regardless
-- of declaration order. (The previous version was a local that called
-- exports["evo-k9"]:GetDogPed() — that was both a bad resource name and a
-- forward-reference, which is why training callbacks crashed with
-- "attempt to call a nil value (global 'GetDogPed')".)
function GetDogPed()
  if dogEntity and DoesEntityExist(dogEntity) then
    return dogEntity
  end
  if dogNetworkId and dogNetworkId ~= 0 then
    local ent = NetworkGetEntityFromNetworkId(dogNetworkId)
    if ent and ent ~= 0 and DoesEntityExist(ent) then
      return ent
    end
  end
  return nil
end

-- Function to generate a table of vector3 coordinates
generateConePositions = function(coneCount)
  local conePositions = {}
  local index = 1
  local increment = coneCount
  local start = 1

  for i = start, increment, 1 do
    local pos = vector3
    local x = i * 10.0
    local y = 0.0
    local z = 0.0
    pos = vector3(x, y, z)
    table.insert(conePositions, pos)
  end
  return conePositions
end

local registerNetEvent = RegisterNetEvent
local staminaTrainEvent = "evo-k9:client:staminatrain"

-- Event handler for stamina training
staminaTrainHandler = function()
  local playerPedGetter = GetPlayerPed
  local playerId = -1
  local playerPed = playerPedGetter(playerId)
  local entityCoordsGetter = GetEntityCoords
  local playerCoords = entityCoordsGetter(playerPed)
  local dogPedGetter = GetDogPed
  local dogPed = dogPedGetter()
  local hashKeyGetter = GetHashKey
  local coneModel = "prop_roadcone02a"
  local coneHashKey = hashKeyGetter(coneModel)

  -- Function to get the number of cones from user input
  local getConeCount = function()
    local inputDialogGetter = getInputDialog
    local translatedTitle = _U("cones_k9_dog_title")
    local translatedLabel = _U("cones_amount_label")
    local prompt = "Enter the number of cones (1-4)"
    local inputType = "number"
    local coneCount = inputDialogGetter(translatedTitle, translatedLabel, prompt, inputType)

    if coneCount then
      local numberConverter = tonumber
      local coneCountNumber = numberConverter(coneCount)

      if coneCountNumber and coneCountNumber >= 1 and coneCountNumber <= 4 then
        return coneCountNumber
      else
        local customNotifySender = CustomNotify
        local translatedMessage = _U("cone_number_message")
        local notificationType = "error"
        local displayTime = 2000
        customNotifySender(translatedMessage, notificationType, displayTime)
        return getConeCount()
      end
    else
      return nil
    end
  end

  local coneCount = getConeCount()
  if not coneCount then
    return
  end

  local conePositionsGenerator = generateConePositions
  local conePositions = conePositionsGenerator(coneCount)

  local modelRequest = RequestModel
  local coneModelHash = coneHashKey
  modelRequest(coneModelHash)

  while true do
    local modelLoadedChecker = HasModelLoaded
    local coneModelHashCheck = coneHashKey
    local isModelLoaded = modelLoadedChecker(coneModelHashCheck)
    if isModelLoaded then
      break
    end
    local waitFunction = Wait
    local waitTime = 10
    waitFunction(waitTime)
  end

  local coneEntities = {}
  local startIndex = 1
  local endIndex = #conePositions
  local incrementStep = 1

  for i = startIndex, endIndex, incrementStep do
    local conePosition = conePositions[i]
    local conePositionWithOffset = playerCoords + conePosition
    local objectCreator = CreateObject
    local coneModelHashCreate = coneHashKey
    local x = conePositionWithOffset.x
    local y = conePositionWithOffset.y
    local z = conePositionWithOffset.z
    local isStatic = true
    local isNetworked = false
    local collision = false
    local coneEntity = objectCreator(coneModelHashCreate, x, y, z, isStatic, isNetworked, collision)
    local groundProperlyPlacer = PlaceObjectOnGroundProperly
    local coneEntityToPlace = coneEntity
    groundProperlyPlacer(coneEntityToPlace)
    local tableInserter = table.insert
    local coneEntitiesTable = coneEntities
    local coneEntityToAdd = coneEntity
    tableInserter(coneEntitiesTable, coneEntityToAdd)
  end

  -- Function to handle dog movement and cleanup
  local handleDogMovement = function(dogPed, conePositions)
    local threadCreator = Citizen.CreateThread

    local function dogMovementThread()
      local index = 1
      local coneCount = #conePositions

      while index <= coneCount do
        local conePosition = conePositions[index]
        local taskGoToCoord = TaskGoToCoordAnyMeans
        local dogPedToMove = dogPed
        local x = conePosition.x
        local y = conePosition.y
        local z = conePosition.z
        local speed = 5.5
        local unknown1 = 0
        local unknown2 = 0
        local flags = 786603
        local unknown3 = 0
        taskGoToCoord(dogPedToMove, x, y, z, speed, unknown1, unknown2, flags, unknown3)
        local waitFunction = Citizen.Wait
        local waitTime = 3000
        waitFunction(waitTime)
        index = index + 1
      end

      local k9AttackorFollowSetter = K9AttackorFollow
      local followValue = false
      k9AttackorFollowSetter(followValue)

      local entityDeleter = DeleteEntity
      for i, coneEntity in pairs(coneEntities) do
        entityDeleter(coneEntity)
      end

      local clearPedTasks = ClearPedTasks
      local dogPedToClear = dogPed
      clearPedTasks(dogPedToClear)
    end

    threadCreator(dogMovementThread)
  end

  local staminaPositions = {}
  local startIndexStamina = 1
  local endIndexStamina = #conePositions
  local incrementStepStamina = 1

  for i = startIndexStamina, endIndexStamina, incrementStepStamina do
    local isEven = i % 2
    local offset = 0
    if 0 == isEven then
      offset = -1.0
    else
      offset = 1.0
    end

    local tableInserter = table.insert
    local staminaPositionsTable = staminaPositions
    local vector3Creator = vector3
    local x = playerCoords.x
    local xOffset = i * 10.0
    local xWithOffset = x + xOffset
    local y = playerCoords.y
    local yWithOffset = y + offset
    local z = playerCoords.z
    local staminaPosition = vector3Creator(xWithOffset, yWithOffset, z)
    tableInserter(staminaPositionsTable, staminaPosition)
  end

  local startIndexStaminaReverse = #conePositions - 1
  local endIndexStaminaReverse = 1
  local incrementStepStaminaReverse = -1

  for i = startIndexStaminaReverse, endIndexStaminaReverse, incrementStepStaminaReverse do
    local isEven = i % 2
    local offset = 0
    if 0 == isEven then
      offset = 1.0
    else
      offset = -1.0
    end

    local tableInserter = table.insert
    local staminaPositionsTable = staminaPositions
    local vector3Creator = vector3
    local x = playerCoords.x
    local xOffset = i * 10.0
    local xWithOffset = x + xOffset
    local y = playerCoords.y
    local yWithOffset = y + offset
    local z = playerCoords.z
    local staminaPosition = vector3Creator(xWithOffset, yWithOffset, z)
    tableInserter(staminaPositionsTable, staminaPosition)
  end

  local staminaIncreaseAmount = Config.Amount.increasestamina
  local evoK9Exports = exports["evo-k9-v3"]
  local handleDogAttribute = evoK9Exports.HandleDogAttribute
  local increaseAction = "increase"
  local staminaAttribute = "stamina"
  handleDogAttribute(evoK9Exports, increaseAction, staminaAttribute, staminaIncreaseAmount)

  local customNotifySender = CustomNotify
  local translatedMessage = _U("stamina_increased_message")
  local notificationType = "success"
  local displayTime = 2000
  customNotifySender(translatedMessage, notificationType, displayTime)

  local dogMovementHandler = handleDogMovement
  local dogPedToMove = dogPed
  local staminaPositionsToUse = staminaPositions
  dogMovementHandler(dogPedToMove, staminaPositionsToUse)
end

registerNetEvent(staminaTrainEvent, staminaTrainHandler)

-- Function to get the number of targets from user input
getTargetCount = function()
  local inputDialogGetter = getInputDialog
  local title = "Create Your K9 Dog"
  local label = "Targets Amount (2-10)"
  local prompt = "Enter the number of targets (2-10)"
  local inputType = "number"
  local targetCount = inputDialogGetter(title, label, prompt, inputType)

  if targetCount then
    local numberConverter = tonumber
    local targetCountNumber = numberConverter(targetCount)

    if targetCountNumber and targetCountNumber >= 2 and targetCountNumber <= 10 then
      return targetCountNumber
    else
      local customNotifySender = CustomNotify
      local translatedMessage = _U("target_number_message")
      local notificationType = "error"
      local displayTime = 2000
      customNotifySender(translatedMessage, notificationType, displayTime)
      return getTargetCount()
    end
  else
    return nil
  end
end

local registerNetEventAttack = RegisterNetEvent
local attackTrainEvent = "evo-k9:client:attacktrain"

-- Event handler for attack training
attackTrainHandler = function()
  local playerPedGetter = GetPlayerPed
  local playerId = -1
  local playerPed = playerPedGetter(playerId)
  local entityCoordsGetter = GetEntityCoords
  local playerCoords = entityCoordsGetter(playerPed)
  local dogPedGetter = GetDogPed
  local dogPed = dogPedGetter()
  local targetCountGetter = getTargetCount
  local targetCount = targetCountGetter()

  if not targetCount then
    return
  end

  local modelRequest = RequestModel
  local hashKeyGetter = GetHashKey
  local dummyModel = "evok9_dummy"
  local dummyHashKey = hashKeyGetter(dummyModel)
  modelRequest(dummyHashKey)

  while true do
    local modelLoadedChecker = HasModelLoaded
    local dummyModelHashCheck = dummyHashKey
    local isModelLoaded = modelLoadedChecker(dummyModelHashCheck)
    if isModelLoaded then
      break
    end
    local waitFunction = Citizen.Wait
    local waitTime = 0
    waitFunction(waitTime)
  end

  local targetEntities = {}
  local startIndex = 1
  local endIndex = targetCount
  local incrementStep = 1

  for i = startIndex, endIndex, incrementStep do
    math.randomseed(GetGameTimer())
    local randomAngle = math.random() * 2 * math.pi
    math.randomseed(GetGameTimer())
    local randomDistance = math.random() * 10
    randomDistance = 10 + randomDistance
    local vector3Creator = vector3
    local xOffset = math.cos(randomAngle) * randomDistance
    local yOffset = math.sin(randomAngle) * randomDistance
    local zOffset = 0
    local offsetVector = vector3Creator(xOffset, yOffset, zOffset)
    local targetPosition = playerCoords + offsetVector
    local groundZGetter = GetGroundZFor_3dCoord
    local x = targetPosition.x
    local y = targetPosition.y
    local z = targetPosition.z + 1000.0
    local flag = 1
    local groundZ = groundZGetter(x, y, z, flag)
    local vector3CreatorGround = vector3
    local xGround = targetPosition.x
    local yGround = targetPosition.y
    local zGround = groundZ
    local groundPosition = vector3CreatorGround(xGround, yGround, zGround)
    local targetPositionFinal = groundPosition
    local objectCreator = CreateObject
    local dummyModelHashCreate = hashKeyGetter(dummyModel)
    local xCreate = targetPositionFinal.x
    local yCreate = targetPositionFinal.y
    local zCreate = targetPositionFinal.z
    local isStatic = true
    local isNetworked = true
    local collision = true
    local targetEntity = objectCreator(dummyModelHashCreate, xCreate, yCreate, zCreate, isStatic, isNetworked, collision)
    local groundProperlyPlacer = PlaceObjectOnGroundProperly
    local targetEntityToPlace = targetEntity
    groundProperlyPlacer(targetEntityToPlace)
    local tableInserter = table.insert
    local targetEntitiesTable = targetEntities
    local targetEntityToAdd = targetEntity
    tableInserter(targetEntitiesTable, targetEntityToAdd)
  end

  local modelNoLongerNeededSetter = SetModelAsNoLongerNeeded
  local dummyModelHashNoLongerNeeded = hashKeyGetter(dummyModel)
  modelNoLongerNeededSetter(dummyModelHashNoLongerNeeded)

  local animDictRequest = RequestAnimDict
  local animDict = "creatures@rottweiler@melee@streamed_taunts@"
  animDictRequest(animDict)

  while true do
    local animDictLoadedChecker = HasAnimDictLoaded
    local animDictCheck = "creatures@rottweiler@melee@streamed_taunts@"
    local isAnimDictLoaded = animDictLoadedChecker(animDictCheck)
    if isAnimDictLoaded then
      break
    end
    local waitFunction = Citizen.Wait
    local waitTime = 0
    waitFunction(waitTime)
  end

  local taskPlayAnim = TaskPlayAnim
  local dogPedAnim = dogPed
  local animDictPlay = "creatures@rottweiler@melee@streamed_taunts@"
  local animName = "taunt_02"
  local speed = 8.0
  local speedMultiplier = -8.0
  local duration = -1
  local flag = 1
  local blendInSpeed = 0
  local isNetworked = false
  local isLooped = false
  local p8 = false
  taskPlayAnim(dogPedAnim, animDictPlay, animName, speed, speedMultiplier, duration, flag, blendInSpeed, isNetworked, isLooped, p8)

  local waitFunctionAnim = Citizen.Wait
  local waitTimeAnim = 5000
  waitFunctionAnim(waitTimeAnim)

  local evoK9Exports = exports["evo-k9-v3"]
  local handleDogAttribute = evoK9Exports.HandleDogAttribute
  local getAction = "get"
  local attackAttribute = "attack"
  local attackSkill = handleDogAttribute(evoK9Exports, getAction, attackAttribute)

  for i, targetEntity in ipairs(targetEntities) do
    local entityCoordsGetterTarget = GetEntityCoords
    local targetCoords = entityCoordsGetterTarget(targetEntity)
    local taskGoToCoord = TaskGoToCoordAnyMeans
    local dogPedToMove = dogPed
    local x = targetCoords.x
    local y = targetCoords.y
    local z = targetCoords.z
    local speed = 10.0
    local unknown1 = 0
    local unknown2 = 0
    local flags = 786603
    local unknown3 = 3212836864
    taskGoToCoord(dogPedToMove, x, y, z, speed, unknown1, unknown2, flags, unknown3)

    while true do
      local entityCoordsGetterDog = GetEntityCoords
      local dogCoords = entityCoordsGetterDog(dogPed)
      local distance = dogCoords - targetCoords
      local distanceMagnitude = #distance
      if distanceMagnitude < 2.0 then
        break
      end
      local waitFunction = Citizen.Wait
      local waitTime = 100
      waitFunction(waitTime)
    end

    local clearPedTasksImmediately = ClearPedTasksImmediately
    local dogPedToClear = dogPed
    clearPedTasksImmediately(dogPedToClear)

    if attackSkill >= 40 then
      local entityCoordsGetterTargetFinal = GetEntityCoords
      local targetCoordsFinal = entityCoordsGetterTargetFinal(targetEntity)
      local entityRotationGetter = GetEntityRotation
      local targetRotation = entityRotationGetter(targetEntity)
      local entityCoordsSetter = SetEntityCoords
      local xFinal = targetCoordsFinal.x
      local yFinal = targetCoordsFinal.y
      local zFinal = targetCoordsFinal.z - 0.7
      entityCoordsSetter(targetEntity, xFinal, yFinal, zFinal)
      local entityRotationSetter = SetEntityRotation
      local xRotation = targetRotation.x - 90.0
      local yRotation = targetRotation.y
      local zRotation = targetRotation.z
      local rotationOrder = 2
      local p5 = true
      entityRotationSetter(targetEntity, xRotation, yRotation, zRotation, rotationOrder, p5)
    else
      local customNotifySender = CustomNotify
      local translatedMessage = _U("attack_skill_low_message")
      local notificationType = "error"
      local displayTime = 2000
      customNotifySender(translatedMessage, notificationType, displayTime)
    end

    local waitFunctionAttack = Citizen.Wait
    local waitTimeAttack = 2000
    waitFunctionAttack(waitTimeAttack)
  end

  local attackIncreaseAmount = Config.Amount.increaseattack
  local evoK9ExportsAttack = exports["evo-k9-v3"]
  local handleDogAttributeAttack = evoK9ExportsAttack.HandleDogAttribute
  local increaseActionAttack = "increase"
  local attackAttributeAttack = "attack"
  handleDogAttributeAttack(evoK9ExportsAttack, increaseActionAttack, attackAttributeAttack, attackIncreaseAmount)

  local customNotifySenderAttack = CustomNotify
  local translatedMessageAttack = _U("attack_increased_message")
  local notificationTypeAttack = "success"
  local displayTimeAttack = 2000
  customNotifySenderAttack(translatedMessageAttack, notificationTypeAttack, displayTimeAttack)
end

registerNetEventAttack(attackTrainEvent, attackTrainHandler)
-- Event handler for planting weed
RegisterNetEvent("evo-k9:client:plantweed", function()
  PlantWeed()
end)

function PlantWeed()
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)

  local animDict = "random@burial"
  local animName = "a_burial"
  local shovelProp = "prop_tool_shovel"
  local dirtProp = "prop_ld_shovel_dirt"

  RequestAnimDict(animDict)
  while true do
    if HasAnimDictLoaded(animDict) then
      break
    end
    Wait(100)
  end

  local shovelObject = CreateObject(GetHashKey(shovelProp), playerCoords.x, playerCoords.y, playerCoords.z, true, true, true)
  AttachEntityToEntity(shovelObject, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.24, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

  local dirtObject = CreateObject(GetHashKey(dirtProp), playerCoords.x, playerCoords.y, playerCoords.z, true, true, true)
  AttachEntityToEntity(dirtObject, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.24, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

  TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
  Citizen.Wait(5000)
  ClearPedTasks(playerPed)
  DeleteObject(shovelObject)
  DeleteObject(dirtObject)

  CustomNotify(_U("weed_planted_message"), "success", 2000)
  Wait(1000)
end

-- Command to start the K9 search for weed
RegisterCommand("k9searchforweedtrain", function()
  if not weedPlantCoords then
    CustomNotify(_U("no_weed_planted_message"), "error", 2000)
    return
  end

  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local searchCoords = {}

  for i = 1, 8, 1 do
    local randomX = math.random(-20, 20)
    local randomY = math.random(-20, 20)
    local searchCoord = vector3(playerCoords.x + randomX, playerCoords.y + randomY, playerCoords.z)
    table.insert(searchCoords, searchCoord)
  end

  table.insert(searchCoords, math.random(1, #searchCoords + 1), weedPlantCoords)
  StartK9Search(searchCoords)
end, false)

local isTrainerSpawned = false

-- Function to start the K9 search
function StartK9Search(searchCoords)
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local dogPed = GetDogPed()

  local animDict = "creatures@rottweiler@amb@world_dog_sitting@base"
  local animName = "base"

  RequestAnimDict(animDict)
  while true do
    if HasAnimDictLoaded(animDict) then
      break
    end
    Wait(100)
  end

  Citizen.CreateThread(function()
    local foundWeed = false
    local dogSmell = exports["evo-k9-v3"]:HandleDogAttribute("get", "smell")

    for i, coord in ipairs(searchCoords) do
      if dogSmell < 40 then
        local distanceToWeed = # (coord - weedPlantCoords)
        if distanceToWeed < 2.0 then
          CustomNotify(_U("trouble_tracking_weed_message"), "error", 2000)
          Wait(2000)
        end
      else
        TaskGoToCoordAnyMeans(dogPed, coord.x, coord.y, coord.z, 6.0, 0, 0, 786603, 3212836864)
        while true do
          local distance = GetDistanceBetweenCoords(GetEntityCoords(dogPed), coord.x, coord.y, coord.z, true)
          if not (distance > 2.0) then
            break
          end
          Wait(100)
        end

        local distanceToWeed = # (coord - weedPlantCoords)
        if distanceToWeed < 2.0 and dogSmell >= 40 then
          local chanceToFind = 30
          if dogSmell >= 60 then
            chanceToFind = math.random(60, 100)
          end
          if dogSmell >= 70 then
            chanceToFind = math.random(70, 100)
          end
          if dogSmell >= 80 then
            chanceToFind = math.random(80, 100)
          end
          if dogSmell >= 90 then
            chanceToFind = math.random(95, 100)
          end

          if chanceToFind >= math.random(1, 100) then
            TaskPlayAnim(dogPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
            foundWeed = true
            break
          end
        end
        Wait(2000)
      end
    end

    if foundWeed then
      local foundWeedIncrease = Config.Amount.foundweedincrease
      exports["evo-k9-v3"]:HandleDogAttribute("increase", "smell", foundWeedIncrease)
      CustomNotify(_U("found_weed_message"), "success", 2000)
    else
      local notFoundWeedIncrease = Config.Amount.notfoundweedincrease
      exports["evo-k9-v3"]:HandleDogAttribute("increase", "smell", notFoundWeedIncrease)
      CustomNotify(_U("weed_not_found_message"), "error", 2000)
    end

    following = false
    weedPlantCoords = nil
  end)
end

local weedPlantCoords = false
local trainCoords = Config.GetTrainCoords()
local trainHeading = Config.GetTrainHeading()
local trainerModel = Config.Train.pedModel
local trainerPed = nil
local k9TrainTargets = {}

-- Create thread to spawn trainer
CreateThread(function()
  print("^3[TRAIN-DEBUG] Trainer spawn thread started. trainCoords=" .. tostring(trainCoords) .. " trainerModel=" .. tostring(trainerModel))
  while true do
    Wait(1000)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local distanceToTrainCoords = # (playerCoords - trainCoords)
    local pedDistance = Config.Train.peddistance

    if distanceToTrainCoords < pedDistance then
      if not isTrainerSpawned then
        print(string.format("^2[TRAIN-DEBUG] Spawning trainer (dist=%.2f, threshold=%.2f)", distanceToTrainCoords, pedDistance))
        LoadModel(trainerModel)
        print("^2[TRAIN-DEBUG] Spawning trainer at: " .. tostring(trainCoords.x) .. ", " .. tostring(trainCoords.y) .. ", " .. tostring(trainCoords.z))
        trainerPed = CreatePed(0, GetHashKey(trainerModel), trainCoords.x, trainCoords.y, trainCoords.z, trainHeading, false, false)
        -- Wait a frame so the entity is fully created before we attach a target zone
        Wait(100)
        SetEntityHeading(trainerPed, trainHeading)
        FreezeEntityPosition(trainerPed, true)
        SetEntityInvincible(trainerPed, true)
        SetBlockingOfNonTemporaryEvents(trainerPed, true)
        PlayTrainerAnimation(trainerPed)
        isTrainerSpawned = true
        k9TrainTargets[1] = trainerPed
        AddK9TrainTarget(trainerPed)
      end
    end

    -- Despawn well outside the spawn radius so we don't get a flicker loop
    -- when the player walks back and forth right at the boundary
    -- (used to be 25m which is below the 30m spawn threshold and caused a
    -- continuous spawn/despawn cycle).
    if distanceToTrainCoords > pedDistance + 20.0 then
      if isTrainerSpawned then
        if trainerPed and DoesEntityExist(trainerPed) then
          RemoveEntityTarget(trainerPed)
          DeleteEntity(trainerPed)
        end
        trainerPed = nil
        k9TrainTargets[1] = nil
        isTrainerSpawned = false
      end
    end
  end
end)

-- Function to load a model
function LoadModel(model)
  RequestModel(model)
  while true do
    if HasModelLoaded(model) then
      break
    end
    Wait(0)
  end
end

-- Event handler for opening the dog training menu
RegisterNetEvent("evo-k9:client:TrainDogMenu", function()
  OpenDogTrainingMenu()
end)
function OpenDogTrainingMenu()
  if trainerPed then
    local trainerCoords = GetEntityCoords(trainerPed)
    local forwardVector = GetEntityForwardVector(trainerPed)
    local cameraPosition = trainerCoords + (forwardVector * 2.2)
    local offset = vector3(0.0, 0.0, 0.6)
    cameraPosition = cameraPosition + offset

    local camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(camera, cameraPosition.x, cameraPosition.y, cameraPosition.z)
    PointCamAtCoord(camera, trainerCoords.x, trainerCoords.y, trainerCoords.z + 0.6)
    SetCamFov(camera, 20.0)
    RenderScriptCams(true, true, 500, true, true)
  end

  -- Use the action name the NUI script.js actually listens for ("showtrain"
  -- — the previous "showtrainmenu" was silently ignored). Also grab focus
  -- so the player can interact with the training UI.
  SendNUIMessage({
    action = "showtrain"
  })
  SetNuiFocus(true, true)
end

-- Function to play the trainer animation
function PlayTrainerAnimation(ped)
  -- Use a scenario instead of a custom anim dict — scenarios always exist,
  -- there's no "dict failed to load" path, and the result looks like a
  -- proper standing-around-talking idle.
  TaskStartScenarioInPlace(ped, "WORLD_HUMAN_GUARD_STAND", 0, true)
end

-- Event handler for closing the NUI menu
RegisterNUICallback("close", function(data, cb)
  RenderScriptCams(false, true, 300, true, true)
  SetNuiFocus(false, false)
  cb("ok")
end)

-- Event handler for training the dog
RegisterNUICallback("train", function(data, cb)
  local dogPed = GetDogPed()
  local trainerPed = k9TrainTargets[1]

  if not trainerPed then
    CustomNotify(_U("no_trainer_nearby_message"), "error", 2000)
    cb("ok")
    return
  end

  local trainerCoords = GetEntityCoords(trainerPed)
  TaskGoToCoordAnyMeans(dogPed, trainerCoords.x, trainerCoords.y, trainerCoords.z, 1.0, 0, 0, 786603, 3212836864)
  Wait(2000)

  local animDict = "anim@amb@dog@cane_corso@owner@ball_fetch_a"
  local animName = "throw"

  RequestAnimDict(animDict)
  while true do
    if HasAnimDictLoaded(animDict) then
      break
    end
    Wait(100)
  end

  TaskPlayAnim(trainerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
  Wait(1000)

  local ballModel = "prop_tennis_ball"
  LoadModel(ballModel)
  local ballObject = CreateObject(GetHashKey(ballModel), trainerCoords.x, trainerCoords.y, trainerCoords.z + 1.0, true, true, true)

  local forwardVector = GetEntityForwardVector(trainerPed)
  local ballDestination = trainerCoords + (forwardVector * 10.0)
  ApplyImpulseToEntity(ballObject, 1, 0.0, 0.0, 0.0, forwardVector.x, forwardVector.y, 0.5, 0.0, false)
  Wait(1000)

  TaskGoToCoordAnyMeans(dogPed, ballDestination.x, ballDestination.y, ballDestination.z, 1.0, 0, 0, 786603, 3212836864)
  Wait(3000)

  local animDict2 = "anim@amb@dog@cane_corso@owner@ball_fetch_a"
  local animName2 = "dog_get_ball"

  RequestAnimDict(animDict2)
  while true do
    if HasAnimDictLoaded(animDict2) then
      break
    end
    Wait(100)
  end

  TaskPlayAnim(dogPed, animDict2, animName2, 8.0, -8.0, -1, 1, 0, false, false, false)
  Wait(2000)

  TaskGoToCoordAnyMeans(dogPed, trainerCoords.x, trainerCoords.y, trainerCoords.z, 1.0, 0, 0, 786603, 3212836864)
  Wait(3000)

  DeleteObject(ballObject)
  CustomNotify(_U("dog_trained_message"), "success", 2000)

  local trainIncrease = Config.Amount.trainincrease
  exports["evo-k9-v3"]:HandleDogAttribute("increase", "train", trainIncrease)
  cb("ok")
end)

-- Exported function to get the K9 training targets
exports("GetK9TrainTarget", function()
  return k9TrainTargets
end)
-- Function to print debug messages with a prefix
function customDebug(...)
  print("[K9-DEBUG] " .. table.concat({...}, " "))
end

-- Function to set the NUI focus
function setNuiFocus(showCursor)
  SetNuiFocus(showCursor, showCursor)
end

-- Event handler for "k9:toggleNui"
RegisterNetEvent("k9:toggleNui")
AddEventHandler("k9:toggleNui", function(show)
  SetNuiFocus(show, show)
end)

-- Function to toggle the NUI visibility
function toggleNui(show)
  SetNuiFocus(show, show)
end
-- Event handler for "k9:attackCrowdDrill"
RegisterNetEvent("k9:attackCrowdDrill", function()
  attackCrowdDrill()
end)

function attackCrowdDrill()
  local dogPed, dogInfo, targetEntities = GetDogPed(), GetDogInfo(), {}

  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local dogCoords = GetEntityCoords(dogPed)
  local numberOfTargets = math.random(2, 5)
  customDebug("[K9] Attack crowd drill - spawning " .. numberOfTargets .. " targets")

  -- Request the dummy model
  local dummyModelHash = GetHashKey("evok9_dummy")
  RequestModel(dummyModelHash)

  -- Wait for the model to load
  while not HasModelLoaded(dummyModelHash) do
    Wait(10)
  end

  local spawnPoints = nil
  if Config.Map.type == "windfarm" then
    spawnPoints = {
      vector2(2449.76, 1592.02),
      vector2(2449.36, 1570.24),
      vector2(2436.15, 1570.63),
      vector2(2436.1, 1594.98)
    }
  elseif Config.Map.type == "airbase" then
    spawnPoints = {
      vector2(-1890.65, 3319.27),
      vector2(-1912.92, 3332.4),
      vector2(-1885.05, 3329.11),
      vector2(-1907.59, 3342.49)
    }
  end

  -- Function to check if a point is inside a polygon
  local function isPointInsidePolygon(point, polygon)
    local polygonLength = #polygon
    local isInside = false
    local j = polygonLength

    for i = 1, polygonLength do
      local polygonPointI = polygon[i]
      local polygonPointJ = polygon[j]

      if (polygonPointI.y < point.y and polygonPointJ.y >= point.y) or (polygonPointJ.y < point.y and polygonPointI.y >= point.y) then
        local xIntersection = polygonPointI.x + (point.y - polygonPointI.y) / (polygonPointJ.y - polygonPointI.y) * (polygonPointJ.x - polygonPointI.x)
        if xIntersection < point.x then
          isInside = not isInside
        end
      end
      j = i
    end
    return isInside
  end

  -- Function to generate a random point within the map bounds
  local function getRandomPointInMap()
    local x, y, z = nil, nil, nil

    if Config.Map.type == "windfarm" then
      x, y, z = 2442.8425, 1581.9675000000002, 32.72
    elseif Config.Map.type == "airbase" then
      x, y, z = -1899.0525, 3330.8175, 32.96
    end

    local attempts = 0
    while attempts < 100 do
      local randomXOffset = math.random(-10, 10)
      local randomYOffset = math.random(-10, 10)
      local potentialPoint = vector2(x + randomXOffset, y + randomYOffset)

      if isPointInsidePolygon(potentialPoint, spawnPoints) then
        return vector3(potentialPoint.x, potentialPoint.y, z)
      end
      attempts = attempts + 1
    end

    return vector3(x, y, z)
  end

  local maxTargets = math.max(5, numberOfTargets)

  for i = 1, maxTargets do
    local spawnCoords = getRandomPointInMap()
    local groundZ = GetGroundZFor_3dCoord(spawnCoords.x, spawnCoords.y, spawnCoords.z + 1000.0, 1)
    local spawnPosition = vector3(spawnCoords.x, spawnCoords.y, groundZ)

    local dummyObject = CreateObject(dummyModelHash, spawnPosition.x, spawnPosition.y, spawnPosition.z, true, true, true)
    PlaceObjectOnGroundProperly(dummyObject)
    table.insert(targetEntities, dummyObject)
  end

  SetModelAsNoLongerNeeded(dummyModelHash)

  -- Play an animation on the dog
  RequestAnimDict("creatures@rottweiler@melee@streamed_taunts@")
  while not HasAnimDictLoaded("creatures@rottweiler@melee@streamed_taunts@") do
    Wait(10)
  end
  TaskPlayAnim(dogPed, "creatures@rottweiler@melee@streamed_taunts@", "taunt_02", 8.0, -8.0, -1, 1, 0, false, false, false)
  Wait(3000)

  -- Get the dog's attack attribute
  local attackAttribute = exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "get", "attack")
  if not attackAttribute then
    attackAttribute = 0
  end

  local targetIndex = 0
  CreateThread(function()
    for i, targetEntity in ipairs(targetEntities) do
      local targetCoords = GetEntityCoords(targetEntity)
      local content = "Press [E] to give order the dog to attack"
      SendNUIMessage({action = "drawtext", type = "show", content = content})
      local showText = true
      while showText do
        Wait(0)
        if IsControlJustPressed(0, 38) then
          showText = false
          SendNUIMessage({action = "drawtext", type = "hide", content = content})
          TriggerServerEvent("evo-k9:server:GetAnimation", dogInfo.dogid, "owner", "order", "player")
        end
      end

      TaskGoToCoordAnyMeans(dogPed, targetCoords.x, targetCoords.y, targetCoords.z, 10.0, 0, 0, 786603, 3212836864)
      while true do
        local currentDogCoords = GetEntityCoords(dogPed)
        local distanceToTarget = #(currentDogCoords - targetCoords)
        if distanceToTarget < 2.0 then
          break
        end
        Wait(100)
      end
      ClearPedTasksImmediately(dogPed)

      if attackAttribute >= 30 then
        local targetPosition = GetEntityCoords(targetEntity)
        local targetRotation = GetEntityRotation(targetEntity)
        SetEntityCoords(targetEntity, targetPosition.x, targetPosition.y, targetPosition.z - 0.7)
        SetEntityRotation(targetEntity, targetRotation.x - 90.0, targetRotation.y, targetRotation.z, 2)

        local chance = math.random(1, 100)
        if chance <= 25 then
          local animDict = "anim@sports@ballgame@handball@"
          local animName = "idle_a"
          RequestAnimDict(animDict)
          while not HasAnimDictLoaded(animDict) do
            Wait(10)
          end
          TaskPlayAnim(targetEntity, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
          Wait(1000)
          ClearPedTasks(targetEntity)
        end
      end

      local reactionTime = math.random(1, 3)
      local reacted = false
      for i = 1, reactionTime do
        Wait(1000)
        local chance = math.random(1, 3)
        if chance == 3 then
          local animDict = "combat@knife@female_01"
          local animName = "slash"
          RequestAnimDict(animDict)
          while not HasAnimDictLoaded(animDict) do
            Wait(10)
          end
          TaskPlayAnim(targetEntity, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
          reacted = true
          break
        end
        Wait(1000)
      end

      if not reacted then
        customDebug("[K9] Dog failed to react in time.")
        ClearPedTasks(dogPed)
        TaskCombatPed(dogPed, targetEntity, 0, 16)
        ApplyDamageToPed(targetEntity, 20)
        customDebug("[K9] Dog got hit!")
      end
      Wait(10000)

      for _, entity in pairs(targetEntities) do
        DeleteEntity(entity)
      end

      SendNUIMessage({action = "drawtext", type = "hide", content = content})
    end
  end)
end
-- Event handler for "evo-k9:attacktraining"
RegisterNetEvent("evo-k9:attacktraining")
AddEventHandler("evo-k9:attacktraining", function()
  local dogPed = GetDogPed()
  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local targets = {}
  local targetCount = 0

  -- Thread for attack training logic
  CreateThread(function()
    local trainingCompleted = false
    while true do
      if trainingCompleted then
        break
      end

      Wait(0)

      -- Check if there are less than 3 targets, create more
      if #targets < 3 then
        local newTarget = CreatePed(4, "a_m_m_hillbilly_01", 2447.0, 1590.0, 32.72, 245.0, false, true)
        SetEntityInvincible(newTarget, true)
        SetBlockingOfNonTemporaryEvents(newTarget, true)
        table.insert(targets, newTarget)
      end

      -- Iterate through targets and make them attack the dog
      for i, target in ipairs(targets) do
        TaskCombat(target, dogPed, 0, 1)
      end

      -- Check if any targets have been eliminated
      for i = #targets, 1, -1 do
        local target = targets[i]
        if not DoesEntityExist(target) then
          table.remove(targets, i)
          targetCount = targetCount + 1
          CustomNotify("Target eliminated!", "success", 1500)
        else
          -- Play animation if target is still alive
          TaskPlayAnim(target, "creatures@rottweiler@melee@streamed_taunts@", "taunt_02", 8.0, -8.0, -1, 1, 0, false, false, false)
          CustomNotify(_U("attack_skill_low_message"), "error", 2000)
        end

        -- Wait if there are more targets
        if i < #targets then
          Wait(2000)
        end
      end
    end

    -- Increase dog's attack attribute based on training results
    if targetCount > 0 then
      local attackIncrease = Config.Amount.increaseattack
      if not attackIncrease then
        attackIncrease = math.random(5, 10)
      end

      exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "attack", attackIncrease)
      CustomNotify("Attack training completed! Eliminated " .. targetCount .. " targets", "success", 3000)
    else
      local attackIncrease = math.random(1, 3)
      exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "attack", attackIncrease)
      CustomNotify("Attack training completed with minimal progress", "neutral", 3000)
    end

    Wait(3000)

    -- Delete all targets
    for i, target in ipairs(targets) do
      DeleteObject(target)
    end
  end)
end)

-- Event handler for "evo-k9:attackwaypoint"
RegisterNetEvent("evo-k9:attackwaypoint")
AddEventHandler("evo-k9:attackwaypoint", function()
  local dogPed = GetDogPed()
  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local waypointCoords = nil

  -- Set waypoint coordinates based on config
  if "windfarm" == Config.Map.type then
    waypointCoords = vector3(2443.63, 1580.96, 32.72)
  elseif "airbase" == Config.Map.type then
    waypointCoords = vector3(-1888.66, 3324.7, 32.96)
  end

  local trainingAreaReached = false

  -- Thread to display distance to waypoint and trigger attack drill
  CreateThread(function()
    while true do
      if trainingAreaReached then
        break
      end

      Wait(0)

      local dogCoords = GetEntityCoords(dogPed)
      local distance = #(dogCoords - waypointCoords)
      local screenX, screenY, _ = GetScreenCoordFromWorldCoord(waypointCoords.x, waypointCoords.y, waypointCoords.z)

      if screenX then
        local roundedDistance = math.ceil(distance)
        RequestStreamedTextureDict("basejumping", false)
        DrawSprite("basejumping", "arrow_pointer", screenX, screenY - 0.015, 0.015, 0.025, 180.0, 255, 255, 0, 255)
        SetTextCentre(true)
        SetTextScale(0.0, 0.25)
        SetTextEntry("STRING")
        AddTextComponentString("Attack Training Area\n" .. roundedDistance .. "m")
        DrawText(screenX, screenY)
      end

      if distance < 1.5 then
        trainingAreaReached = true
        CustomNotify("Now go and attack the targets!", "success", 3000)
        TriggerEvent("k9:attackCrowdDrill")
      end
    end
  end)
end)

-- Event handler for "evo-k9:defencewaypoint"
RegisterNetEvent("evo-k9:defencewaypoint")
AddEventHandler("evo-k9:defencewaypoint", function()
  local dogPed = GetDogPed()
  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local waypointCoords = nil

  -- Set waypoint coordinates based on config
  if "windfarm" == Config.Map.type then
    waypointCoords = vector3(2443.63, 1580.96, 32.72)
  elseif "airbase" == Config.Map.type then
    waypointCoords = vector3(-1888.66, 3324.7, 32.96)
  end

  local trainingAreaReached = false

  -- Thread to display distance to waypoint and trigger defense drill
  CreateThread(function()
    while true do
      if trainingAreaReached then
        break
      end

      Wait(0)

      local dogCoords = GetEntityCoords(dogPed)
      local distance = #(dogCoords - waypointCoords)
      local screenX, screenY, _ = GetScreenCoordFromWorldCoord(waypointCoords.x, waypointCoords.y, waypointCoords.z)

      if screenX then
        local roundedDistance = math.ceil(distance)
        RequestStreamedTextureDict("basejumping", false)
        DrawSprite("basejumping", "arrow_pointer", screenX, screenY - 0.015, 0.015, 0.025, 180.0, 255, 255, 0, 255)
        SetTextCentre(true)
        SetTextScale(0.0, 0.25)
        SetTextEntry("STRING")
        AddTextComponentString("Defence Spot\n" .. roundedDistance .. "m")
        DrawText(screenX, screenY)
      end

      if distance < 1.5 then
        trainingAreaReached = true
        CustomNotify(_U("now_go_defend"), "success", 3000)
        TriggerEvent("k9:defenceCrowdDrill")
      end
    end
  end)
end)

-- Event handler for "evo-k9:defencewaypoint2"
RegisterNetEvent("evo-k9:defencewaypoint2")
AddEventHandler("evo-k9:defencewaypoint2", function()
  local dogPed = GetDogPed()
  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local waypointCoords = nil

  -- Set waypoint coordinates based on config
  if "windfarm" == Config.Map.type then
    waypointCoords = vector3(2436.14, 1600.25, 32.72)
  elseif "airbase" == Config.Map.type then
    waypointCoords = vector3(-1886.55, 3328.64, 32.96)
  end

  local trainingAreaReached = false

  -- Thread to display distance to waypoint and trigger defense rope drill
  CreateThread(function()
    while true do
      if trainingAreaReached then
        break
      end

      Wait(0)

      local dogCoords = GetEntityCoords(dogPed)
      local distance = #(dogCoords - waypointCoords)
      local screenX, screenY, _ = GetScreenCoordFromWorldCoord(waypointCoords.x, waypointCoords.y, waypointCoords.z)

      if screenX then
        local roundedDistance = math.ceil(distance)
        RequestStreamedTextureDict("basejumping", false)
        DrawSprite("basejumping", "arrow_pointer", screenX, screenY - 0.015, 0.015, 0.025, 180.0, 255, 255, 0, 255)
        SetTextCentre(true)
        SetTextScale(0.0, 0.25)
        SetTextEntry("STRING")
        AddTextComponentString("Defence Area 2\n" .. roundedDistance .. "m")
        DrawText(screenX, screenY)
      end

      if distance < 1.5 then
        trainingAreaReached = true
        CustomNotify("Now go to the defense position!", "success", 3000)
        TriggerEvent("k9:defenceRopeDrill")
      end
    end
  end)
end)

-- Event handler for "k9:defenceRopeDrill"
RegisterNetEvent("k9:defenceRopeDrill")
AddEventHandler("k9:defenceRopeDrill", function()
  local dogPed = GetDogPed()
  if not dogPed then
    customDebug("[K9] No dog found.")
    return
  end

  local waypointCoords = nil
  local heading = nil

  -- Set waypoint coordinates and heading based on config
  if "windfarm" == Config.Map.type then
    waypointCoords = vector3(2436.14, 1600.25, 32.72)
    heading = 180.81
  elseif "airbase" == Config.Map.type then
    waypointCoords = vector3(-1888.47, 3330.26, 32.94)
    heading = 61.57
  end

  SetEntityCoords(dogPed, waypointCoords.x, waypointCoords.y, waypointCoords.z, false, false, false, false)
  SetEntityHeading(dogPed, heading)
  ClearPedTasksImmediately(dogPed)
end)
-- This script manages dog training waypoints and interactions.

-- Function to start defence patrol training
function StartDefencePatrol(dogPed, objectEntity, ropeId)
  local patrolPoints = nil
  local mapType = Config.Map.type

  -- Define patrol points based on map type
  if mapType == "windfarm" then
    patrolPoints = {}
    local point1 = vector3(2435.8, 1570.77, 32.72)
    local point2 = vector3(2448.68, 1570.17, 32.72)
    local point3 = vector3(2448.51, 1596.15, 32.72)

    patrolPoints[1] = point1
    patrolPoints[2] = point2
    patrolPoints[3] = point3
  elseif mapType == "airbase" then
    patrolPoints = {}
    local point1 = vector3(-1905.36, 3340.49, 32.93)
    local point2 = vector3(-1910.16, 3332.68, 32.96)
    local point3 = vector3(-1891.42, 3320.75, 32.96)

    patrolPoints[1] = point1
    patrolPoints[2] = point2
    patrolPoints[3] = point3
  end

  -- Create a thread to handle patrol route
  CreateThread(function()
    for i, patrolPoint in ipairs(patrolPoints) do
      -- Task the dog to go to the patrol point
      TaskGoToCoordAnyMeans(dogPed, patrolPoint.x, patrolPoint.y, patrolPoint.z, 1.5, 0, 0, 786603, 3212836864)

      -- Create a thread to apply force to the object while moving
      CreateThread(function()
        while true do
          local forwardVector = GetEntityForwardVector(dogPed)
          ApplyForceToEntity(objectEntity, 1, forwardVector.x * 0.5, forwardVector.y * 0.5, 0.1, 0.0, 0.0, 0.0, 0, false, true, true, false, true)

          local currentCoords = GetEntityCoords(dogPed)
          local distanceToObject = currentCoords - patrolPoint
          distanceToObject = #distanceToObject

          if distanceToObject < 2.0 then
            break
          end

          Wait(500)
        end
      end)

      -- Wait until the dog reaches the patrol point
      while true do
        local currentCoords = GetEntityCoords(dogPed)
        local distanceToPoint = currentCoords - patrolPoint
        distanceToPoint = #distanceToPoint

        if distanceToPoint < 2.0 then
          break
        end

        Wait(100)
      end

      -- Make the dog stand still for a moment
      TaskStandStill(dogPed, 2000)
      Wait(2000)

      -- Notify the player that the patrol point has been reached
      CustomNotify("Patrol point " .. i .. " reached", "info", 1500)
    end

    -- Notify the player that the patrol training is complete
    CustomNotify("Defence patrol training completed!", "success", 3000)

    -- Delete the rope and object
    DeleteRope(ropeId)
    DeleteObject(objectEntity)

    -- Increase the dog's defence attribute
    local defenceIncrease = math.random(5, 10)
    exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "defence", defenceIncrease)
  end)
end

-- Function to make the dog jump forward
function DogJumpForward()
  local dogPed = GetDogPed()

  if not dogPed then
    CustomNotify(_U("no_dog_message"), "error", 2000)
    return false
  end

  local animDict = "evo_k9@animation"
  local animName = "evo_k9_jump_clip"
  local currentHeading = GetEntityHeading(dogPed)
  local currentCoords = GetEntityCoords(dogPed)

  -- Load the animation dictionary
  RequestAnimDict(animDict)
  while not HasAnimDictLoaded(animDict) do
    Wait(10)
  end

  -- Play the jump animation
  local entityCoords = GetEntityCoords(dogPed)
  local entityHeading = GetEntityHeading(dogPed)
  SetEntityHeading(dogPed, currentHeading + 180.0)
  TaskPlayAnim(dogPed, animDict, animName, 8.0, -8.0, 1667, 0, 0, false, false, false)
  Wait(1700)

  -- Calculate the new coordinates after the jump
  local headingRad = math.rad(entityHeading)
  local sinValue = math.sin(headingRad)
  local cosValue = -math.cos(headingRad)
  local newX = entityCoords.x - sinValue * 3.0
  local newY = entityCoords.y - cosValue * 3.0
  local newZ = entityCoords.z

  -- Set the dog's new coordinates
  SetEntityCoords(dogPed, newX, newY, newZ, false, false, false, false)
  SetEntityHeading(dogPed, entityHeading)

  -- Stop attacking or following
  K9AttackorFollow(false)

  return true
end

-- Variables
local isRopeAttached = false
local objectEntity = false
local ropeId = false
local waypointIndex = 0

-- Register NUI callback for starting training
RegisterNUICallback("starttraining", function(data, cb)
  -- Replace the broken RemoveCamera() call (function never defined) with
  -- direct native cleanup so the NUI callback no longer errors out.
  RenderScriptCams(false, true, 300, true, true)
  SetNuiFocus(false, false)

  local trainingType = data.type

  if trainingType == "smelling" then
    TriggerEvent("evo-k9:client:startSmellTraining")
  elseif trainingType == "stamina" then
    StartStaminaTraining()
  elseif trainingType == "attacking" then
    TriggerEvent("evo-k9:attackwaypoint")
  elseif trainingType == "defence" then
    local randomValue = math.random(1, 2)
    if randomValue == 1 then
      TriggerEvent("evo-k9:defencewaypoint2")
    else
      TriggerEvent("evo-k9:defencewaypoint2")
    end
  end
end)

-- Register net event for starting smell training
RegisterNetEvent("evo-k9:client:startSmellTraining", function()
  local dogPed = GetDogPed()

  if not dogPed then
    CustomNotify(_U("no_dog_message"), "error", 2000)
    return
  end

  StartSmellTrainingPlanting()
end)

-- Function to handle defence waypoint interaction
function DefenceWaypointInteraction(dogPed, objectEntity, ropeId)
  local objectModel = 1692612370

  -- Determine the waypoint position based on the map type
  local waypointPosition = nil
  local mapType = Config.Map.type

  if mapType == "windfarm" then
    waypointPosition = vector3(2436.04, 1604.71, 32.72)
  elseif mapType == "airbase" then
    waypointPosition = vector3(-1886.09, 3328.96, 32.94)
  end

  -- Request the object model
  RequestModel(objectModel)
  while not HasModelLoaded(objectModel) do
    Wait(10)
  end

  -- Create the object
  local objectEntity = CreateObject(objectModel, waypointPosition.x, waypointPosition.y - 0.5, waypointPosition.z, true, true, false)
  SetEntityDynamic(objectEntity, true)
  ActivatePhysics(objectEntity)
  SetEntityInvincible(objectEntity, true)
  SetBlockingOfNonTemporaryEvents(objectEntity, true)
  FreezeEntityPosition(objectEntity, false)
  Wait(200)

  -- Load rope textures and add the rope
  RopeLoadTextures()
  local ropeId = AddRope(waypointPosition.x, waypointPosition.y, waypointPosition.z + 0.5, 0.0, 0.0, 0.0, 2.0, 1, 7.0, 1.0, 0, 0, 0, 0, 0, 0)
  ActivatePhysics(objectEntity)
  SetObjectPhysicsParams(objectEntity, 50.0, -1.0, 8.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0)
  FreezeEntityPosition(objectEntity, false)

  -- Display a message to the player
  local interactionText = "Go near the dog and press [E] to attach the rope"
  SendNUIMessage({ action = "drawtext", type = "show", content = interactionText })

  -- Create a thread to handle rope attachment
  local ropeAttached = false
  CreateThread(function()
    while true do
      if ropeAttached then
        break
      end

      Wait(0)

      local playerPed = PlayerPedId()
      local playerCoords = GetEntityCoords(playerPed)
      local dogCoords = GetEntityCoords(dogPed)
      local distanceToDog = playerCoords - dogCoords
      distanceToDog = #distanceToDog

      -- Check if the player is near the dog and presses the interaction key
      if distanceToDog < 3.0 then
        if IsControlJustPressed(0, 38) then
          ropeAttached = true

          -- Hide the interaction text
          SendNUIMessage({ action = "drawtext", type = "hide", content = interactionText })

          -- Attach the entities to the rope
          AttachEntitiesToRope(ropeId, dogPed, objectEntity, GetPedBoneCoords(dogPed, 24818, 0.0, 0.0, 0.1), GetOffsetFromEntityInWorldCoords(objectEntity, 0.0, -0.4, 0.2), 5.0, 0, 0, "rope_attach_a", "rope_attach_b")

          -- Notify the player that the rope is attached
          CustomNotify("Rope attached to dog! Starting patrol route...", "success", 3000)

          -- Start the defence patrol
          StartDefencePatrol(dogPed, objectEntity, ropeId)
        end
      end
    end
  end)
end

-- Export the function
exports("StartDefencePatrol", DefenceWaypointInteraction)
-- Function to display custom notifications.
-- Routes through the framework abstraction defined in client/function.lua
-- (was: exports['okokNotify']:Alert which isn't installed on every server).
CustomNotify = function(text, notificationType, duration)
  if Framework_Notify then
    Framework_Notify(text, notificationType or "info", duration or 3000)
  else
    print(("[K9] %s: %s"):format(tostring(notificationType or "info"), tostring(text)))
  end
end

-- Function to get information about the dog
-- (Resolves via the local dogData / dogStats globals populated by client.lua's
-- spawn flow; the previous version delegated to exports["evo-k9"] which is
-- the wrong resource name and would throw at runtime.)
GetDogInfo = function()
  return dogData or dogStats or {}
end

-- (The previous local GetDogPed which delegated to exports["evo-k9"] was
-- replaced with a global definition at the top of this file.)

-- Function to start the K9 search smell training (the real implementation
-- is defined later in this file as StartSmellTrainingK9Search; this stub
-- previously delegated to exports["evo-k9"]:StartSmellTrainingK9Search()
-- which is the wrong resource name and would error at runtime. We just
-- leave it as a no-op forwarder until the real definition is loaded; the
-- later definition below overwrites this one.)
StartSmellTrainingK9Search = StartSmellTrainingK9Search or function() end

-- Function to translate text using the locales table.
-- (Was: Translate(text) — that helper doesn't exist on this code base, which
-- caused training callbacks to error out on the first localized string.)
_U = function(text, ...)
  local lang = (Config and Config.language) or "en"
  local locale = (Locales and Locales[lang]) or (Locales and Locales["en"]) or {}
  local entry = locale[text]
  if not entry then return text end
  if select("#", ...) > 0 then
    return string.format(entry, ...)
  end
  return entry
end

-- Function to handle the start of smell training
SHX13_1 = function()
  local playerPed = PlayerPedId()
  local playerCoords = GetEntityCoords(playerPed)
  local isInDigZone = IsInDigZone(playerCoords.xy)

  if not isInDigZone then
    CustomNotify("You must be in the training area to plant weed", "error", 2000)
    return
  end

  Framework_RemoveItem("k9weed", 1)

  local animDict = "random@burial"
  local animName = "a_burial"
  local shovelProp = "prop_tool_shovel"
  local dirtProp = "prop_ld_shovel_dirt"

  RequestAnimDict(animDict)
  while not HasAnimDictLoaded(animDict) do
    Wait(100)
  end

  local shovelObject = CreateObject(GetHashKey(shovelProp), playerCoords.x, playerCoords.y, playerCoords.z, true, true, true)
  AttachEntityToEntity(shovelObject, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.24, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

  local dirtObject = CreateObject(GetHashKey(dirtProp), playerCoords.x, playerCoords.y, playerCoords.z, true, true, true)
  AttachEntityToEntity(dirtObject, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.24, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

  TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
  Wait(3000)
  ClearPedTasks(playerPed)

  DeleteObject(shovelObject)
  DeleteObject(dirtObject)

  SHX2_1 = playerCoords --Preserved variable name, but it's unclear what it's used for.

  CustomNotify("Weed planted successfully! Press [H] to start dog search", "success", 3000)
end

-- Assign the function to a global variable
StartPlantingProcess = SHX13_1

-- Function to draw 3D text
DrawText3D = function(x, y, z, text)
  SetTextScale(0.35, 0.35)
  SetTextFont(4)
  SetTextProportional(1)
  SetTextColour(255, 255, 255, 215)
  SetTextEntry("STRING")
  SetTextCentre(true)
  AddTextComponentString(text)
  SetDrawOrigin(x, y, z, 0)
  DrawText(0.0, 0.0)
  ClearDrawOrigin()
end

-- Function to check if a point is within a polygon
IsInDigZone = function(point)
  local digZone = nil

  if Config.Map.type == "windfarm" then
    digZone = {
      vector2(2451.78, 1596.22),
      vector2(2450.63, 1569.42),
      vector2(2433.91, 1569.23),
      vector2(2434.58, 1595.74)
    }
  elseif Config.Map.type == "airbase" then
    digZone = {
      vector2(-1890.65, 3319.27),
      vector2(-1912.92, 3332.4),
      vector2(-1885.05, 3329.11),
      vector2(-1907.59, 3342.49)
    }
  end

  return IsPointInPoly(point, digZone)
end

-- Function to check if a point is inside a polygon
IsPointInPoly = function(point, polygon)
  local polygonLength = #polygon
  local isInside = false
  local j = polygonLength

  for i = 1, polygonLength do
    local shouldExecuteLabel27Logic = false
    
    local polyY_i = polygon[i].y
    local pointY = point.y
    if polyY_i < pointY then
      local polyY_j = polygon[j].y
      local pointY = point.y
      if polyY_j >= pointY then
        shouldExecuteLabel27Logic = true
      end
    end
    
    if not shouldExecuteLabel27Logic then
      local polyY_j = polygon[j].y
      local pointY = point.y
      if polyY_j < pointY then
        local polyY_i = polygon[i].y
        local pointY = point.y
        if polyY_i >= pointY then
          shouldExecuteLabel27Logic = true
        end
      end
    end
    
    if shouldExecuteLabel27Logic then
      local polyX_i = polygon[i].x
      local pointY = point.y
      local polyY_i = polygon[i].y
      local diffY_i = pointY - polyY_i
      local polyY_j = polygon[j].y
      local diffY_j = polyY_j - polyY_i
      local ratio = diffY_i / diffY_j
      local polyX_j = polygon[j].x
      local diffX = polyX_j - polyX_i
      local interpolatedX = ratio * diffX
      local x = polyX_i + interpolatedX
      local pointX = point.x
      if x < pointX then
        isInside = not isInside
      end
    end
    
    j = i
  end
  return isInside
end

-- Main function to start smell training planting
-- (Global so the NUI callback above can call it.)
StartSmellTrainingPlanting = function()
  local dogPed = GetDogPed()
  if not dogPed then
    CustomNotify(_U("no_dog_found_training"), "error", 2000)
    return
  end

  local animDictIndicate = "creatures@rottweiler@indication@"
  local animNameIndicate = "indicate_low"
  local animDictSitting = "creatures@rottweiler@amb@world_dog_sitting@base"
  local animNameSitting = "base"
  local dogInfo = GetDogInfo()
  local dogId = dogInfo.dogid

  RequestAnimDict(animDictIndicate)
  while not HasAnimDictLoaded(animDictIndicate) do
    Wait(100)
  end

  RequestAnimDict(animDictSitting)
  while not HasAnimDictLoaded(animDictSitting) do
    Wait(100)
  end

  local plantingPosition = nil

  if Config.Map.type == "windfarm" then
    plantingPosition = vector3(2443.1, 1582.7, 115.0)
  elseif Config.Map.type == "airbase" then
    plantingPosition = vector3(-1898.7, 3324.7, 32.7)
  end

  local hasPrompted = false
  local hasPlanted = false
  local hasStartedSearch = false

  CustomNotify("Go to the training area to plant weed", "info", 3000)

  CreateThread(function()
    while true do
      if hasStartedSearch then
        break
      end

      Wait(0)

      local playerPed = PlayerPedId()
      local playerCoords = GetEntityCoords(playerPed)
      local distance = #(playerCoords - plantingPosition)
      local screenX, screenY = GetScreenCoordFromWorldCoord(plantingPosition.x, plantingPosition.y, plantingPosition.z)

      if screenX then
        local distanceRounded = math.ceil(distance)

        RequestStreamedTextureDict("basejumping", false)
        DrawSprite("basejumping", "arrow_pointer", screenX, screenY - 0.015, 0.015, 0.025, 180.0, 255, 255, 0, 255)

        SetTextCentre(true)
        SetTextScale(0.0, 0.25)
        SetTextEntry("STRING")
        AddTextComponentString("Plant Weed Here\n" .. distanceRounded .. "m")
        DrawText(screenX, screenY)
      end

      if distance < 2.0 then
        if not hasPrompted then
          hasPrompted = true
          CustomNotify("You are at the planting location. Press [E] to plant weed", "success", 3000)
        end
      end

      if hasPrompted then
        if not hasPlanted then
          local text = "Go to position and press [E] to plant weed"
          SendNUIMessage({
            action = "drawtext",
            type = "show",
            content = text
          })

          local hasHiddenText = false
          if IsControlJustPressed(0, 38) then
            if not hasHiddenText then
              SendNUIMessage({
                action = "drawtext",
                type = "hide",
                content = text
              })
              hasHiddenText = true
            end

            StartPlantingProcess()
            hasPlanted = true
          end
        end
      else
        if hasPlanted then
          if not hasStartedSearch then
            local text = "Press [H] to Start Dog Search"
            SendNUIMessage({
              action = "drawtext",
              type = "show",
              content = text
            })

            local hasHiddenText = false
            if IsControlJustPressed(0, 74) then
              if not hasHiddenText then
                SendNUIMessage({
                  action = "drawtext",
                  type = "hide",
                  content = text
                })
                hasHiddenText = true
              end

              hasStartedSearch = true
              TriggerServerEvent("evo-k9:server:GetAnimation", dogId, "owner", "order", "player")
              StartSmellTrainingK9Search()
            end
          end
        end
      end
    end
  end)
end

-- Assign the function to a global variable
StartSmellTrainingPlanting = SHX13_1
-- This script handles dog training for smelling, likely related to drug detection.

local CurrentDog = nil -- Current dog entity
local PlantedLocation = nil -- Location where something is planted for the dog to find
local TrainingArea = {} -- Area where the training takes place, defined by multiple vector2 points.
local PropPositions = {} -- Positions of props within the training area.

-- Function to start the smell training for the K9 search.
StartSmellTrainingK9Search = function(dogEntity, plantedPosition, propPositions)
  CurrentDog = dogEntity
  PlantedLocation = plantedPosition
  PropPositions = propPositions

  -- Check if the dog entity is valid.
  if not DoesEntityExist(CurrentDog) then
    return
  end

  local dogCoords = GetEntityCoords(CurrentDog)

  -- Custom notification function (assumed to be defined elsewhere).
  local CustomNotify = function(text, notificationType, duration)
    -- Implementation of CustomNotify is not provided, assuming it exists.
    -- Example: exports['mythic_notify']:SendAlert({ type = notificationType, text = text, length = duration })
  end

  -- Translation function (assumed to be defined elsewhere).
  local _U = function(text, ...)
    -- Implementation of _U is not provided, assuming it exists.
    -- Example: return Localize(text, ...)
    return text
  end

  -- Get animation dictionary and animation name from config.
  local animationDictionary = Config.Animation.dictionary
  local animationName = Config.Animation.name

  -- Function to check if a point is within a polygon.
  local IsPointInPoly = function(point, polygon)
    local polygonLength = #polygon
    local i = 1
    local j = polygonLength
    local oddNodes = false

    for i = 1, polygonLength do
      if (polygon[i].y < point.y and polygon[j].y >= point.y or polygon[j].y < point.y and polygon[i].y >= point.y) and (polygon[i].x + (point.y - polygon[i].y) / (polygon[j].y - polygon[i].y) * (polygon[j].x - polygon[i].x) < point.x) then
        oddNodes = not oddNodes
      end
      j = i
    end

    return oddNodes
  end

  -- Determine the training area based on the map type (windfarm or airbase).
  local trainingAreaPoints = {}
  local mapType = Config.Map.type

  if mapType == "windfarm" then
    trainingAreaPoints = {
      vector2(2433.91, 1569.23),
      vector2(2434.58, 1595.74),
    }
  elseif mapType == "airbase" then
    trainingAreaPoints = {
      vector2(-1890.65, 3319.27),
      vector2(-1912.92, 3332.4),
      vector2(-1885.05, 3329.11),
      vector2(-1907.59, 3342.49),
    }
  end

  -- Function to check if a given XY coordinate is within the training area.
  local IsInTrainingArea = function(coords)
    return IsPointInPoly(coords.xy, trainingAreaPoints)
  end

  -- Function to generate a random position within the training area.
  local GetRandomPositionInTrainingArea = function()
    local basePosition = nil

    -- Determine the base position based on the map type.
    if mapType == "windfarm" then
      basePosition = vector3(2442.0, 1582.0, 32.0)
    elseif mapType == "airbase" then
      basePosition = vector3(-1895.0, 3325.0, 32.96)
    end

    -- Generate random offsets.
    local randomXOffset = math.random(-10, 10) + 0.0
    local randomYOffset = math.random(-10, 10) + 0.0

    -- Calculate the new position.
    local newPosition = vector3(basePosition.x + randomXOffset, basePosition.y + randomYOffset, basePosition.z)

    -- Check if the new position is within the training area.
    if not IsInTrainingArea(newPosition.xy) then
      -- If not, recursively call the function to get a valid position.
      newPosition = GetRandomPositionInTrainingArea()
    end

    return newPosition
  end

  -- Get the dog's smell attribute.
  local dogSmellAttribute = exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "get", "smell")
  if not dogSmellAttribute then
    dogSmellAttribute = 0
  end

  local positionsToSniff = {}
  local numberOfPositions = 8

  -- Generate random positions for the dog to sniff.
  for i = 1, numberOfPositions do
    local randomPosition = GetRandomPositionInTrainingArea()

    -- Check if the position is too close to the planted location.
    if PlantedLocation then
      local distanceToPlantedLocation = #(randomPosition - PlantedLocation)
      if distanceToPlantedLocation > 3.0 then
        table.insert(positionsToSniff, randomPosition)
      else
        i = i - 1 -- Decrement i to try again.
      end
    else
      i = i - 1
    end
  end

  -- Create a thread to handle the dog's sniffing behavior.
  CreateThread(function()
    local foundSomething = 0

    -- Iterate through the positions to sniff.
    for index, position in pairs(positionsToSniff) do
      -- Make the dog go to the position.
      TaskGoToCoordAnyMeans(CurrentDog, position.x, position.y, position.z, 3.5, 0, 0, 786603, 3212836864)

      -- Notify the user that the dog is trying to sniff.
      CustomNotify(_U("dog_trying_to_sniff", index), "info", 2000)

      -- Wait until the dog is close to the position.
      while true do
        local currentDogCoords = GetEntityCoords(CurrentDog)
        local distanceToPosition = #(currentDogCoords - position)
        if not (distanceToPosition > 2.0) then
          break
        end
        Wait(200)
      end

      Wait(1000)

      -- Play the sniffing animation.
      TaskPlayAnim(CurrentDog, animationDictionary, animationName, 8.0, -8.0, 4000, 1, 0, false, false, false)

      Wait(1500)

      -- Notify the user that the dog didn't detect anything.
      CustomNotify(_U("dog_no_detection"), "neutral", 1500)

      Wait(1500)
    end

    -- If a planted location exists, make the dog go to it.
    if PlantedLocation then
      CustomNotify("Dog is heading to the planted location...", "info", 2000)
      TaskGoToCoordAnyMeans(CurrentDog, PlantedLocation.x, PlantedLocation.y, PlantedLocation.z, 3.5, 0, 0, 786603, 3212836864)

      -- Wait until the dog is close to the planted location.
      while true do
        local currentDogCoords = GetEntityCoords(CurrentDog)
        local distanceToPlantedLocation = #(currentDogCoords - PlantedLocation)
        if not (distanceToPlantedLocation > 2.0) then
          break
        end
        Wait(200)
      end

      Wait(1000)

      -- Determine the success rate based on the dog's smell attribute.
      local successRate = 0
      if dogSmellAttribute >= 90 then
        successRate = math.random(95, 100)
      elseif dogSmellAttribute >= 80 then
        successRate = math.random(80, 95)
      elseif dogSmellAttribute >= 70 then
        successRate = math.random(65, 85)
      elseif dogSmellAttribute >= 60 then
        successRate = math.random(50, 75)
      elseif dogSmellAttribute >= 40 then
        successRate = math.random(35, 60)
      else
        successRate = math.random(20, 40)
      end

      -- Determine if the dog found something based on the success rate.
      local randomNumber = math.random(1, 100)
      if successRate >= randomNumber then
        foundSomething = foundSomething + 1
        CustomNotify(_U("dog_found_something"), "success", 2500)
        TriggerServerEvent("evo-k9:server:GetAnimation", CurrentDog, "dog", "alert", "dog")
        Wait(5000)
      else
        CustomNotify(_U("dog_no_detection"), "neutral", 1500)
      end
    end

    -- Handle the results of the training.
    if foundSomething > 0 then
      -- Increase the dog's smell attribute if something was found.
      local foundWeedIncrease = Config.Amount.foundweedincrease
      if not foundWeedIncrease then
        foundWeedIncrease = 5
      end
      exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "smell", foundWeedIncrease)
      CustomNotify(_U("training_complete_found", foundSomething), "success", 3500)
    else
      -- Increase the dog's smell attribute even if nothing was found.
      local notFoundWeedIncrease = Config.Amount.notfoundweedincrease
      if not notFoundWeedIncrease then
        notFoundWeedIncrease = 3
      end
      exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "smell", notFoundWeedIncrease)
      CustomNotify(_U("dog_no_smell_today"), "error", 3000)
    end

    -- Reset the planted location.
    PlantedLocation = nil
  end)
end

-- Export the function to start the smell training.
exports("StartSmellTrainingK9Search", StartSmellTrainingK9Search)

-- Define the patrol route based on the map type.
local patrolRoute = {}
local mapType = Config.Map.type

if mapType == "windfarm" then
  patrolRoute = {
    vector2(2467.54, 1588.19),
    vector2(2467.27, 1567.49),
    vector2(2493.16, 1567.86),
    vector2(2493.36, 1587.86),
  }
elseif mapType == "airbase" then
  patrolRoute = {
    vector2(-1933.49, 3296.5),
    vector2(-1904.14, 3279.23),
    vector2(-1943.76, 3281.19),
    vector2(-1914.6, 3263.93),
  }
end

-- Define the enter and outer positions for the patrol area based on the map type.
local patrolAreaPositions = {}

if mapType == "windfarm" then
  patrolAreaPositions = {
    {
      enter = vector4(2469.92, 1585.62, 32.72, 179.58),
      outer = vector4(2469.88, 1577.62, 32.72, 174.88),
    },
    {
      enter = vector4(2484.66, 1572.33, 32.72, 359.29),
      outer = vector4(2484.63, 1580.66, 32.72, 0.62),
    },
    {
      enter = vector4(2486.16, 1586.02, 32.72, 90.14),
      outer = vector4(2477.99, 1585.93, 32.72, 87.68),
    },
  }
elseif mapType == "airbase" then
  patrolAreaPositions = {
    {
      enter = vector4(-1919.33, 3284.94, 33.0, 58.83),
      outer = vector4(-1926.96, 3289.25, 33.0, 58.63),
    },
    {
      enter = vector4(-1937.93, 3281.75, 33.0, 236.77),
      outer = vector4(-1930.5, 3277.41, 33.0, 240.38),
    },
  }
end
-- This script manages dog training routes and stamina increase.

local StaminaTrainingRoutes = {} -- Stores training routes based on location type.

-- Determine training routes based on Config.Map.type
if Config and Config.Map and Config.Map.type == "island" then
  local Route1 = {}
  local Route1_Enter = vector4(2486.55, 1586.12, 32.72, 42.32)
  Route1.enter = Route1_Enter
  local Route1_Out = vector4(2486.55, 1586.12, 32.72, 42.32)
  Route1.out = Route1_Out

  local Route2 = {}
  local Route2_Enter = vector4(2469.98, 1573.0, 32.72, 224.06)
  Route2.enter = Route2_Enter
  local Route2_Out = vector4(2472.29, 1571.02, 32.72, 224.07)
  Route2.out = Route2_Out

  local Route3 = {}
  local Route3_Enter = vector4(2478.38, 1573.06, 32.73, 267.46)
  Route3.enter = Route3_Enter
  local Route3_Out = vector4(2481.45, 1573.13, 32.72, 267.98)
  Route3.out = Route3_Out

  StaminaTrainingRoutes[1] = Route1
  StaminaTrainingRoutes[2] = Route2
  StaminaTrainingRoutes[3] = Route3
elseif Config and Config.Map and Config.Map.type == "airbase" then
  local Route1 = {}
  local Route1_Enter = vector4(-1920.2, 3279.32, 33.0, 58.41)
  Route1.enter = Route1_Enter
  local Route1_Out = vector4(-1922.9, 3280.87, 33.0, 58.14)
  Route1.out = Route1_Out

  local Route2 = {}
  local Route2_Enter = vector4(-1923.44, 3273.22, 33.0, 259.5)
  Route2.enter = Route2_Enter
  local Route2_Out = vector4(-1920.75, 3272.83, 33.0, 260.77)
  Route2.out = Route2_Out

  StaminaTrainingRoutes[1] = Route1
  StaminaTrainingRoutes[2] = Route2
end

local BridgeTrainingRoutes = {} -- Stores bridge training routes based on location type.

-- Determine bridge training routes based on Config.Map.type
if Config and Config.Map and Config.Map.type == "windfarm" then
  local Route1 = {}
  local Route1_Enter = vector4(2477.11, 1581.61, 32.72, 136.2)
  Route1.enter = Route1_Enter
  local Route1_Outer = vector4(2473.2, 1577.76, 32.72, 131.96)
  Route1.outer = Route1_Outer

  local Route2 = {}
  local Route2_Enter = vector4(2472.66, 1570.17, 32.72, 269.8)
  Route2.enter = Route2_Enter
  local Route2_Outer = vector4(2477.51, 1570.19, 32.72, 269.32)
  Route2.outer = Route2_Outer

  local Route3 = {}
  local Route3_Enter = vector4(2489.02, 1573.2, 32.72, 0.58)
  Route3.enter = Route3_Enter
  local Route3_Outer = vector4(2489.02, 1578.57, 32.72, 359.38)
  Route3.outer = Route3_Outer

  BridgeTrainingRoutes[1] = Route1
  BridgeTrainingRoutes[2] = Route2
  BridgeTrainingRoutes[3] = Route3
elseif Config and Config.Map and Config.Map.type == "airbase" then
  local Route1 = {}
  local Route1_Enter = vector4(-1918.13, 3273.31, 33.0, 8.19)
  Route1.enter = Route1_Enter
  local Route1_Outer = vector4(-1919.18, 3279.21, 33.0, 9.39)
  Route1.outer = Route1_Outer

  local Route2 = {}
  local Route2_Enter = vector4(-1924.09, 3281.79, 33.0, 57.97)
  Route2.enter = Route2_Enter
  local Route2_Outer = vector4(-1929.66, 3284.96, 33.0, 58.26)
  Route2.outer = Route2_Outer

  local Route3 = {}
  local Route3_Enter = vector4(-1934.94, 3290.03, 33.0, 153.05)
  Route3.enter = Route3_Enter
  local Route3_Outer = vector4(-1937.96, 3284.83, 33.0, 149.58)
  Route3.outer = Route3_Outer

  BridgeTrainingRoutes[1] = Route1
  BridgeTrainingRoutes[2] = Route2
  BridgeTrainingRoutes[3] = Route3
end

-- Function to start stamina training for the dog.
-- (Made global so the NUI callback above can call it before the local
-- definition order resolves at file-load time.)
function StartStaminaTraining()
  local dogPed = GetDogPed()

  if not dogPed then
    CustomNotify(_U("no_dog_found_training"), "error", 2000)
    return
  end

  ClearPedTasksImmediately(dogPed)

  local trainingTypes = {"tunnel", "bridge"}
  local numberOfTasks = math.random(7, 10)
  local tasksCompleted = 0
  local totalTasksCompleted = 0

  print("[K9] Starting stamina training with " .. numberOfTasks .. " tasks")

  local function GetRandomTrainingType()
    return trainingTypes[math.random(#trainingTypes)]
  end

  local function CompleteTask()
    tasksCompleted = tasksCompleted + 1
    totalTasksCompleted = totalTasksCompleted + 1

    print("[K9] Task " .. tasksCompleted .. "/" .. numberOfTasks .. " completed. Total completed: " .. totalTasksCompleted)

    if totalTasksCompleted >= numberOfTasks then
      print("[K9] Training completed! Giving rewards...")

      local staminaIncreaseAmount = Config and Config.Amount and Config.Amount.increasestamina or 5

      exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "increase", "stamina", staminaIncreaseAmount)

      CustomNotify(_U("stamina_training_finished"), "success", 3000)
      return
    end

    local nextTaskType = GetRandomTrainingType()
    print("[K9] Next task: " .. nextTaskType)

    if nextTaskType == "tunnel" then
      local routeIndex = math.random(#StaminaTrainingRoutes)
      local route = StaminaTrainingRoutes[routeIndex]
      StartStaminaDogRoute({route.enter, route.outer}, false, CompleteTask)
    elseif nextTaskType == "bridge" then
      local routeIndex = math.random(#BridgeTrainingRoutes)
      local route = BridgeTrainingRoutes[routeIndex]
      StartStaminaDogRoute({route.enter, route.outer}, false, CompleteTask)
    end
  end

  CompleteTask()
end

-- Function to start a dog route for stamina training.
-- @param routePoints A table containing the enter and outer points of the route.
-- @param isJumpTask A boolean indicating whether the task involves jumping.
-- @param callback A function to be called after the route is completed.
function StartStaminaDogRoute(routePoints, isJumpTask, callback)
  local dogPed = GetDogPed()

  if not dogPed then
    print("[K9] No dog found in StartStaminaDogRoute")
    if callback then
      callback()
    end
    return
  end

  local animDict = "evo_k9@animation"
  local animName = "evo_k9_jump_clip"

  if isJumpTask == "jump" then
    RequestAnimDict(animDict)
    while not HasAnimDictLoaded(animDict) do
      Wait(10)
    end
  end

  local currentRoutePointIndex = 1
  local routeActive = true

  CreateThread(function()
    while true do
      if not (currentRoutePointIndex <= #routePoints) then
        break
      end

      if not routeActive then
        break
      end

      local routePoint = routePoints[currentRoutePointIndex]
      local targetPosition = vector3(routePoint.x, routePoint.y, routePoint.z)
      local playerPed = PlayerPedId()
      local playerPosition = GetEntityCoords(playerPed)

      local dogStamina = exports["evo-k9-v3"].HandleDogAttribute(exports["evo-k9-v3"], "get", "stamina")
      if not dogStamina then
        dogStamina = 0
      end

      local distanceThreshold = 2.3

      print("[K9] Route point " .. currentRoutePointIndex .. "/" .. #routePoints .. " - Task type: " .. (isJumpTask or "normal"))

      if currentRoutePointIndex == 1 then
        CreateThread(function()
          local instructionText = "Go to position and press [E] to send dog"
          SendNUIMessage({action = "drawtext", type = "show", content = instructionText})
          local instructionActive = false

          while true do
            if not routeActive then
              break
            end

            Wait(0)

            local distanceToTarget = playerPosition - targetPosition
            distanceToTarget = #distanceToTarget

            local screenX, screenY, onScreen = GetScreenCoordFromWorldCoord(targetPosition.x, targetPosition.y, targetPosition.z)

            if onScreen then
              local distanceRounded = math.ceil(distanceToTarget)
              RequestStreamedTextureDict("basejumping", false)
              DrawSprite("basejumping", "arrow_pointer", screenX, screenY - 0.015, 0.015, 0.025, 180.0, 255, 255, 0, 255)
              SetTextCentre(true)
              SetTextScale(0.0, 0.25)
              SetTextEntry("STRING")
              AddTextComponentString("Training Position\n" .. distanceRounded .. "m")
              DrawText(screenX, screenY)
            end

            if IsControlJustPressed(0, 38) then
              local distanceToTarget = playerPosition - targetPosition
              distanceToTarget = #distanceToTarget

              if distanceToTarget <= 2.0 then
                if not instructionActive then
                  SendNUIMessage({action = "drawtext", type = "hide", content = instructionText})
                  instructionActive = true
                end
                break
              end
            end

            playerPosition = GetEntityCoords(playerPed)
          end

          if not instructionActive then
            SendNUIMessage({action = "drawtext", type = "hide", content = instructionText})
          end
        end)

        while true do
          local distanceToTarget = playerPosition - targetPosition
          distanceToTarget = #distanceToTarget

          if not (distanceToTarget > 3.0) then
            break
          end

          if not routeActive then
            break
          end

          Wait(0)
          playerPosition = GetEntityCoords(playerPed)
        end
      end

      TaskGoToCoordAndAimAtHatedEntitiesNearCoord(dogPed, targetPosition.x, targetPosition.y, targetPosition.z, 10.0, 0, false, 786603, 20.0)

      while true do
        Wait(0)

        local dogPosition = GetEntityCoords(dogPed)
        local distanceToTarget = dogPosition - targetPosition
        distanceToTarget = #distanceToTarget

        if not routeActive then
          break
        end

        if distanceToTarget <= distanceThreshold then
          break
        end
      end

      currentRoutePointIndex = currentRoutePointIndex + 1
    end

    if callback then
      callback()
    end
  end)
end

-- Export the StartStaminaTraining function
exports("StartStaminaTraining", StartStaminaTraining)
-- Function to start a stamina dog route
StartStaminaDogRoute = function(dogPed, routeData, animDict, animName, walkStyle, shouldCancel, routeCompletedCallback)
  -- dogPed: The ped entity of the dog.
  -- routeData: An array of coordinates (x, y, z, w) representing the route.
  -- animDict: The animation dictionary for the jump animation.
  -- animName: The name of the jump animation.
  -- walkStyle: The walking style for the dog.
  -- shouldCancel: A boolean function that, if returns true, cancels the route.
  -- routeCompletedCallback: A function to be called when the route is completed.

  local currentRoutePointIndex = 1 -- Index of the current point in the route
  local dogCoords = nil -- Dog coordinates
  local routePointCoords = nil -- Route point coordinates
  local maxWalkSpeed = walkStyle -- Walking style
  local jumpAnimDict = animDict -- Jump animation dictionary
  local jumpAnimName = animName -- Jump animation name

  -- Function to execute the route
  local function ExecuteRoute(dogPed)
    -- Check if the route data is valid
    if not routeData then
      print("[K9] No route data provided")
      return
    end

    -- Iterate through the route points
    while currentRoutePointIndex <= #routeData do
      local currentPointData = routeData[currentRoutePointIndex]

      -- Check if the route should be cancelled
      if shouldCancel then
        local shouldCancelRoute = shouldCancel()
        if shouldCancelRoute then
          print("[K9] Training cancelled before starting movement")
          return
        end
      end

      -- Get the coordinates of the current route point
      routePointCoords = vector3(currentPointData.x, currentPointData.y, currentPointData.z)
      local routePointHeading = currentPointData.w

      -- Get the dog's current coordinates
      dogCoords = GetEntityCoords(dogPed)

      -- Check if the route should be cancelled due to player input
      while true do
        local shouldCancelRoute = shouldCancel()
        if not shouldCancelRoute then
          break
        end

        Wait(0)

        -- Check if the jump key is pressed
        if IsControlJustPressed(0, 38) then
          local distanceToPoint = dogCoords - routePointCoords
          local distance = #distanceToPoint
          if distance <= 2.0 then
            break
          end
        end
      end

      -- Check if the route should be cancelled
      local shouldCancelRoute = shouldCancel()
      if not shouldCancelRoute then
        print("[K9] Training cancelled during player input")
        return
      end

      -- Move the dog to the current route point
      TaskGoToCoordAnyMeans(dogPed, routePointCoords.x, routePointCoords.y, routePointCoords.z, maxWalkSpeed, 0, 0, 786603, 3212836864)

      local timeoutCounter = 0
      -- Wait until the dog reaches the current route point or timeout
      while true do
        local currentDogCoords = GetEntityCoords(dogPed)
        local distanceToPoint = currentDogCoords - routePointCoords
        local distance = #distanceToPoint

        if not (distance > 2.0) then
          break
        end

        local shouldCancelRoute = shouldCancel()
        if not shouldCancelRoute then
          break
        end

        if not (timeoutCounter < 10000) then
          break
        end

        Wait(200)
        timeoutCounter = timeoutCounter + 200
      end

      -- Check if the dog timed out
      if timeoutCounter >= 10000 then
        local currentDogCoords = GetEntityCoords(dogPed)
        local distanceToPoint = currentDogCoords - routePointCoords
        local distance = #distanceToPoint

        if distance > 2.0 then
          print("[K9] Dog timeout, teleporting to position")
          CustomNotify("Dog didn't reach position, teleporting...", "warning", 2000)
          SetEntityCoords(dogPed, routePointCoords.x, routePointCoords.y, routePointCoords.z, false, false, false, false)
          SetEntityHeading(dogPed, routePointHeading)
          ClearPedTasksImmediately(dogPed)
        end
      end

      -- Check if the route should be cancelled
      local shouldCancelRoute = shouldCancel()
      if not shouldCancelRoute then
        print("[K9] Training cancelled during dog movement")
        return
      end

      -- Handle different route point types
      if 1 == currentRoutePointIndex then
        -- First point: Teleport the dog to the starting position
        SetEntityCoords(dogPed, currentPointData.x, currentPointData.y, currentPointData.z, false, false, false, false)
        SetEntityHeading(dogPed, routePointHeading)
        ClearPedTasksImmediately(dogPed)
      end

      if "jump" == routeData[1] then
        if 1 == currentRoutePointIndex then
          -- First jump point: Play the jump animation
          print("[K9] Executing jump animation")
          local currentDogCoords = GetEntityCoords(dogPed)
          local currentDogHeading = GetEntityHeading(dogPed)
          SetEntityHeading(dogPed, routePointHeading + 180)
          TaskPlayAnim(dogPed, jumpAnimDict, jumpAnimName, 8.0, -8.0, 1667, 0, 0, false, false, false)
          Wait(1700)

          local headingRad = math.rad(currentDogHeading)
          local sinValue = math.sin(headingRad)
          local cosValue = math.cos(headingRad)
          cosValue = -cosValue

          local newX = currentDogCoords.x - (sinValue * 3.0)
          local newY = currentDogCoords.y - (cosValue * 3.0)
          local newZ = currentDogCoords.z

          SetEntityCoords(dogPed, newX, newY, newZ, false, false, false, false)
          SetEntityHeading(dogPed, currentDogHeading)
          ClearPedTasksImmediately(dogPed)
          Wait(500)
          print("[K9] Jump animation completed successfully")
        else
          if "jump" == routeData[1] then
            if 2 == currentRoutePointIndex then
              -- Second jump point: Stand still
              print("[K9] Jump task - second point reached via teleportation")
              TaskStandStill(dogPed, 1000)
              Wait(1000)
            end
          else
            -- Other points: Stand still
            TaskStandStill(dogPed, 1000)
            Wait(1000)
          end
        end
      end

      currentRoutePointIndex = currentRoutePointIndex + 1
    end

    -- Route completed
    print("[K9] Route completed, calling callback")
    if routeCompletedCallback then
      local shouldCancelRoute = shouldCancel()
      if shouldCancelRoute then
        routeCompletedCallback()
      end
    end
  end

  ExecuteRoute(dogPed)
end
