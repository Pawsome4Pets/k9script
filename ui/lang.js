const lang = {
    // General
    closetag: "Close",
    back: "Back",
    submit: "Submit",
    header: "Los Santos K9 Unit",

    // Appearance menu
    appearance_header: "Create Dog",
    appearance_breed: "Breed Type",
    appearance_hat: "Hats",
    appearance_collar: "Collars",
    appearance_vest: "Vests",
    appearance_decal: "Decals",
    appearance_glass: "Glasses",
    appearance_dognameinput: "Enter dog name",
    appearance_saveoutfit: "Save Appearance",
    appearance_create: "Create",

    // Selection menu
    select_breed: "Breed",
    select_edit: "Edit",
    select_delete: "Delete",
    select_newdog: "Add New Dog",

    // Shop menu
    shop_header: "Shop & Equipment",
    shop_carttitle: "Shopping Cart",
    shop_total: "Total Price:",
    shop_payment: "Payment:",
    shop_payviabank: "Pay via Bank",
    shop_payviacash: "Pay with Cash",
    shop_add: "Add",

    // Main radial menu
    radial_vehicle: "Vehicle",
    radial_search: "Search",
    radial_move: "Move",
    radial_person: "Person",

    // Vehicle submenu
    vehicle_passenger: "Passenger",
    vehicle_rback: "Rear Right",
    vehicle_lback: "Rear Left",
    vehicle_trunk: "Trunk",

    // Person submenu
    person_attack: "Attack",
    person_tackle: "Tackle",
    person_search: "Search",
    person_attention: "Get Attention",

    // Search submenu
    search_vehicle: "Vehicle",
    search_person: "Person",
    search_area: "Area",

    // Move submenu
    move_follow: "Follow",
    move_lead: "Lead",
    move_bystep: "Step by Step",
    move_gothere: "Go There",
    move_come: "Come",

    // Training menu
    train_title: "K9 Police Training Area",
    train_intro: "Train your K9 for more power, speed, and confidence in defense and attack. Strengthen your unit with professional patrol, arrest, and protection dogs.",
    train_attacking_title: "Attack Training",
    train_attacking_desc: "Improve biting and takedown skills in simulated threat scenarios.",
    train_stamina_title: "Stamina Training",
    train_stamina_desc: "Increase endurance with obstacle courses and long runs.",
    train_smelling_title: "Scent Training",
    train_smelling_desc: "Train scent detection for drugs and tracking missing persons.",
    train_defence_title: "Defense Training",
    train_defence_desc: "Improve defensive maneuvers and handler protection.",
    train_start_btn: "Start",
    train_start_practice: "Start Training",

    // Animation menu
    anim_title: "Animation Menu",
    anim_intro: "Control your K9 partner with different actions. Use search, call, commands, or alerts for realistic police dog roleplay.",
    anim_search_title: "Search Animation",
    anim_search_desc: "The K9 starts sniffing the area or person. Perfect for checking vehicles, bags, or suspects.",
    anim_order_title: "Command Animation",
    anim_order_desc: "The dog receives commands and waits for the next action like sit, stand, or follow.",
    anim_call_title: "Recall Animation",
    anim_call_desc: "The handler calls the K9 and the dog quickly returns to the officer.",
    anim_alert_title: "Alert Animation",
    anim_alert_desc: "The K9 enters alert mode with growling or barking to signal danger or contraband.",

    // Animation submenu
    anim_sub_title: "Search Animations",
    anim_sub_intro: "Control your K9 partner with different movements for realistic police dog roleplay.",
    anim_sub_1: "Gentle Pet",
    anim_sub_2: "Whistle & Point",
    anim_sub_3: "Right Hand Recall",
    anim_sub_4: "Point Forward",

    // HUD labels
    hud_health_label: "Health",
    hud_food_label: "Food",
    hud_water_label: "Water",
    hud_stat_attack: "Attack",
    hud_stat_defence: "Defense",
    hud_stat_stamina: "Stamina",
    hud_stat_smell: "Smell",
    hud_toggle: "Toggle HUD Display",

    // Action menu: Menu 1
    menu1_move: "Move",
    menu1_follow: "Follow",
    menu1_move_labels: ["Follow", "Lead", "Step by Step", "Go There", "Come", "Jump"],
    menu1_vehicle: "Vehicle",
    menu1_passenger: "Passenger",
    menu1_vehicle_labels: ["Passenger", "Rear Right", "Rear Left", "Trunk"],
    menu1_person: "Person",
    menu1_attack: "Attack",
    menu1_person_labels: ["Attack", "Tackle", "Search", "Get Attention"],
    menu1_search: "Search",
    menu1_search_labels: ["Vehicle", "Person", "Area"],

    // Action menu: Menu 2
    menu2_handling: "Handling",
    menu2_handling_labels: ["Leash", "Carry", "Harness"],
    menu2_leash: "Leash",
    menu2_light: "Light",
    menu2_order: "Command",
    menu2_sit: "Sit",
    menu2_order_labels: ["Sit", "Bark", "Lay Down"],
    menu2_aggressive: "Aggressive",

    // Action menu: Menu 3
    menu3_animations: "Animations",
    menu3_animations_btn: "Configure",
    menu3_hudposition: "HUD Position",
    menu3_hudposition_btn: "Manage",
    menu3_ownership: "Ownership",
    menu3_ownership_btn: "Transfer",
    menu3_reloaddog: "Reload Dog",
    menu3_reloaddog_btn: "Reload",

    // Developer menu
    dev_header_sub: "K9 Developer Settings",
    dev_tab_house: "Dog House",
    dev_tab_manage: "Manage Dogs",
    dev_section_house_title: "Dog Houses",
    dev_button_create_house: "+ Create New",
    dev_select_model_title: "Select House Model",
    dev_select_model_desc: "Choose a house model to place in the world",
    dev_model_black: "Black House",
    dev_model_wooden: "Wooden House",
    dev_label_house_name: "House Name:",
    dev_placeholder_house_name: "Enter name",
    dev_label_min_grade: "Minimum Access Grade:",
    dev_placeholder_min_grade: "Enter minimum grade number",
    dev_label_department_access: "Department Access",
    dev_button_create_submit: "Create ✓",
    dev_button_save_dog: "Save",
    dev_search_placeholder: "Search Dog",

    // Input window
    input_title: "Input Title",
    input_description: "Input Description",
    input_placeholder: "Enter text",
    input_cancel: "Cancel",
    input_confirm: "Confirm"
};


