--[[
████████╗ █████╗ ██████╗  ██████╗ ███████╗████████╗███████╗
╚══██╔══╝██╔══██╗██╔══██╗██╔════╝ ██╔════╝╚══██╔══╝██╔════╝
   ██║   ███████║██████╔╝██║  ███╗█████╗     ██║   ███████╗
   ██║   ██╔══██║██╔══██╗██║   ██║██╔══╝     ██║   ╚════██║
   ██║   ██║  ██║██║  ██║╚██████╔╝███████╗   ██║   ███████║
   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚══════╝   ╚═╝   ╚══════╝                                                       
--]]

-- target.lua is loaded as a shared_script (so it's available on both server
-- and client), but the customDebug helper is defined later in client.lua /
-- server scripts as a `local`. Provide a safe fallback so this file never
-- crashes if customDebug isn't defined yet at the time a function here runs.
if customDebug == nil then
    function customDebug(...)
        if Config and Config.DevMode then
            print("[EVO-K9]", ...)
        end
    end
end

-- Helper function to add box zone target; returns the zone ID for later removal
function AddBoxZoneTarget(zoneName, coords, width, length, options, targetOptions)
    if Config.target == "ox_target" then
        return exports.ox_target:addBoxZone({
            coords = coords,
            size = vector3(width, length, 2.0),
            rotation = targetOptions.heading or 0,
            debug = targetOptions.debugPoly or false,
            options = options
        })
    else -- qb-target uses the zone name string as its ID
        exports['qb-target']:AddBoxZone(zoneName, coords, width, length, {
            name = zoneName,
            heading = targetOptions.heading or 0,
            debugPoly = targetOptions.debugPoly or false,
            minZ = coords.z - 1.0,
            maxZ = coords.z + 1.0,
        }, {
            options = options,
            distance = targetOptions.distance or 4.0
        })
        return zoneName
    end
end

-- Removes a previously added K9 target zone
function RemoveK9TargetZone(zoneId)
    if not zoneId then return end
    if Config.target == "ox_target" then
        exports.ox_target:removeZone(zoneId)
    else
        exports['qb-target']:RemoveBoxZone(zoneId)
    end
end

-- Helper function to add entity target
function AddEntityTarget(entity, options, distance)
    if not entity or entity == 0 or not DoesEntityExist(entity) then
        customDebug("^1[TARGET] AddEntityTarget called with invalid entity: " .. tostring(entity))
        return
    end

    if Config.target == "ox_target" then
        -- Newer ox_target needs `distance` per-option for entity-attached options.
        for _, opt in ipairs(options) do
            if opt.distance == nil then
                opt.distance = distance or 2.0
            end
        end
        exports.ox_target:addLocalEntity(entity, options)
    else -- qb-target
        exports['qb-target']:AddTargetEntity(entity, {
            options = options,
            distance = distance or 2.0
        })
    end
end

-- Helper function to remove entity target
function RemoveEntityTarget(entity)
    if Config.target == "ox_target" then
        exports.ox_target:removeLocalEntity(entity)
    else -- qb-target
        exports['qb-target']:RemoveTargetEntity(entity)
    end
end

-- Global HR division access checker
function HasK9DivisionAccess(cb)
    if not Config.HR or not Config.HR.UsePDHR then
        cb(true)
        return
    end
    local divisionIds = Config.HR.K9DivisionIds or {}
    if type(divisionIds) ~= 'table' or #divisionIds == 0 then
        CustomNotify(_U('hr_division_not_set'), 'error', 3000)
        cb(false)
        return
    end

    local pdata = Compat_GetPlayerData()
    local identifier = pdata and pdata.citizenid or nil
    if not identifier then
        cb(false)
        return
    end

    local function checkIndex(i)
        if i > #divisionIds then
            CustomNotify(_U('hr_missing_division'), 'error', 3000)
            cb(false)
            return
        end
        local divId = divisionIds[i]
        exports['evo-pd-hr']:GetPlayerPermissionsInDivision(divId, identifier, function(perms)
            if perms ~= nil then
                cb(true)
            else
                checkIndex(i + 1)
            end
        end)
    end
    checkIndex(1)
end

-- Wrapper events for qb-target to enforce HR access before opening menus
RegisterNetEvent('evo-k9:client:TryPurchaseDog', function()
    TriggerServerEvent('evo-k9:server:TryPurchaseDog')
end)

RegisterNetEvent('evo-k9:client:TryOpenShopMenu', function()
    TriggerServerEvent('evo-k9:server:TryOpenShopMenu')
end)

