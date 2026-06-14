Config = {
	Framework = 'QB', -- QB, ESX, qbox, standalone
	language = 'en', -- the language you use in locales.lua
	DevMode = true, -- true enables debug prints/logs


	ChristmasMode = false, -- true enables christmas mode (it comes with new outfits and items)
	ChristmasShoes = {
		itemName = 'k9christmasshoe',
		label = 'K9 Christmas Shoes',
		price = 150,
		component = 6, -- shoe slot
		drawable = 1,
		texture = 0,
		palette = 0
	},


	target = "qb-target", -- if you are using ox_target use ox_target else use qb-target 
	InventoryType = 'jpr-inventory', -- ox_inventory, qb-inventory, quasar, tgiann-inventory
	CurrencySign = '$', -- Sign for show prices like $, €, £

	HR = {
		UsePDHR = false, -- true if using evo-pd-hr
		-- One or more division IDs allowed to access K9 (numbers) you can find the division ids in the tablet division tab top right next to the title
		-- Examples: {1}, {1, 2, 14}
		K9DivisionIds = { }
	},
	Map = {
		type = "airbase", -- "windfarm", "airbase",
		windfarm = {
			shopCoords = vector4(2454.76, 1585.03, 33.2, 271.22), -- Shop NPC coordinates for windfarm
			trainCoords = vector3(2468.62, 1587.43, 31.72), -- Training NPC coordinates for windfarm
			trainHeading = 330.07 -- Training NPC heading for windfarm
		},
		airbase = {
			shopCoords = vector4(-1903.13, 3319.66, 33.41, 155.2), -- Update with actual airbase shop coordinates
			trainCoords = vector3(-1928.88, 3297.47, 31.96), -- Update with actual airbase training coordinates
			trainHeading = 247.62 -- Update with actual airbase training heading
		}
	},
	Amount = {
		hunger = 2, -- how much decrease hunger rate of k9 in  conditionscheck time it means in 10 minutes it will decrease 2/100
		thirst = 2, -- how much decrease thirst rate of k9 in  conditionscheck time it means in 10 minutes it will decrease 2/100
		healthLossPerTick = 5, -- how much decrease health rate of k9 if thirst and hunger is = 0
		foundweedincrease = math.random(5, 10), -- The amount of increasing smell attribute when your k9 find the weed
		notfoundweedincrease = math.random(5, 10), -- The amount of increasing smell attribute when your k9 could't find the weed
		increaseattack = math.random(5, 10), -- The amount of increasing attack attribute when your k9 attacked the target in train system
		increasestamina = math.random(5, 10), -- The amount of increasing stamina attribute when your k9 finished the train
	},
	Shop = {
		Shoptype = "both", -- NPC or target or both (the target will be used on the dog house)
		-- ShopCoords will be set dynamically based on map type
		ShopPedModel = "s_m_y_hwaycop_01", -- Change this if you want a different ped
		Shopanimation = {
			dict = "amb@world_human_stand_guard@male@idle_a",
			anim = "idle_a"
		}, -- Animation for the ped 
		Items = {
			{ name = "k9food", label = "Dog Food", price = 50 }, -- Dog food
			{ name = "k9drink", label = "Dog Water", price = 30 }, -- Dog drink
			{ name = "k9revivekit", label = "Revive Kit", price = 100 }, -- Revive kit for K9
			{ name = "k9glowstick", label = "Glow Stick", price = 20 }, -- Glow stick for K9
			{ name = "k9weed", label = "Dog Weed", price = 75 }, -- Weed for K9
			{ name = "k9flashlight", label = "Flashlight", price = 50 }, -- Flashlight for K9
			{ name = "k9harness", label = "Dog Harness", price = 50 } -- Dog Harness for K9
		}
	},
	Harness = { -- actions while wearing the harness    open-source => client/function.lua line ~690
		ItemName = "k9harness", -- item name of the harness
		Itemrequired = true, -- if true the player will need to have the item in their inventory to wear the harness
		CanJump = true, -- can the player jump while wearing the harness
		CanRoll = false, -- can the player roll while wearing the harness
		CanSitInvehicle = false, -- can the player sit in a vehicle while wearing the harness
	},
	Train = {
		pedModel = "s_m_y_hwaycop_01", -- Change this if you want a different ped
		-- pedCoords and pedHeading will be set dynamically based on map type
		peddistance = 30.0 -- Minimum distance to spawn the ped
	},
	Jobs = {
		police = {
			label = "Police",
			icon = "ph-shield-checkered", -- phosphor icon
			color = "#007bff" -- Blue
		},
		ambulance = {
			label = "Ambulance",
			icon = "ph-heartbeat",
			color = "#dc3545" -- Red
		},
		sheriff = {
			label = "Sheriff",
			icon = "ph-shield-checkered", -- phosphor icon
			color = "#6c757d" -- Gray
		},
		security = {
			label = "Security",
			icon = "ph-lock", -- phosphor icon
			color = "#17a2b8" -- Cyan
		},
		sapd = {
			label = "SAPD",
			icon = "ph-shield-checkered", -- phosphor icon
			color = "##8A2BE2" -- blue-violet
		},
	},
	K9Food = {
        hungerIncrease = 20,  -- Increase hunger by 20
        thirstIncrease = 0,   -- No change in thirst
    },
    K9Drink = {
        hungerIncrease = 0,   -- No change in hunger
        thirstIncrease = 20,  -- Increase thirst by 20
    },
    AnimationTime = 5000,    -- Time taken for the dog to consume the item (5 seconds)
	Blips = {
		enable = true,
		colour = 1, 
		scale = 0.8,
		sprite = 442
	},
	Color = {
        lineColor = { r = 173, g = 216, b = 230, a = 200 }, -- Light Blue
        markerColor = { r = 255, g = 0, b = 0, a = 200 },  -- Red
        attackMode = { r = 255, g = 0, b = 0, a = 200 },
        textColor = { r = 255, g = 255, b = 255, a = 255 },  -- White
        targetPed = { r = 255, g = 187, b = 0, a = 200 },
        targetPlayer = { r = 0, g = 255, b = 120, a = 100 },
        targetVehicle = { r = 0, g = 255, b = 120, a = 20 }
    },
	Time = {
		conditionscheck = 10 * 60, -- 10 minutes the time will decrease hunger and drink rate
		healthcheck = 2, -- check health rate every 2 seconds - DO NOT TOUCH IF YOU DONT KNOW
		revive = 2, -- check revive rate every 2 seconds - DO NOT TOUCH IF YOU DONT KNOW
		heal = 2, -- check heal rate every 2 seconds - DO NOT TOUCH IF YOU DONT KNOW
	},
	TickRate = {
		stats = 1000
	},
	Dogs = {
        Betterfollow = true,
        Onesync = "teleport", -- This is the config what happens if players distance with dog is more than 70 for onesync problems {follow, despawn, despawnandmenu, teleport}
        -- follow = the dog will go to players last location he whistles
        -- despawn = the dog will despawn
        -- despawnandmenu = the dog will despawn and the player will have a menu to spawn the dog
        -- teleport = the dog will teleport to players coords
        -- BE ADVICE ALL OF THESE WILL HAPPEN IF THE PLAYER WHISTLES ELSE THE DOG WILL STAY IN ITS POSITION
        AnimationCategories = {
			owner = {
				search = {
					[1] = {"gestures@m@standing@casual", "gesture_bring_it_on", 900, "Come Here"},
					[2] = {"gestures@m@standing@casual", "gesture_point", 800, "Point"},
					[3] = {"amb@world_human_binoculars@male@idle_a", "idle_a", 1500, "Look Around"},
				},
				order = {
					[1] = {"rcmnigel1c", "hailing_whistle_waive_a", 2000, "Whistle"},
					[2] = {"gestures@m@standing@casual", "gesture_bring_it_on", 900, "Get Ready"},
					[3] = {"amb@world_human_cop_idles@male@idle_b", "idle_d", 3000, "Officer Idle"},
				},
				call = {
					[1] = {"anim@mp_player_intcelebrationmale@slow_clap", "slow_clap", 3000, "Slow Clap"},
					[2] = {"rcmnigel1c", "hailing_whistle_waive_a", 2000, "Whistle Call"},
					[3] = {"missfra0_chop_find", "call_chop_r", 2000, "Call Dog Right"},
					[4] = {"missfra0_chop_find", "call_chop_l", 2000, "Call Dog Left"},
					[5] = {"gestures@m@standing@casual", "gesture_point", 800, "Point"},
					[6] = {"anim@mp_player_intcelebrationmale@wave", "wave", 2000, "Wave"},
				}
			},
			dog = {
				alert = {
					[1] = {"creatures@rottweiler@indication@", "indicate_high", 3000, "Indicate High"},
					[2] = {"creatures@rottweiler@indication@", "indicate_low", 2500, "Indicate Low"},
					[3] = {"creatures@rottweiler@amb@sleep_in_kennel@", "sleep_in_kennel", 0, "Sleep"},
					[4] = {"creatures@rottweiler@amb@world_dog_sitting@base", "base", 0, "Sit Base"},
					[5] = {"creatures@rottweiler@amb@world_dog_sitting@idle_a", "idle_a", 0, "Sit Idle"},
				}
			}
		}
    },
	Removeitem = { -- remove items after use
		attacktrain = true,
		staminatrain = true,
		k9weed = true,
		k9revivekit = true
	},
	LeashLength = 10,

	-- Prop model names for dog houses created via /k9manage.
	-- Keys must match the data-house attribute in ui/index.html (model-card span).
	-- Replace these with your actual asset-pack prop names if you have custom ones.
	HouseProps = {
		["Black House"]   = "evo_k9_house_static_02",
		["Wooden House"]  = "evo_k9_house_static_01",
	},

	K9Search = {
		["zatjoint"] = 5,
		["continental_joint"] = 5,
		["rothschild_joint"] = 5,
		["blaze_joint"] = 5,
		["cokebaggy"] = 1,
		["lsd"] = 1,
		["ecstasy_pill"] = 1,
		["crack"] = 1,
		["ketamine"] = 1,
		["meth1g"] = 1,
		["oxy"] = 1,
		["heroin"] = 1,
	}
}

if Config.ChristmasMode and Config.ChristmasShoes then
	table.insert(Config.Shop.Items, {
		name = Config.ChristmasShoes.itemName,
		label = Config.ChristmasShoes.label,
		price = Config.ChristmasShoes.price
	})
end

-- Helper functions to get coordinates based on map type
function Config.GetShopCoords()
    if Config.Map.type == "windfarm" then
        return Config.Map.windfarm.shopCoords
    elseif Config.Map.type == "airbase" then
        return Config.Map.airbase.shopCoords
    end
end

function Config.GetTrainCoords()
	if Config.Map.type == "windfarm" then
        return Config.Map.windfarm.trainCoords
    elseif Config.Map.type == "airbase" then
        return Config.Map.airbase.trainCoords
    end
end

function Config.GetTrainHeading()
	if Config.Map.type == "windfarm" then
        return Config.Map.windfarm.trainHeading
    elseif Config.Map.type == "airbase" then
        return Config.Map.airbase.trainHeading
    end
end