const baseClotheItems = {
    breed: [
        { name: "Shepherd", image: "assets/dogs/Shepherd.png", textures: "4", clid: "1" },
        { name: "Pitbull", image: "assets/dogs/Pitbull.png", textures: "3", clid: "2" },
        { name: "Doberman", image: "assets/dogs/Doberman.png", textures: "2", clid: "3" },
        { name: "Rottweiler", image: "assets/dogs/Rottweiler.png", textures: "2", clid: "4" },
        { name: "Husky", image: "assets/dogs/Husky.png", textures: "2", clid: "5" },
        { name: "Retriever", image: "assets/dogs/Retriever.png", textures: "2", clid: "6" },
    ],
    mask: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Cophelmet", image: "assets/items/cophelmet.png", textures: "1", clid: "1" },
        { name: "Muzzle", image: "assets/items/muzzle.png", textures: "0", clid: "2" },
        { name: "Cowboy helmet", image: "assets/items/cowboyhelmet.png", textures: "4", clid: "3" },
        { name: "Firehelmet", image: "assets/items/firehelmet.png", textures: "2", clid: "4" },
        { name: "Helmet", image: "assets/items/helmet.png", textures: "1", clid: "5" },
    ],
    jbib: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Tactical", image: "assets/items/tacticaljbib.png", textures: "5", clid: "1" },
        { name: "Normal", image: "assets/items/normaljbib.png", textures: "5", clid: "2" }
    ],
    accessories: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Tactical", image: "assets/items/tacticaljbib.png", textures: "10", clid: "1" },
    ],
    arms: [
        { name: "Default", image: "assets/icons/default.svg", textures: "10", clid: "0" },
        { name: "Glasses", image: "assets/items/glasses.png", textures: "10", clid: "1" },
        { name: "Tactical glasses", image: "assets/items/tacticalglasses.png", textures: "10", clid: "2" },
    ],
    neck: [
        { name: "Default", image: "assets/icons/default.svg", textures: "10", clid: "0" },
        { name: "Leathercollar", image: "assets/items/leathercollar.png", textures: "5", clid: "1" },
        { name: "Chaincollar", image: "assets/items/chaincollar.png", textures: "0", clid: "2" },
        { name: "Thickcollar", image: "assets/items/thickcollar.png", textures: "0", clid: "3" },
        { name: "Flashlight", image: "assets/items/flashlight.png", textures: "0", clid: "4" },
    ]
};