-- Target On K9 Home For Spawning
function setupK9TargetZone(id, coords, heading, jobs, minimumgrade)
    local zoneName = 'Spawn-K9-' .. id
    local jobAccess = {}

    for _, job in pairs(jobs or {}) do
        if type(job) == "string" then
            jobAccess[job] = minimumgrade or 0
        end
    end

    local options = {}

    -- Main spawn option
    if Config.target == "ox_target" then
        table.insert(options, {
            name = 'call_dog',
            icon = 'fas fa-paw',
            label = 'Call Dog',
            groups = jobAccess,
            onSelect = function()
                TriggerServerEvent('evo-k9:server:TryPurchaseDog')
            end
        })
    else -- qb-target
        table.insert(options, {
            type = 'client',
            event = 'evo-k9:client:TryPurchaseDog',
            icon = 'fas fa-paw',
            label = 'Call Dog',
            job = jobAccess,
        })
    end

    -- ➕ Add shop options if using target type
    if Config.Shop.Shoptype == "target" or Config.Shop.Shoptype == "both" then
        if Config.target == "ox_target" then
            table.insert(options, {
                name = 'k9_adopt',
                icon = 'fas fa-paw',
                label = 'Buy/Adopt K9',
                groups = jobAccess,
                onSelect = function()
                    TriggerEvent("evo-k9:client:OpenShopMenu", "dogshop")
                end
            })
            table.insert(options, {
                name = 'k9_store',
                icon = 'fas fa-shopping-basket',
                label = 'Equipment Shop',
                groups = jobAccess,
                onSelect = function()
                    TriggerServerEvent('evo-k9:server:TryOpenShopMenu') -- Use server proxy for HR check if needed
                end
            })
        else -- qb-target
            table.insert(options, {
                type = 'client',
                event = 'evo-k9:client:OpenShopMenu',
                icon = 'fas fa-paw',
                label = 'Buy/Adopt K9',
                job = jobAccess,
                params = "dogshop"
            })
            table.insert(options, {
                type = 'client',
                event = 'evo-k9:client:TryOpenShopMenu',
                icon = 'fas fa-shopping-basket',
                label = 'Equipment Shop',
                job = jobAccess,
            })
        end
    end

    local zoneId = AddBoxZoneTarget(zoneName, coords, 3.2, 3.2, options, {
        heading = heading,
        debugPoly = false,
        distance = 4.0
    })

    customDebug("^2[DEBUG] Target zone set up for dog house ID:", id)
    return zoneId
end

function AddK9ShopTarget(ped)
    print("^3[DEBUG] AddK9ShopTarget called for ped: " .. tostring(ped))
    print("^3[DEBUG] Config.target: " .. tostring(Config.target))
    
    local options = {}
    
    if Config.target == "ox_target" then
        print("^2[DEBUG] Using ox_target for shop NPC")
        options = {
            {
                name = 'k9_adopt',
                icon = "fas fa-paw",
                label = "Buy/Adopt K9",
                onSelect = function()
                    TriggerEvent("evo-k9:client:OpenShopMenu", "dogshop")
                end
            },
            {
                name = 'k9_store',
                icon = "fas fa-shopping-basket",
                label = "Equipment Shop",
                onSelect = function()
                    TriggerEvent("evo-k9:client:OpenShopMenu", "dogstore")
                end
            }
        }
    else -- qb-target
        print("^2[DEBUG] Using qb-target for shop NPC")
        options = {
            {
                type = "client",
                event = "evo-k9:client:OpenShopMenu",
                icon = "fas fa-paw",
                label = "Buy/Adopt K9",
                params = "dogshop"
            },
            {
                type = "client",
                event = "evo-k9:client:OpenShopMenu",
                icon = "fas fa-shopping-basket",
                label = "Equipment Shop",
                params = "dogstore"
            }
        }
    end

    AddEntityTarget(ped, options, 2.5)
    print("^2[DEBUG] Target added to shop NPC")
end

-- After Spawning K9 Dog
function setupK9TargetEntity(dogEntity, k9active)
    local options = {}
    
    if Config.target == "ox_target" then
        options = {
            {
                name = 'pet_dog',
                icon = "fas fa-hand-holding-medical",
                label = "Pet Dog",
                onSelect = function()
                    TriggerEvent("evo-k9:client:petdoggo")
                end
            },
            {
                name = 'carry_pet',
                icon = "fas fa-dog",
                label = "Carry Pet",
                onSelect = function()
                    TriggerEvent("evo-k9:client:carryPet")
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = "client",
                event = "evo-k9:client:petdoggo",
                icon = "fas fa-hand-holding-medical",
                label = "Pet Dog",
            },
            {
                type = "client",
                event = "evo-k9:client:carryPet",
                icon = "fas fa-dog",
                label = "Carry Pet",
            }
        }
    end

    AddEntityTarget(dogEntity, options, 2.0)
end