const christmasClotheItems = {
    breed: [
        { name: "Shepherd", image: "assets/dogs/Shepherd.png", textures: "4", clid: "1" },
        { name: "Pitbull", image: "assets/dogs/Pitbull.png", textures: "3", clid: "2" },
        { name: "Doberman", image: "assets/dogs/Doberman.png", textures: "2", clid: "3" },
        { name: "Rottweiler", image: "assets/dogs/Rottweiler.png", textures: "2", clid: "4" },
        { name: "Husky", image: "assets/dogs/Husky.png", textures: "2", clid: "5" },
        { name: "Retriever", image: "assets/dogs/Retriever.png", textures: "2", clid: "6" },
    ],
    mask: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Cophelmet", image: "assets/items/cophelmet.png", textures: "1", clid: "1" },
        { name: "Muzzle", image: "assets/items/muzzle.png", textures: "0", clid: "2" },
        { name: "Cowboy helmet", image: "assets/items/cowboyhelmet.png", textures: "4", clid: "3" },
        { name: "Firehelmet", image: "assets/items/firehelmet.png", textures: "2", clid: "4" },
        { name: "Helmet", image: "assets/items/helmet.png", textures: "1", clid: "5" },
        { name: "Deer Mask", image: "assets/items/christmasdeermask.png", textures: "0", clid: "6" },
        { name: "Christmas Hat 1", image: "assets/items/christmashat1.png", textures: "1", clid: "7" },
        { name: "Christmas Hat 2", image: "assets/items/christmashat2.png", textures: "0", clid: "8" },
        { name: "Deer Horn", image: "assets/items/christmashat3.png", textures: "0", clid: "9" },
    ],
    jbib: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Tactical", image: "assets/items/tacticaljbib.png", textures: "5", clid: "1" },
        { name: "Christmas", image: "assets/items/normaljbib.png", textures: "7", clid: "2" },

    ],
    accessories: [
        { name: "Default", image: "assets/icons/default.svg", textures: "0", clid: "0" },
        { name: "Tactical", image: "assets/items/tacticaljbib.png", textures: "10", clid: "1" },
        { name: "Christmas Scarf", image: "assets/items/christmasmask.png", textures: "1", clid: "2" },

    ],
    arms: [
        { name: "Default", image: "assets/icons/default.svg", textures: "10", clid: "0" },
        { name: "Glasses", image: "assets/items/glasses.png", textures: "10", clid: "1" },
        { name: "Tactical glasses", image: "assets/items/tacticalglasses.png", textures: "10", clid: "2" },
    ],
    neck: [
        { name: "Default", image: "assets/icons/default.svg", textures: "10", clid: "0" },
        { name: "Leathercollar", image: "assets/items/leathercollar.png", textures: "5", clid: "1" },
        { name: "Chaincollar", image: "assets/items/chaincollar.png", textures: "0", clid: "2" },
        { name: "Thickcollar", image: "assets/items/thickcollar.png", textures: "0", clid: "3" },
        { name: "Flashlight", image: "assets/items/flashlight.png", textures: "0", clid: "4" },
        { name: "Christmas Scarf", image: "assets/items/christmasscarf.png", textures: "1", clid: "5" },
        { name: "Christmas Light", image: "assets/items/christmaslight.png", textures: "0", clid: "6" },
    ]
};

const clotheItems = {};
window.clotheItems = clotheItems;

let christmasItemsEnabled = false;

function cloneItems(items) {
    return JSON.parse(JSON.stringify(items));
}

function applyClotheItems(source) {
    const data = cloneItems(source);
    Object.keys(data).forEach(function (category) {
        clotheItems[category] = data[category];
    });
}

function toggleChristmasItems(state) {
    if (state === christmasItemsEnabled) {
        return;
    }

    applyClotheItems(state ? christmasClotheItems : baseClotheItems);
    christmasItemsEnabled = state;
    window.__christmasItemsEnabled = state;
}

applyClotheItems(baseClotheItems);

window.toggleChristmasItems = toggleChristmasItems;

window.addEventListener('message', function (event) {
    if (!event || !event.data) return;

    const data = event.data;
    let serialized = "[unserializable]";
    try {
        serialized = JSON.stringify(data);
    } catch (error) {
        serialized = "[json_error:" + error.message + "]";
    }

    if (data.action === "toggleChristmasMode" && typeof data.enabled !== "undefined") {
        toggleChristmasItems(Boolean(data.enabled));
    }

    if (typeof data.christmasMode !== "undefined") {
        toggleChristmasItems(Boolean(data.christmasMode));
    }
});

function applyLang() {
    $('[data-lang]').each(function () {
        const key = $(this).data('lang');
        if (lang[key]) {
            $(this).text(lang[key]);
        }
    });

    $('[data-lang-placeholder]').each(function () {
        const key = $(this).data('lang-placeholder');
        if (lang[key]) {
            $(this).attr('placeholder', lang[key]);
        }
    });


}