-- When Cage Door Is Close 
function setupClosedCageTarget(cage)
    local options = {}
    
    if Config.target == "ox_target" then
        options = {
            {
                name = 'open_cage_door',
                icon = "fas fa-door-open",
                label = "Open Cage Door",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:OPEN_CAGE_DOOR", {cage = cage})
                end
            },
            {
                name = 'pickup_cage',
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:PICKUP_CAGE", {cage = cage})
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = "client",
                event = "evo-k9:CLIENT:OPEN_CAGE_DOOR",
                icon = "fas fa-door-open",
                label = "Open Cage Door",
                cage = cage,
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                cage = cage,
            }
        }
    end

    AddEntityTarget(cage, options, 2.0)
end

-- When Cage Door Is Open
function setupOpenCageTarget(openCage)
    local options = {}
    
    if Config.target == "ox_target" then
        options = {
            {
                name = 'call_dog_open_cage',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                groups = { ['police'] = 0 },
                onSelect = function()
                    TriggerEvent('evo-k9:CLIENT:FETCH_AND_SPAWN_DOG')
                end
            },
            {
                name = 'call_dog_inside',
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:Call_Dog_Cage", {cage = openCage})
                end
            },
            {
                name = 'close_cage_door',
                icon = "fas fa-door-closed",
                label = "Close Cage Door",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:CLOSE_CAGE_DOOR", {cage = openCage})
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = 'client',
                event = 'evo-k9:CLIENT:FETCH_AND_SPAWN_DOG',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                job = { ['police'] = 0 },
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:Call_Dog_Cage",
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                cage = openCage,
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:CLOSE_CAGE_DOOR",
                icon = "fas fa-door-closed",
                label = "Close Cage Door",
                cage = openCage,
            }
        }
    end

    AddEntityTarget(openCage, options, 2.0)
end

function setupCageTarget2(cage)
    local options = {}
    
    if Config.target == "ox_target" then
        options = {
            {
                name = 'call_dog_cage2',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                groups = { ['police'] = 0 },
                onSelect = function()
                    TriggerEvent('evo-k9:CLIENT:FETCH_AND_SPAWN_DOG')
                end
            },
            {
                name = 'call_dog_inside_cage2',
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:Call_Dog_Cage", {cage = cage})
                end
            },
            {
                name = 'pickup_cage2',
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:PICKUP_CAGE2", {cage = cage})
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = 'client',
                event = 'evo-k9:CLIENT:FETCH_AND_SPAWN_DOG',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                job = { ['police'] = 0 },
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:Call_Dog_Cage",
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                cage = cage,
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE2",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                cage = cage,
            }
        }
    end

    AddEntityTarget(cage, options, 2.0)
end

function setupCage2Target(cage2)
    local options = {}
    
    if Config.target == "ox_target" then
        options = {
            {
                name = 'call_dog_cage2_spawn',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                groups = { ['police'] = 0 },
                onSelect = function()
                    TriggerEvent('evo-k9:CLIENT:FETCH_AND_SPAWN_DOG_CAGE2')
                end
            },
            {
                name = 'call_dog_cage2_inside',
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:Call_Dog_Cage2", {cage2 = cage2})
                end
            },
            {
                name = 'pickup_cage2_final',
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                onSelect = function()
                    TriggerEvent("evo-k9:CLIENT:PICKUP_CAGE2", {cage2 = cage2})
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = 'client',
                event = 'evo-k9:CLIENT:FETCH_AND_SPAWN_DOG_CAGE2',
                icon = 'fas fa-paw',
                label = 'Call Dog',
                job = { ['police'] = 0 },
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:Call_Dog_Cage2",
                icon = "fas fa-hand-pointer",
                label = "Call Dog Inside",
                cage2 = cage2,
            },
            {
                type = "client",
                event = "evo-k9:CLIENT:PICKUP_CAGE2",
                icon = "fas fa-hand-holding",
                label = "Pickup Cage",
                cage2 = cage2,
            }
        }
    end

    AddEntityTarget(cage2, options, 2.0)
end

function AddK9TrainTarget(entity)
    print("^3[DEBUG] AddK9TrainTarget called for ped: " .. tostring(entity))
    print("^3[DEBUG] Config.target: " .. tostring(Config.target))

    local options = {}

    if Config.target == "ox_target" then
        options = {
            {
                name = 'k9_train_dog',
                icon = "fas fa-dog",
                label = "Train Dog",
                onSelect = function()
                    TriggerEvent("evo-k9:client:TrainDogMenu")
                end
            }
        }
    else -- qb-target
        options = {
            {
                type = "client",
                event = "evo-k9:client:TrainDogMenu",
                icon = "fas fa-dog",
                label = "Train Dog",
            }
        }
    end

    -- Single entity target (was duplicating with a BoxZone before, which
    -- caused the player to see "Train Dog" twice).
    AddEntityTarget(entity, options, 2.5)

    print("^2[DEBUG] Target added to train NPC")
end

-- For Remove Target After Picking Up Then Cage
function removeCageTargetEntity(cage)
    RemoveEntityTarget(cage)
end

function removeCage2TargetEntity(cage2)
    RemoveEntityTarget(cage2)
end
                                  