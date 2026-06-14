// ============================================================================
// K9 Dog Management System - Deobfuscated
// ============================================================================

// Global state variables
let dogStats = {
    health: 0,
    hunger: 0,
    thirst: 0,
    stamina: 0,
    smell: 0,
    attack: 0
};

let showHud = true;
let menuInitialized = false;
let isCreateMode = true;
let currentEditingDog = null;
let selectedCategory = null;
let selectedClothId = null;
let selectedColor = 0;
let maxTexture = 0;
let dogBreed = 'nill';
let basket = { items: {} };
let cart = [];
let currentSymbol = '';
let selectedModel = null;
let developClickBound = false;
let menuOpen = false;
let activeSubmenu = null;

// jQuery element references
const $parent = $(".container");
const $menu = $('.dogactionmenu');
const $hud = $(".doghud");
const $menuContainer = $(".radialmenu");
const $radialMenu = $("#radial-menu");
const $menuItems = $(".menu-item");
const $closeButton = $(".close-button");
const $submenus = $(".submenu");
const $submenuBacks = $(".submenu-back");

// ============================================================================
// Dog Stats Management
// ============================================================================

function loadDogStats(health, hunger, thirst, stamina, smell, attack) {
    dogStats.health = health;
    dogStats.hunger = hunger;
    dogStats.thirst = thirst;
    dogStats.stamina = stamina;
    dogStats.smell = smell;
    dogStats.attack = attack;
}

// ============================================================================
// Menu Position Management
// ============================================================================

function updateMenuPosition(menuData) {
    const position = menuData.position;
    const parentWidth = $parent.width();
    const parentHeight = $parent.height();
    const menuWidth = $menu.outerWidth();
    const menuHeight = $menu.outerHeight();
    
    // Calculate boundaries (30% to 70% of screen)
    const minLeft = parentWidth * 0.3;
    const maxLeft = parentWidth * 0.7 - menuWidth;
    const minTop = parentHeight * 0.3;
    const maxTop = parentHeight * 0.7 - menuHeight;
    
    let left = position.left;
    let top = position.top;
    
    // Constrain position within boundaries
    if (left > minLeft && left < maxLeft) {
        left = (left - minLeft < maxLeft - left) ? minLeft : maxLeft;
    }
    if (top > minTop && top < maxTop) {
        top = (top - minTop < maxTop - top) ? minTop : maxTop;
    }
    
    menuData.position.left = left;
    menuData.position.top = top;
    
    // Update menu classes for positioning
    $menu.removeClass("menu-top menu-bottom menu-left menu-right");
    
    const distances = {
        top: top,
        bottom: parentHeight - (top + menuHeight),
        left: left,
        right: parentWidth - (left + menuWidth)
    };
    
    // Find closest edge
    const closestEdge = Object.keys(distances).reduce((closest, edge) => 
        distances[closest] < distances[edge] ? closest : edge
    );
    
    $menu.addClass("menu-" + closestEdge);
}

function sendHudAndMenuPositions() {
    const hudOffset = $hud.offset() || { left: 0, top: 0 };
    const menuOffset = $menu.offset() || { left: 0, top: 0 };
    
    const data = {
        hud: {
            left: hudOffset.left,
            top: hudOffset.top,
            width: $hud.outerWidth(),
            height: $hud.outerHeight()
        },
        menu: {
            left: menuOffset.left,
            top: menuOffset.top,
            width: $menu.outerWidth(),
            height: $menu.outerHeight()
        }
    };
    
    fetch(`https://${GetParentResourceName()}/updateHudMenuPosition`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data)
    });
}

// ============================================================================
// Message Event Handler
// ============================================================================

window.addEventListener("message", function(event) {
    const data = event.data;
    
    switch(data.action) {
        case 'dogshop':
            handleDogShop();
            break;
        case "dogstore":
            handleDogStore(data);
            break;
        case "input":
            handleInputDialog(data);
            break;
        case "drawtext":
            handleDrawText(data);
            break;
        case 'dogselect':
            handleDogSelect(data);
            break;
        case "dogname":
            $(".huddogname").text(data.name);
            break;
        case "dogstats":
            handleDogStats(data);
            break;
        case "openAnimations":
            handleAnimations(data);
            break;
        case "applyHudMenuPosition":
            applyHudMenuPosition(data.payload);
            break;
        case 'dogstatsdisable':
            disableDogStats();
            break;
        case "hudposition":
            enableHudPositioning();
            break;
        case 'openhud':
            toggleHudMenu();
            break;
        case "openradialmenu":
            handleRadialMenu();
            break;
        case "closeradialmenu":
            closeAllMenus();
            break;
        case "showtrain":
            handleTrainingMenu();
            break;
        case "developershow":
            handleDeveloperMenu(data);
            break;
        case "dogManageList":
            handleDogManageList(data);
            break;
        case "dogEditDev":
            handleDogEdit(data);
            break;
        case 'recievetagicon':
            handleTagIcon(data);
            break;
        case "recievetagtext":
            handleTagText(data);
            break;
    }
});

// ============================================================================
// Handler Functions
// ============================================================================

function handleDogShop() {
    $(".dogshop").css("display", "flex");
    $("input[name='dogname']").val('');
    
    if ($(".dogshop").css("display") === "flex") {
        $(".doghud").css("display", 'none');
        $(".dogactionmenu").css("display", "none");
    }
    
    applyLang();
}

function handleInputDialog(data) {
    updateInput(data.icon, data.name, data.title, data.inputlabel, data.placeholder, data.type);
    
    if ($(".input").css('display') === "flex") {
        $(".doghud").css("display", "none");
        $('.dogactionmenu').css("display", "none");
    }
    applyLang();
}

function handleDrawText(data) {
    if (data.type === "show") {
        $(".drawtext").removeClass("drawhide").addClass("drawshow").css('display', "flex");
        const content = data.content.replace(/\[(.*?)\]/g, '<p class="drawbtn">$1</p>');
        $('.draw-maintext').html(content);
        applyLang();
    } else if (data.type === "hide") {
        $(".drawtext").removeClass("drawshow").addClass('drawhide');
        setTimeout(() => {
            $(".drawtext").css("display", "none").removeClass("drawhide");
            $(".draw-maintext").html('');
        }, 400);
    }
}

function handleDogSelect(data) {
    $(".dogselector").css('display', "flex");
    const dogs = data.dogs;
    const $container = $('.dogselectorline');
    $container.html('');
    
    $(".avselect").off('click');
    $(".spawn").off("click");
    
    dogs.forEach(dog => {
        const breedName = getBreedDisplayName(dog.model);
        const dogElement = createDogElement(dog, breedName);
        $container.append(dogElement);
        setupDogElementHandlers(dogElement, dog);
    });
    
    // Add empty slots for new dogs
    if (dogs.length < 4) {
        const emptySlots = 4 - dogs.length;
        for (let i = 0; i < emptySlots; i++) {
            const emptySlot = createEmptyDogSlot();
            $container.append(emptySlot);
        }
    }
    
    applyLang();
}

function handleDogStats(data) {
    // Check if other menus are open
    const otherMenusOpen = [
        ".dogshop", ".input", ".developermenu", 
        ".trainmenu", ".animationmenu", ".dogstore"
    ].some(selector => $(selector).css("display") === 'flex');
    
    if (otherMenusOpen) {
        $(".doghud").css("display", "none");
        $(".dogactionmenu").css('display', "none");
        return;
    }
    
    // Show dog stats
    const breedName = getBreedDisplayName(data.model);
    $(".dogimage").attr("src", `assets/dogs/${breedName}.png`);
    
    // Update health
    const health = data.health - 100;
    $(".doghud .huddoghealth").text(`${lang.hud_health_label} – ${health}/100`);
    $(".dogactionmenu .huddoghealth").text(`${lang.hud_health_label} – ${health}`);
    $(".healthbar").html(renderHealthBar(health, "health"));
    
    // Update hunger
    $(".fooddetail").html(`${lang.hud_food_label} – ${data.hunger}`);
    $(".huddoghunger").text(data.hunger);
    $('.foodbar').html(renderHealthBar(data.hunger, "food"));
    
    // Update thirst
    $(".huddogthirst").text(data.thirst);
    $(".waterbar").html(renderHealthBar(data.thirst, "water"));
    $(".waterdetail").html(`${lang.hud_water_label} – ${data.thirst}`);
    
    // Update stats
    $(".attack-hud").html(`${data.attack} <span>/100</span>`);
    $(".defence-hud").html(`${data.defence} <span>/100</span>`);
    $(".stamina-hud").html(`${data.stamina} <span>/100</span>`);
    $(".smell-hud").html(`${data.smell} <span>/100</span>`);
    
    loadDogStats(health, data.hunger, data.thirst, data.stamina, data.smell, data.attack);
    
    // Show/hide HUD
    if (showHud) {
        $('.doghud').css("display", "flex");
    } else {
        $('.doghud').css("display", "none");
    }
    $(".dogactionmenu").css("display", 'flex');
    
    // Setup keyboard handler
    $(document).on("keydown", function(e) {
        if (e.key === 'o' || e.key === 'O' || e.which === 79) {
            const $menuElement = $(".dogactionmenu .menu");
            $menuElement.toggleClass("menu-active");
            
            setTimeout(() => {
                if (!$menuElement.hasClass("menu-active")) {
                    fetch(`https://${GetParentResourceName()}/closeactionmnu`, {
                        method: "POST",
                        headers: { 'Content-Type': "application/json" },
                        body: JSON.stringify({})
                    });
                }
            }, 200);
        }
    });
}

function handleAnimations(data) {
    $(".doghud").css('display', "none");
    $(".dogactionmenu").css("display", "none");
    $(".animationmenu").css("display", 'flex');
    
    $(".animation-item").off("click");
    $(".animation-item").each(function(index) {
        $(this).on("click", function() {
            const categories = ["search", 'order', "call", 'alert'];
            const category = categories[index];
            const animations = data.owner?.[category] || data.dog?.[category] || [];
            
            let html = '';
            animations.forEach((anim, idx) => {
                html += `
                    <div class="k9tarin-practice-item animation-subitem">
                        <h2><p class="number"><i>${idx + 1}</i></p> ${anim.label}</h2>
                    </div>
                `;
            });
            
            $(".sub-animationmenu .k9tarin-practice-list").html(html);
            $('.sub-animationmenu').css('display', "flex");
            $('.main-animationmenu').hide();
            
            $(".animation-subitem").off("click").on("click", function() {
                const animIndex = $(this).index();
                const selectedAnim = animations[animIndex];
                
                $.post(`https://${GetParentResourceName()}/playAnim`, JSON.stringify({
                    dict: selectedAnim.dict,
                    name: selectedAnim.name,
                    time: selectedAnim.time,
                    category: data.owner?.[category] ? 'owner' : "dog",
                    subcategory: category,
                    number: animIndex
                }));
            });
        });
    });
    
    $('.animation-back').on("click", function() {
        $(".sub-animationmenu").hide();
        $('.main-animationmenu').show();
    });
    
    applyLang();
}

function applyHudMenuPosition(payload) {
    if (payload.hud) {
        $(".doghud").css({
            'position': "absolute",
            'left': payload.hud.left + 'px',
            'top': payload.hud.top + 'px'
        });
    }
    
    if (payload.active !== undefined) {
        showHud = payload.active;
        if (showHud) {
            $(".doghud").css("display", "flex");
        } else {
            $(".doghud").css("display", "none");
        }
    }
    
    if (payload.menu) {
        $('.dogactionmenu').css({
            'position': "absolute",
            'left': payload.menu.left + 'px',
            'top': payload.menu.top + 'px'
        });
        
        updateMenuPosition({
            position: {
                left: payload.menu.left,
                top: payload.menu.top
            }
        });
    }
    
    if (showHud) {
        $('.doghud').css("display", "flex");
    }
    $(".dogactionmenu").css("display", "flex");
    applyLang();
}

function disableDogStats() {
    $(".dogactionmenu input[type='checkbox']:checked, .dogactionmenu input[type='radio']:checked")
        .prop("checked", false);
    $(".profile .actions").html('');
    $(".doghud").css("display", "none");
    $('.dogactionmenu').css("display", "none");
}

function enableHudPositioning() {
    $(".container").css('background', "radial-gradient(circle,rgba(27, 27, 27, 0.5) 0%, rgba(27, 27, 27, 0.83) 100%)");
    $(".container").append(`
        <p class="hud-label">
            <label class="switch">
                <input type="checkbox" class="hud-check">
                <span class="slider"></span>
            </label>
            ${lang.hud_toggle}
        </p>
    `);
    
    if (showHud) {
        $(".doghud").css("display", "flex");
        $('.hud-check').prop('checked', true);
    } else {
        $('.hud-check').prop('checked', false);
    }
    
    $(".dogactionmenu").css("display", 'flex');
    $menu.addClass('hudoverly');
    $hud.addClass("hudoverly");
    
    $(document).on('change', "input.hud-check[type='checkbox']", function() {
        const isChecked = $(this).is(':checked');
        showHud = isChecked;
        
        fetch(`https://${GetParentResourceName()}/showhud`, {
            method: "POST",
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({ show: isChecked })
        });
        
        if (isChecked) {
            $('.doghud').css('display', 'flex');
        } else {
            $(".doghud").css("display", "none");
        }
    });
    
    // Make menu draggable
    $menu.draggable({
        containment: 'parent',
        start: function() { $menu.addClass("dragging"); },
        drag: function(e, ui) { updateMenuPosition(ui); },
        stop: function() {
            $menu.removeClass("dragging");
            sendHudAndMenuPositions();
        }
    });
    
    $(".doghud").draggable({
        containment: "parent",
        start: function() { $('.doghud').addClass("dragging"); },
        stop: function() {
            $('.doghud').removeClass("dragging");
            sendHudAndMenuPositions();
        }
    });
    
    updateMenuPosition({ position: $menu.position() });
    applyLang();
}

function toggleHudMenu() {
    const $menuElement = $(".dogactionmenu .menu");
    const wasActive = $menuElement.hasClass("menu-active");
    $menuElement.toggleClass('menu-active');
    menufunc.backToSidebar();
    
    if (!wasActive) {
        menuclicks();
    }
    
    setTimeout(() => {
        if (!$menuElement.hasClass("menu-active")) {
            menuInitialized = false;
            fetch(`https://${GetParentResourceName()}/closeactionmnu`, {
                method: "POST",
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({})
            });
        }
    }, 200);
    
    applyLang();
}

// ============================================================================
// Helper Functions
// ============================================================================

function getBreedDisplayName(model) {
    const breedMap = {
        'evok9_shepherd': 'Shepherd',
        'evok9_pitbull': 'Pitbull',
        'evok9_doberman': 'Doberman',
        'a_c_rottweiler': 'Rottweiler',
        'a_c_husky': 'Husky',
        'a_c_retriever': 'Retriever'
    };
    return breedMap[model] || 'Unknown';
}

function createDogElement(dog, breedName) {
    const element = document.createElement('div');
    element.classList.add("dogitem");
    
    element.innerHTML = `
        <div class="select avselect">
            <div class="doginfo">
                <img src="assets/dogs/${breedName}.png" alt="" class="dogimage"> 
                <div class="moreinfo">
                    <div class="info-texts">
                        <div class="name-gen">
                            <p class="dogname">${dog.name}</p>
                            <p class="breed">${lang.select_breed}: ${breedName}</p>
                        </div>
                        <i class="ph ph-dots-three-vertical option-icon"></i>
                        <div class="actions-dialog">
                            <div class="action-item edit-dog">
                                <i class="ph ph-pencil-simple"></i> ${lang.select_edit}
                            </div>
                            <div class="action-item delete-dog">
                                <i class="ph ph-trash"></i> ${lang.select_delete}
                            </div>
                        </div>
                    </div>
                    <div class="stats">
                        <div class="statchild">
                            <i class="ph ph-heart stateicon"></i> ${dog.health - 100}
                        </div>
                        <div class="statchild">
                            <i class="ph ph-hamburger stateicon"></i> ${dog.hunger}
                        </div>
                        <div class="statchild">
                            <i class="ph ph-drop stateicon"></i> ${dog.thirst}
                        </div>
                    </div>
                </div>
            </div>
        </div>
    `;
    
    return element;
}

function setupDogElementHandlers(element, dog) {
    let clickCount = 0;
    
    $(element).on("click", function(e) {
        if ($(e.target).closest(".option-icon").length) return;
        
        selectDog($(this).find(".avselect"));
        
        if (clickCount < 1) {
            clickCount = 1;
            fetch(`https://${GetParentResourceName()}/previewDog`, {
                method: "POST",
                headers: { 'Content-Type': "application/json" },
                body: JSON.stringify({ dog: dog })
            });
            playSound('assets/sounds/dogselect.wav');
        } else if (clickCount > 0 && $(this).find(".stats").css('color') === "rgb(0, 245, 152)") {
            $(".dogselector").hide();
            clickCount = 0;
            fetch(`https://${GetParentResourceName()}/spawnseldog`, {
                method: "POST",
                headers: { 'Content-Type': "application/json" },
                body: JSON.stringify({ dog: dog })
            });
        }
    });
    
    // Edit handler
    $(element).find('.edit-dog').on('click', function() {
        $('.actions-dialog').hide();
        $(".dogselector").css("display", 'none');
        editDog(dog.name, dog);
        
        fetch(`https://${GetParentResourceName()}/editdog`, {
            method: "POST",
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({ dog: dog })
        });
    });
    
    // Delete handler
    $(element).find('.delete-dog').on("click", function() {
        $(".actions-dialog").hide();
        $('.dogselector').css("display", "none");
        
        fetch(`https://${GetParentResourceName()}/deletedog`, {
            method: "POST",
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({ dog: dog })
        });
    });
    
    // Options menu handler
    $(element).find(".option-icon").on("click", function() {
        clickCount = 0;
        $('.actions-dialog').hide();
        const dialog = $(this).siblings(".actions-dialog");
        
        if (dialog.css("display") === 'none') {
            dialog.css('display', "flex");
        } else {
            dialog.css("display", "none");
        }
    });
    
    // Close dialog when clicking outside
    $(document).on("click", function(e) {
        if (!$(e.target).closest(".actions-dialog").length && 
            !$(e.target).closest('.option-icon').length) {
            $('.actions-dialog').hide();
        }
    });
}

function createEmptyDogSlot() {
    const slot = document.createElement("div");
    slot.classList.add("dogitem");
    slot.innerHTML = `
        <div class="select">
            <div class="newdog">${lang.select_newdog}</div>
        </div>
    `;
    
    $(slot).find(".select").click(function() {
        createNewDog();
        playSound("assets/sounds/dogselect.wav");
    });
    
    return slot;
}

function selectDog(element) {
    // Reset all dogs
    $(".avselect").find(".statchild img").each(function() {
        const src = $(this).attr("src").replace("1.svg", ".svg");
        $(this).attr('src', src);
    });
    
    $(".avselect .stats").css("color", "var(--text-3)");
    $('.avselect').css('bottom', '');
    $('.avselect').css("box-shadow", '');
    $('.avselect').css("border", '');
    $(".spawnitems").css("display", 'none');
    
    // Highlight selected dog
    $(element).css("bottom", '10%');
    $(element).css("box-shadow", "inset 0 0 5vh var(--active-2)");
    $(element).css("border", ".1vh solid var(--active-1)");
    $(element).siblings(".spawnitems").css("display", "flex");
    $(element).find(".stats").css("color", "var(--active-1)");
    
    $(element).find(".statchild img").each(function() {
        const src = $(this).attr('src').replace(".svg", '1.svg');
        $(this).attr("src", src);
    });
}

function renderHealthBar(value, type) {
    let filledSegments = 0;
    
    if (value <= 0) filledSegments = 0;
    else if (value <= 25) filledSegments = 1;
    else if (value <= 50) filledSegments = 2;
    else if (value <= 75) filledSegments = 3;
    else if (value <= 100) filledSegments = 4;
    else filledSegments = 0;
    
    let html = '';
    const iconMap = {
        'food': '.ph-hamburger',
        'water': '.ph-droplet',
        'health': '.ph-heart'
    };
    
    if (value <= 0) {
        for (let i = 0; i < 4; i++) {
            html += '<div class="segment filled zero-health"></div>';
        }
        
        const selector = type === 'food' ? '.food' : 
                        type === 'water' ? '.water' : '.health';
        $(`${selector} ${iconMap[type]}`).addClass("lowheartbeat");
    } else {
        for (let i = 0; i < 4; i++) {
            html += `<div class="segment${i < filledSegments ? ' filled' : ''}"></div>`;
        }
        
        const selector = type === 'food' ? '.food' : 
                        type === 'water' ? '.water' : '.health';
        $(`${selector} ${iconMap[type]}`).removeClass("lowheartbeat");
    }
    
    return html;
}

function playSound(path) {
    const audio = new Audio(path);
    audio.volume = 0.2;
    audio.play();
}

// ============================================================================
// Dog Creation/Editing
// ============================================================================

function createNewDog() {
    $("input[name='dogname']").prop('disabled', false);
    $(".catbreed .lock").remove();
    $("input[name='dogname']").val('');
    isCreateMode = true;
    
    // Set default breed number (1 = Shepherd)
    if (dogBreed === 'nill') {
        dogBreed = 1;
    }

    // REMOVED LOCKING LOGIC to allow all buttons to work
    $(".cathat .lock, .catcollar .lock, .catglass .lock, .catdecals .lock, .catvest .lock").remove();
    
    $('.dogshop').css("display", "flex");
    $(".dogselector").css("display", "none");
    $(".submit-clothe").html(`<i class="ph ph-plus"></i> ${lang.appearance_create}`);
    
    handleDogShop();
}

function editDog(name, dog) {
    // Setup rotation controls
    document.addEventListener("keydown", e => {
        let rotationChange = 0;
        if (e.key === "ArrowLeft") rotationChange = -10;
        else if (e.key === "ArrowRight") rotationChange = 10;
        else return;
        
        fetch(`https://${GetParentResourceName()}/updateDogRotation`, {
            method: 'POST',
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({ rotationChange: rotationChange })
        }).catch(err => console.error("Error sending rotation update:", err));
    });
    
    $("input[name='dogname']").val(name).prop('disabled', true);
    $(".cathat .lock, .catcollar .lock, .catglass .lock, .catdecals .lock, .catvest .lock").remove();
    isCreateMode = false;
    
    const lock = $("<div class='lock'></div>");
    $(".catbreed").append(lock.clone());
    
    $('.dogshop').css("display", "flex");
    $('.dogselector').css("display", 'none');
    $(".submit-clothe").html(`<i class="ph ph-check"></i> ${lang.submit}`);
    
    currentEditingDog = dog;
    handleDogShop();
}

// ============================================================================
// Menu Controls
// ============================================================================

function menuclicks() {
    if (menuInitialized) return;
    menuInitialized = true;
    
    const buttons = $(".sidebar button");
    let activeIndex = buttons.index($(".sidebar button.active"));
    let rowIndex = 0;
    let isProcessing = false;
    let isSidebarMode = true;
    rowIndex = 0;
    
    $('.row').removeClass("focused");
    
    function isMenuOpen() {
        return $(".dogactionmenu .menu").hasClass("menu-active");
    }
    
    function resetRowFocus() {
        rowIndex = 0;
        $(".row").removeClass("focused");
    }
    
    function focusSidebarButton() {
        buttons.removeClass("focused");
        buttons.eq(activeIndex).addClass("focused");
    }
    
    function switchTab(index) {
        activeIndex = index;
        buttons.removeClass('active');
        $(".menu-content").removeClass("active");
        
        const activeButton = buttons.eq(activeIndex);
        activeButton.addClass("active");
        $('#' + activeButton.data("target")).addClass("active");
        
        isSidebarMode = true;
        resetRowFocus();
        focusSidebarButton();
    }
    
    function enterContentMode() {
        const rows = $(".menu-content.active").find('.row');
        if (rows.length > 0) {
            buttons.removeClass("focused");
            isSidebarMode = false;
            $('.row').removeClass("focused");
            rowIndex = 0;
            rows.eq(0).addClass("focused");
        }
    }
    
    function navigateRows(direction) {
        const rows = $(".menu-content.active").find(".row");
        if (rows.length === 0) return;
        
        rowIndex = (rowIndex + direction + rows.length) % rows.length;
        rows.removeClass('focused');
        rows.eq(rowIndex).addClass("focused");
    }
    
    function adjustRowValue(direction) {
        const rows = $(".menu-content.active").find('.row');
        const currentRow = rows.eq(rowIndex);
        const button = currentRow.find(direction === "right" ? ".next-btn" : '.prev-btn');
        button.trigger("click");
    }
    
    function activateCurrentRow() {
        if (!isMenuOpen() || isProcessing) return;
        isProcessing = true;
        
        const currentRow = $(".menu-content.active").find(".row").eq(rowIndex);
        const rowType = currentRow.data("type");
        
        if (rowType === 'check') {
            const checkbox = currentRow.find("input[type='checkbox']");
            const newState = !checkbox.prop("checked");
            checkbox.prop('checked', newState).trigger("change");
            
            const label = checkbox.siblings('.checkbox-label');
            if (label.length) {
                label.text(newState ? label.data('de') : label.data("normal"));
            }
            
            const action = newState ? 'on' : "off";
            const menuType = checkbox.closest('[data-menutype]').data('menutype');
            
            $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
                menu: menuType,
                option: action
            }));
        } else if (rowType === 'options') {
            const action = currentRow.find('.control-text').data("action");
            const menuType = currentRow.data("menutype");
            
            $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
                menu: menuType,
                option: action
            }));
        } else if (rowType === 'button') {
            const button = currentRow.find("button");
            const buttonText = button.text().trim();
            const menuType = currentRow.data("menutype");
            
            button.addClass('animated-btn');
            setTimeout(() => button.removeClass("animated-btn"), 1000);
            
            $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
                menu: menuType,
                option: buttonText
            }));
        }
        
        setTimeout(() => { isProcessing = false; }, 200);
    }
    
    function backToSidebar() {
        $(".row").removeClass("focused");
        isSidebarMode = true;
        focusSidebarButton();
    }
    
    function handleMenuAction(data) {
        if (!isMenuOpen()) return;
        
        if (isSidebarMode) {
            if (data.action === "hudright" || data.action === 'huddown') {
                if (activeIndex < buttons.length - 1) {
                    switchTab(activeIndex + 1);
                }
            } else if (data.action === 'hudleft' || data.action === "hudup") {
                if (activeIndex > 0) {
                    switchTab(activeIndex - 1);
                }
            } else if (data.action === "hudenter") {
                enterContentMode();
                rowIndex = 0;
            }
        } else {
            if (data.action === "huddown") {
                navigateRows(1);
            } else if (data.action === "hudup") {
                navigateRows(-1);
            } else if (data.action === "hudright") {
                adjustRowValue("right");
            } else if (data.action === "hudleft") {
                adjustRowValue('left');
            } else if (data.action === "hudenter") {
                activateCurrentRow();
            } else if (data.action === "hudback") {
                backToSidebar();
            }
        }
    }
    
    // Clear previous event handlers
    $(document).off('keydown');
    $(document).off("click", '.control-text');
    $(document).off("change", "input[type='checkbox']");
    $(".sidebar button").off("click");
    $(".controls .prev-btn").off('click');
    $(".controls .next-btn").off("click");
    
    // Setup sidebar button clicks
    buttons.on("click", function() {
        if (!isMenuOpen()) return;
        switchTab(buttons.index(this));
    });
    
    // Setup control buttons
    $(".controls").each(function() {
        const control = $(this);
        let labels = JSON.parse(control.attr("data-label") || '[]');
        const actions = JSON.parse(control.attr("data-action") || '[]');
        const controlId = control.attr('id');
        const textElement = control.find('.control-text');
        
        // Update labels based on language
        const labelMap = {
            'move-actions': lang.menu1_move_labels,
            'vehicle-actions': lang.menu1_vehicle_labels,
            'person-actions': lang.menu1_person_labels,
            'search-actions': lang.menu1_search_labels,
            'order-actions': lang.menu2_order_labels
        };
        
        if (labelMap[controlId] && control.data("label") !== labelMap[controlId]) {
            control.data("label", labelMap[controlId]);
            labels = labelMap[controlId];
        }
        
        control.data("currentIndex", 0);
        textElement.text(labels[0]).data('action', actions[0]);
        
        control.find('.prev-btn').on('click', function() {
            if (!isMenuOpen()) return;
            
            let index = control.data('currentIndex') || 0;
            index = (index - 1 + labels.length) % labels.length;
            control.data('currentIndex', index);
            textElement.text(labels[index]).data("action", actions[index]);
        });
        
        control.find(".next-btn").on('click', function() {
            if (!isMenuOpen()) return;
            
            let index = control.data('currentIndex') || 0;
            index = (index + 1) % labels.length;
            control.data("currentIndex", index);
            textElement.text(labels[index]).data("action", actions[index]);
        });
    });
    
    // Setup control text clicks
    $(document).on("click", ".control-text", function() {
        if (!isMenuOpen()) return;
        
        const action = $(this).data("action");
        const menuType = $(this).closest('.row').data("menutype");
        
        $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
            menu: menuType,
            option: action
        }));
    });
    
    // Setup checkbox change handler — updates the label text and forwards
    // the new state to Lua so checkboxes work with mouse clicks (not only with
    // the keyboard navigation Enter path).
    $(document).on("change", "input[type='checkbox']", function() {
        if (!isMenuOpen()) return;

        const $cb = $(this);
        const newState = $cb.prop("checked");

        // Update the visible label (Off / On, Attach / De attach, etc.)
        const $label = $cb.siblings(".checkbox-label");
        if ($label.length) {
            $label.text(newState ? $label.data("de") : $label.data("normal"));
        }

        // Forward the new state to the Lua side
        const $row = $cb.closest("[data-menutype]");
        const menuType = $row.data("menutype");
        if (!menuType) return;

        $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
            menu:   menuType,
            option: newState ? "on" : "off"
        }));
    });
    
    // Reset focus
    $(".row").removeClass("focused");
    $(".sidebar button").removeClass("focused");
    
    if (activeIndex === -1) {
        activeIndex = 0;
    }
    
    switchTab(activeIndex);
    focusSidebarButton();
    
    return {
        handleAction: handleMenuAction,
        isMenuOpen: isMenuOpen,
        backToSidebar: backToSidebar
    };
}

const menufunc = menuclicks();

$(document).ready(function() {
    // Consolidated Save Button Handler
    $(document).off('click', '.shopspawn').on('click', '.shopspawn', function() {
        console.log("[DEBUG] Save Appearance button clicked!");
        const $btn = $(this);
        $btn.addClass("animate-add");
        setTimeout(() => $btn.removeClass("animate-add"), 500);

        if (isCreateMode) {
            const name = $("input[name='dogname']").val();
            if (name && name.length > 0 && dogBreed !== "nill") {
                $.post(`https://${GetParentResourceName()}/createnewdog`, JSON.stringify({
                    name: name,
                    breed: dogBreed,
                    texture: selectedColor
                }));
                $(".dogselector, .dogshop").fadeOut(400);
                $.post(`https://${GetParentResourceName()}/closeuiMenu`, JSON.stringify({}));
            } else {
                const $input = $("input[name='dogname']");
                $input.css("border-color", "#ff4444").addClass("shake");
                setTimeout(() => $input.css("border-color", "").removeClass("shake"), 2000);
            }
        } else if (currentEditingDog) {
            $(".dogselector, .dogshop").fadeOut(400);
            $.post(`https://${GetParentResourceName()}/saveoutfitdog`, JSON.stringify({ 
                dog: currentEditingDog 
            }));
            $.post(`https://${GetParentResourceName()}/closeuiMenu`, JSON.stringify({}));
        }
    });
});

// ============================================================================
// Escape Key Handler
// ============================================================================

document.addEventListener('keydown', function(e) {
    if (e.key === "Escape") {
        $(".dogshop, .dogselector, .input, .dogstore, .trainmenu, .developermenu, .animationmenu, .radialmenu").fadeOut(200);
        $('.container').css("background", "transparent");
        $(".hud-label").remove();
        $menu.removeClass("hudoverly");
        $hud.removeClass("hudoverly");
        
        fetch(`https://${GetParentResourceName()}/closeuiMenu`, {
            method: 'POST',
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({})
        }).catch(() => {});
        
        fetch(`https://${GetParentResourceName()}/closeMenu`, {
            method: "POST",
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({})
        }).catch(() => {});

        menuInitialized = false;
        menuOpen = false;
        e.stopImmediatePropagation();
        e.preventDefault();
    }
});

// ============================================================================
// Container Alignment
// ============================================================================

if ($(".dogselector").css('display') === "flex") {
    $(".container").css("align-items", 'end');
    $(".container").css("justify-content", "center");
} else if ($('.dogshop').css("display") === "flex") {
    $('.container').css('align-items', "center");
    $(".container").css("justify-content", "center");
}

// ============================================================================
// Tabs Activation
// ============================================================================

$(document).ready(function() {
    activateTab(0);
    applyLang();
});

let activeLayout = 0;

function openHud() {
    const moreOption = $('.hudmoreoption');
    const header = $('.openheader');
    const duration = $(".huddur");
    
    moreOption.toggleClass("open");
    header.toggleClass("rotate");
    
    if (moreOption.hasClass('open')) {
        moreOption.css("height", "70%");
        duration.css("transform", 'rotate(180deg)');
        $(".huddoginfo").css("border", "none");
        $(".hudstats").css("display", 'none');
        $('.huddoginfo').css('background-color', "#001925f7");
        
        setTimeout(function() {
            $('.hudtabs').css("display", "flex");
            $(".hudsubmenu").css("display", "flex");
            $(".hudtabs").attr('tabindex', 0).focus();
            activeLayout = 0;
            $(".openhud").css("border", "solid .1vh #00344D");
        }, 500);
    } else {
        $('.hudtabs').css("display", "none");
        $('.hudsubmenu').css('display', "none");
        moreOption.css("height", '0%');
        duration.css("transform", "rotate(0deg)");
        $('.openhud').css("border", "none");
        
        setTimeout(function() {
            $(".huddoginfo").css("border", " .1vh solid #00344D");
            $('.hudstats').css('display', 'flex');
            $('.huddoginfo').css('background-color', "#001925e5");
        }, 500);
    }
}

// ============================================================================
// Shop/Clothing System
// ============================================================================

$(".catitem").click(function() {
    $("input[name='model']").val(0);
    $("input[name='texture']").val(0);
    
    if (!isCreateMode) {
        const category = $(this).data("cat");
        const items = clotheItems[category];
        $(".subshopmenu .shopheader .green").text($(this).text());

        let html = '';

        if (category === "food") {
            items.forEach(function(item) {
                html += `
                    <div class="shopitem">
                        <div class="sitimage">
                            <img src="${item.image}" alt="${item.name}" width="100%" height="100%">
                        </div>
                        <div class="sitdetails">
                            <div class="itemname">${item.name}</div>
                            <div class="addtob"></div>
                        </div>
                    </div>
                `;
            });

            $(".subshopitems").html(html);
            $('.mainshopmenu').hide();
            $(".subshopmenu").css("display", "flex");
        } else if (category !== "breed") {
            items.forEach(function(item) {
                html += `
                    <div class="shopitem clotheitem" data-clid="${item.clid}" data-cat="${category}" 
                         data-textures="${item.textures}">
                        <div class="itimage">
                            <img src="${item.image}" alt="${item.name}" width="100%" height="100%">
                        </div>
                        <div class="itdetails">
                            <div class="itemname">${item.name}</div>
                        </div>
                    </div>
                `;
            });

            $('.subshopitems').html(html);
            $(".mainshopmenu").hide();
            $(".subshopmenu").css("display", 'flex');
        }
    } else if (isCreateMode) {
        const category = $(this).data("cat");
        const items = clotheItems[category];
        $(".subshopmenu .shopheader .green em").text($(this).text());

        let html = '';

        if (category === "breed") {
            items.forEach(function(item) {
                html += `
                    <div class="shopitem clotheitem" style="background-image: url(${item.image});" 
                         data-clid="${item.clid}" data-cat="${category}" data-textures="${item.textures}">
                        <div class="itimage"></div>
                        <div class="itdetails">
                            <div class="itemname">${item.name}</div>
                        </div>
                    </div>
                `;
            });

            $(".subshopitems").html(html);
            $(".mainshopmenu").hide();
            $(".subshopmenu").css("display", "flex");
        } else {
            items.forEach(function(item) {
                html += `
                    <div class="shopitem clotheitem" data-clid="${item.clid}" data-cat="${category}" 
                         data-textures="${item.textures}">
                        <div class="itimage">
                            <img src="${item.image}" alt="${item.name}" width="100%" height="100%">
                        </div>
                        <div class="itdetails">
                            <div class="itemname">${item.name}</div>
                        </div>
                    </div>
                `;
            });

            $(".subshopitems").html(html);
            $(".mainshopmenu").hide();
            $(".subshopmenu").css("display", "flex");
        }
    }

    const firstItem = $(".subshopitems").children().eq(0);
    if (firstItem.length) {
        selectClothingItem(firstItem[0]);
    }
});

$('.subback').click(function() {
    $('.subshopmenu').hide();
    $('.mainshopmenu').show();
});

// Single delegated event handler for all shop items
$(document).off("click", ".shopitem").on('click', ".shopitem", function(e) {
    e.preventDefault();
    e.stopPropagation();
    selectClothingItem(this);
});

function selectClothingItem(element) {
    const $element = $(element);
    $(".clotheitem").removeClass("shopitemselected");
    $element.addClass("shopitemselected");
    
    maxTexture = parseInt($element.attr("data-textures")) || 0;
    selectedCategory = $element.attr('data-cat');
    selectedClothId = parseInt($element.attr("data-clid")) || 0;
    
    console.log("Selected Item:", selectedCategory, selectedClothId);

    $(".clothetexture input").val(0);
    selectedColor = 0;
    $("input[name='model']").val(selectedClothId);
    
    if (selectedCategory === "breed") {
        dogBreed = selectedClothId;
        $.post(`https://${GetParentResourceName()}/createdogprew`, JSON.stringify({
            breed: selectedClothId,
            texture: selectedColor
        }));
    } else if (selectedCategory) {
        $.post(`https://${GetParentResourceName()}/dogclothe`, JSON.stringify({
            category: selectedCategory,
            id: selectedClothId,
            color: selectedColor
        }));
    }
}

function updateTextureData() {
    if (selectedCategory === "breed") {
        $.post(`https://${GetParentResourceName()}/createdogprew`, JSON.stringify({
            breed: dogBreed,
            texture: selectedColor
        }));
    } else if (selectedCategory) {
        $.post(`https://${GetParentResourceName()}/dogclothe`, JSON.stringify({
            category: selectedCategory,
            id: selectedClothId,
            color: selectedColor
        }));
    }
}

// Texture controls
$(".plust").click(function() {
    let input = $(this).siblings("input[name='texture']");
    let value = parseInt(input.val());
    let max = parseInt(maxTexture);
    
    if (value < max) {
        input.val(value + 1);
        selectedColor = parseInt(input.val());
    } else {
        selectedColor = 0;
        input.val(selectedColor);
    }
    
    updateTextureData();
});

$('.minust').click(function() {
    let input = $(this).siblings("input[name='texture']");
    let value = parseInt(input.val());
    
    if (value > 0) {
        input.val(value - 1);
    } else {
        input.val(0);
    }
    
    selectedColor = parseInt(input.val());
    updateTextureData();
});

// Model controls
$(".plusm").click(function() {
    $("input[name='texture']").val(0);
    const totalItems = $('.subshopitems').children().length;
    let input = $(this).siblings("input[name='model']");
    let value = parseInt(input.val());
    
    if (value < totalItems - 1) {
        input.val(value + 1);
    } else {
        input.val(0);
    }
    
    value = parseInt(input.val());
    selecteditem = $(".subshopitems").children().eq(value);
    selectClothingItem(selecteditem);
});

$(".minusm").click(function() {
    $("input[name='texture']").val(0);
    let input = $(this).siblings("input[name='model']");
    let value = parseInt(input.val());
    
    if (value > 0) {
        input.val(value - 1);
    } else {
        input.val(0);
    }
    
    value = parseInt(input.val());
    selecteditem = $(".subshopitems").children().eq(value);
    selectClothingItem(selecteditem);
});

$("input[name='texture']").on("input", function() {
    let input = $(this);
    let value = parseInt(input.val());
    let max = parseInt(maxTexture);
    
    if (value < 0) {
        input.val(0);
        selectedColor = 0;
    } else if (value > max) {
        input.val(max);
        selectedColor = max;
    } else {
        selectedColor = value;
    }
    
    updateTextureData();
});

$("input[name='model']").on("input", function() {
    let input = $(this);
    let value = parseInt(input.val());
    const totalItems = $(".subshopitems").children().length;
    
    if (value < 0) {
        input.val(0);
        value = 0;
    } else if (value >= totalItems) {
        input.val(totalItems - 1);
        value = totalItems - 1;
    }
    
    selecteditem = $('.subshopitems').children().eq(value);
    selectClothingItem(selecteditem);
});

// ============================================================================
// Input Dialog System
// ============================================================================

function updateInput(icon, name, title, inputLabel, placeholder, type) {
    $(".input-title").text(title);
    $('.input-descreption').text(inputLabel);
    $(".inpu-dialog").attr("name", name);
    $(".inpu-dialog").attr("placeholder", placeholder);
    $(".inpu-dialog").siblings(".ph").addClass("ph-" + icon);
    $(".inpu-dialog").val('');
    $(".input").css("display", "flex");
    $('.inpu-dialog').focus();
}

$(".input").on("keydown", function(e) {
    if (e.key === "Enter") {
        const value = $('#input').val();
        const name = $("#input").attr("name");
        
        if (value) {
            fetch(`https://${GetParentResourceName()}/submitinput`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    type: "confirm",
                    name: name,
                    value: value
                })
            });
            
            $('.input').css("display", 'none');
            $(".input-title").text('');
            $(".input-descreption").text('');
            $("#input").attr("name", '');
            $("#input").attr("placeholder", '');
        }
    }
});

$(".confirm-button").on('click', function() {
    const value = $('#input').val();
    const name = $('#input').attr("name");
    
    if (value) {
        fetch(`https://${GetParentResourceName()}/submitinput`, {
            method: "POST",
            headers: { 'Content-Type': "application/json" },
            body: JSON.stringify({
                type: "confirm",
                name: name,
                value: value
            })
        });
        
        $(".input").css("display", "none");
        $('.input-title').text('');
        $(".input-descreption").text('');
        $("#input").attr("name", '');
        $("#input").attr("placeholder", '');
    }
});

$(".cancel-button").on('click', function() {
    $(".input").css('display', 'none');
    $(".input-title").text('');
    $(".input-descreption").text('');
    $("#input").attr("name", '');
    $("#input").attr("placeholder", '');
    $("#input").attr("type", '');
    $("#input").removeAttr("class").addClass("ph ph-text-align-left");
    
    fetch(`https://${GetParentResourceName()}/submitinput`, {
        method: "POST",
        headers: { 'Content-Type': "application/json" },
        body: JSON.stringify({ type: 'cancel' })
    });
});

// ============================================================================
// Store System
// ============================================================================

$(".shopbutton").on("click", function() {
    fetch(`https://${GetParentResourceName()}/openstore`, {
        method: "POST",
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
    
    $(".dogselector").css("display", "none");
    $(".dogstore").css("display", "flex");
    basket = { items: {} };
    $(".sttotalamount").text('$'+(0).toFixed(2));
});

$(".storeback").on("click", function() {
    $(".dogselector").css("display", "flex");
    $(".dogstore").css('display', "none");
    basket = { items: {} };
    $(".sttotalamount").text('$'+(0).toFixed(2));
});

function addToBasket(productId, quantity, price) {
    if (basket.items[productId]) {
        basket.items[productId].qty += quantity;
    } else {
        basket.items[productId] = {
            price: price,
            qty: quantity
        };
    }
    updateTotalAmount();
}

function updateTotalAmount() {
    let total = 0;
    $.each(basket.items, function(id, item) {
        total += item.price * item.qty;
    });
    $(".sttotalamount").text('$'+total.toFixed(2));
}

$(".substoreitems").on("click", '.staddtob', function() {
    const item = $(this).closest(".storeitem");
    const productId = item.data('product-id');
    const price = parseFloat(item.find(".stitemprice").text().replace('$', ''));
    const input = item.find(".quantity-input");
    const quantity = parseInt(input.val()) || 0;
    
    if (quantity > 0) {
        addToBasket(productId, quantity, price);
    }
    
    $(this).closest(".stitdetails").css("display", "none");
    item.find('.stitemamount').css('display', "flex");
});

$(".substoreitems").on('click', ".plus-amount", function() {
    const input = $(this).siblings(".quantity-input");
    let value = parseInt(input.val());
    input.val(value + 1);
    
    const item = $(this).closest(".storeitem");
    const productId = item.data("product-id");
    const price = parseFloat(item.find(".stitemprice").text().replace('$', '')); 
    
    addToBasket(productId, 1, price);
});

$(".substoreitems").on("input", ".quantity-input", function() {
    const input = $(this);
    const newQuantity = parseInt(input.val()) || 0;
    const item = input.closest(".storeitem");
    const productId = item.data("product-id");
    const price = parseFloat(item.find(".stitemprice").text().replace('$', '')); 
    
    if (newQuantity > 0) {
        const currentQty = basket.items[productId] ? basket.items[productId].qty : 0;
        const difference = newQuantity - currentQty;
        
        if (difference !== 0) {
            addToBasket(productId, difference, price);
        }
    } else {
        delete basket.items[productId];
        item.find(".stitdetails").css("display", "flex");
        item.find(".stitemamount").css("display", "none");
    }
    
    updateTotalAmount();
});

$(".substoreitems").on("click", ".minus-amount", function() {
    const input = $(this).siblings(".quantity-input");
    let value = parseInt(input.val());
    const item = $(this).closest(".storeitem");
    const productId = item.data("product-id");
    const price = parseFloat(item.find(".stitemprice").text().replace('$', '')); 
    
    if (value > 0) {
        input.val(value - 1);
        value -= 1;
        
        if (value === 0) {
            delete basket.items[productId];
            item.find(".stitdetails").css("display", 'flex');
            $(this).closest(".stitemamount").css("display", "none");
            $(this).siblings('.quantity-input').val(1);
        } else {
            addToBasket(productId, -1, price);
        }
    }
    
    updateTotalAmount();
});

// ============================================================================
// Dog Store Handler
// ============================================================================

function handleDogStore(data) {
    replaceDollarSigns(data.sign);
    currentSymbol = data.sign;
    
    const grid = $('.products-grid');
    grid.empty();
    
    let itemId = 1;
    data.shopItems.forEach(item => {
        grid.append(`
            <div class="product-card" data-id="${itemId}">
                <div class="product-image">
                    <img src="assets/items/${item.name}.png" alt="${item.name}">
                </div>
                <div class="product-info">
                    <h3 class="product-name">${item.label}</h3>
                    <div class="product-price">
                        <span class="price-tag">${item.price} $</span>
                    </div>
                </div>
                <button class="add-to-cart-btn" data-id="${itemId}" data-name="${item.name}" 
                        data-price="${item.price}" data-image="assets/items/${item.name}.png">
                    <i class="ph ph-basket"></i> ${lang.shop_add}
                </button>
            </div>
        `);
        itemId++;
    });
    
    $(".dogselector").css('display', "none");
    $(".dogstore").css("display", 'flex');
    
    $('.add-to-cart-btn').on("click", function() {
        const btn = $(this);
        const product = {
            id: btn.data('id'),
            name: btn.data("name"),
            price: btn.data("price"),
            image: btn.data("image"),
            quantity: 1
        };
        
        const existingIndex = cart.findIndex(item => item.id === product.id);
        
        if (existingIndex !== -1) {
            cart[existingIndex].quantity++;
            updateCartItemQuantity(cart[existingIndex].id, cart[existingIndex].quantity);
        } else {
            cart.push(product);
            addCartItemToDOM(product);
        }
        
        btn.addClass("animate-add");
        setTimeout(function() {
            btn.removeClass('animate-add');
        }, 700);
        
        updateTotal();
    });
}

function addCartItemToDOM(product) {
    const html = `
        <div class="cart-item" data-id="${product.id}">
            <div class="cart-item-image">
                <img src="${product.image}" alt="${product.name}">
            </div>
            <div class="cart-item-details">
                <div class="cart-item-name">${product.name}</div>
                <div class="cart-item-price">${product.price}$</div>
            </div>
            <div class="cart-item-quantity">
                <div class="quantity-control">
                    <button class="quantity-btn decrease-btn">-</button>
                    <span class="quantity-display">${product.quantity}</span>
                    <button class="quantity-btn increase-btn">+</button>
                </div>
            </div>
            <button class="remove-btn">
                <i class="ph ph-trash"></i>
            </button>
        </div>
    `;
    
    $("#cart-items").append(html);
    initializeCartItemHandlers(product.id);
}

function initializeCartItemHandlers(productId) {
    const item = $(`.cart-item[data-id="${productId}"]`);
    
    item.find(".increase-btn").on("click", function() {
        const index = cart.findIndex(p => p.id === productId);
        if (index !== -1) {
            cart[index].quantity++;
            updateCartItemQuantity(productId, cart[index].quantity);
            updateTotal();
        }
    });
    
    item.find(".decrease-btn").on("click", function() {
        const index = cart.findIndex(p => p.id === productId);
        if (index !== -1) {
            if (cart[index].quantity > 1) {
                cart[index].quantity--;
                updateCartItemQuantity(productId, cart[index].quantity);
            } else {
                cart.splice(index, 1);
                item.fadeOut(300, function() {
                    $(this).remove();
                });
            }
            updateTotal();
        }
    });
    
    item.find(".remove-btn").on("click", function() {
        const index = cart.findIndex(p => p.id === productId);
        if (index !== -1) {
            cart.splice(index, 1);
            item.fadeOut(300, function() {
                $(this).remove();
            });
            updateTotal();
        }
    });
}

function updateCartItemQuantity(productId, quantity) {
    const item = $(`.cart-item[data-id="${productId}"]`);
    item.find(".quantity-display").text(quantity);
}

function updateTotal() {
    let total = 0;
    cart.forEach(item => {
        total += item.price * item.quantity;
    });
    $(".total-price").text('$' + total.toFixed(2));
    $(".total-price").addClass("highlight");
    setTimeout(function() {
        $(".total-price").removeClass("highlight");
    }, 300);
}

$(".payment-btn").on("click", function() {
    if (cart.length === 0) return;
    
    const paymentType = $(this).hasClass("bank-btn") ? 'card' : "cash";
    processPayment(paymentType);
});

function processPayment(paymentType) {
    const total = calculateTotal();
    
    fetch(`https://${GetParentResourceName()}/purchase`, {
        method: "POST",
        headers: { 'Content-Type': "application/json" },
        body: JSON.stringify({
            type: paymentType,
            basket: cart,
            total: total
        })
    });
    
    $(".dogstore").css("display", "none");
    cart = [];
    $('#cart-items').empty();
    updateTotal();
}

function calculateTotal() {
    return cart.reduce((sum, item) => sum + item.price * item.quantity, 0);
}

// ============================================================================
// Radial Menu System
// ============================================================================

function handleRadialMenu() {
    applyLang();
    openRadialMenu();
    initRadialMenu();
    $(".menu-center").addClass("active");
}

function initRadialMenu() {
    bindRadialEvents();
    setupAnimationDirections();
}

function setupAnimationDirections() {
    $("[data-menu='vehicle']").attr("data-direction", 'X');
    $("[data-menu='search-left']").attr("data-direction", 'X');
    $("[data-menu='search-right']").attr("data-direction", 'X');
    $("[data-menu='action']").attr("data-direction", 'X');
}

function bindRadialEvents() {
    $menuItems.on("click", openSubmenu);
    $closeButton.on("click", closeAllMenus);
    $submenuBacks.on("click", closeSubmenu);
    
    $(document).on("keydown", function(e) {
        if (e.key === "Escape") {
            closeAllMenus();
        }
    });
}

function openRadialMenu() {
    $menuContainer.fadeIn(150, function() {
        $radialMenu.addClass('active');
        animateMenuItemsIn();
        menuOpen = true;
    });
}

function animateMenuItemsIn() {
    $menuItems.each(function(index) {
        const item = $(this);
        const menu = item.data("menu");
        let transform;
        
        switch(menu) {
            case "vehicle":
                transform = "translateX(-50%) scale(1)";
                break;
            case "search":
                transform = "translateY(-50%) scale(1)";
                break;
            case "move":
                transform = "translateY(-50%) scale(1)";
                break;
            case "person":
                transform = "translateX(-50%) scale(1)";
                break;
            default:
                transform = 'scale(1)';
        }
        
        setTimeout(function() {
            item.css({
                opacity: 1,
                transform: transform
            });
        }, index * 75);
    });
}

function animateMenuItemsOut() {
    $menuItems.each(function(index) {
        const item = $(this);
        const menu = item.data("menu");
        let transform;
        
        switch(menu) {
            case 'vehicle':
                transform = "translateX(-50%) scale(0.8)";
                break;
            case "search":
                transform = "translateY(-50%) scale(0.8)";
                break;
            case "move":
                transform = "translateY(-50%) scale(0.8)";
                break;
            case 'person':
                transform = "translateX(-50%) scale(0.8)";
                break;
            default:
                transform = "scale(0.8)";
        }
        
        item.css({
            opacity: 0,
            transform: transform
        });
    });
}

function closeAllMenus() {
    $submenus.removeClass("active");
    activeSubmenu = null;
    animateMenuItemsOut();
    $radialMenu.removeClass("active");
    
    setTimeout(function() {
        $menuContainer.fadeOut(150);
        menuOpen = false;
    }, 300);
}

function openSubmenu(e) {
    e.stopPropagation();
    const menuName = $(this).data("menu");
    activeSubmenu = menuName;
    $(this).addClass("active");
    animateMenuItemsOut();
    
    setTimeout(function() {
        $(`#${menuName}-submenu`).addClass("active");
        animateSubmenuItems($(`#${menuName}-submenu`));
    }, 150);
}

function animateSubmenuItems(submenu) {
    const items = submenu.find(".submenu-item");
    
    items.each(function(index) {
        const item = $(this);
        setTimeout(function() {
            if (index === 0) {
                item.css({
                    opacity: 1,
                    transform: "translateX(-50%) scale(1)"
                });
            } else if (index === 3) {
                item.css({
                    opacity: 1,
                    transform: "translateX(-50%) scale(1)"
                });
            } else {
                item.css({
                    opacity: 1,
                    transform: "translateY(-50%) scale(1)"
                });
            }
        }, index * 70);
    });
    
    setTimeout(function() {
        submenu.find(".submenu-back").css({
            opacity: 1,
            transform: "translate(-50%, -50%) scale(1)"
        });
    }, items.length * 70);
}

function closeSubmenu(e) {
    e.stopPropagation();
    const menuName = activeSubmenu;
    $(`#${menuName}-submenu`).addClass("closing");
    
    setTimeout(function() {
        $(`#${menuName}-submenu`).removeClass("active closing");
        $(`.menu-item[data-menu="${menuName}"]`).removeClass("active");
        activeSubmenu = null;
        animateMenuItemsIn();
    }, 250);
}

function sendDataToGame(action, data) {
    if (window.invokeNative) {
        $.post(`https://${GetParentResourceName()}/dogaction`, JSON.stringify({
            menu: data.menu,
            option: data.action
        }));
    }
}

$(".submenu-item").on("click", function() {
    const menuName = $(this).parent().attr('id').replace('-submenu', '');
    const action = $(this).data("action").toLowerCase();
    
    $(this).addClass("selected");
    
    setTimeout(function() {
        sendDataToGame("menuAction", {
            menu: menuName,
            action: action
        });
        closeAllMenus();
        
        setTimeout(function() {
            $('.submenu-item').removeClass("selected");
        }, 300);
    }, 150);
});

// ============================================================================
// Training Menu
// ============================================================================

function handleTrainingMenu() {
    $('.doghud').css("display", "none");
    $(".dogactionmenu").css("display", 'none');
    $(".trainmenu").css('display', "flex");
    applyLang();
}

$(".k9tarin-practice-item").off("click").on("click", function() {
    $(".k9tarin-practice-item").removeClass("k9tarin-active");
    $(this).addClass('k9tarin-active');
    
    const practiceText = $(this).find('h2').text();
    $('.train-start').html(`<i class="ph ph-flag"></i> ${lang.train_start_btn} ${practiceText}`);
});

$(".train-start").off("click").on("click", function() {
    const practiceType = $('.k9tarin-active').data("practice");
    
    fetch(`https://${GetParentResourceName()}/starttraining`, {
        method: "POST",
        headers: { 'Content-Type': "application/json" },
        body: JSON.stringify({ type: practiceType })
    });
    
    $(".trainmenu").hide();
    $('.k9tarin-practice-item').removeClass("k9tarin-active");
    $(".train-start").html(`<i class="ph ph-flag"></i> ${lang.train_start_practice}`);
});

// ============================================================================
// Developer Menu
// ============================================================================

function handleDeveloperMenu(data) {
    $(".developermenu").css('display', "flex");
    const houseList = $(".devhouse-list");
    houseList.empty();
    
    if (data.houses.length === 0) {
        houseList.append(`
            <div class="no-houses" style="text-align: center; margin-top: 2vh; color: #999;">
                <i class="ph ph-house-line" style="font-size: 2rem;"></i>
                <p style="margin-top: 0.5vh;">No houses have been created yet.</p>
            </div>
        `);
    } else {
        data.houses.forEach(house => {
            const jobBadges = house.jobs.map(jobName => {
                const job = data.jobs.find(j => j.name === jobName);
                if (!job) {
                    return `<span>${jobName}</span>`;
                }
                return `
                    <span class="badge police" style="background-color: ${job.color}1a; color: ${job.color};">
                        <i class="ph ${job.icon}"></i> ${job.label}
                    </span>
                `;
            }).join('');
            
            houseList.append(`
                <div class="card" data-houseid="${house.id}">
                    <div class="card-header">
                        <div class="card-title">${house.name}</div>
                        <i class="ph ph-trash remove-icon remove-house" onclick="removeHouse(this)"></i>
                    </div>
                    <div class="badges">${jobBadges}</div>
                </div>
            `);
        });
    }
    
    jobs = data.jobs;
    applyLang();
}

function handleDogManageList(data) {
    let dogList = $(".dog-list");
    dogList.empty();
    dogList.html(`
        <div class="input-box" style="margin-bottom: 1.4815vh; width: 90%;">
            <i class="ph ph-magnifying-glass"></i>
            <input type="text" class="gentitle search-dogs" placeholder="${lang.dev_search_placeholder}" style="width: 100%;">
        </div>
    `);
    
    if (data.dogs.length === 0) {
        dogList.append(`
            <div class="no-dogs" style="text-align: center; margin-top: 2vh; color: #999;">
                <i class="ph ph-dog" style="font-size: 2rem;"></i>
                <p style="margin-top: 0.5vh;">No dogs have been added yet.</p>
            </div>
        `);
    } else {
        data.dogs.forEach(dog => {
            const breedName = dog.breed === "German Shepherd" ? "Shepherd" : dog.breed;
            dogList.append(`
                <div class="dog-card">
                    <img src="assets/dogs/${breedName}.png" class="dog-img" />
                    <div class="dog-info">
                        <div class="dog-name">${dog.name}</div>
                        <div class="dog-meta">
                            <span><i class="ph ph-crown"></i>${dog.owner}</span> 
                            <span><i class="ph ph-dog"></i>${dog.breed}</span>
                        </div>
                    </div>
                    <button class="edit-btn edit-dog-list" data-dogid="${dog.id}">
                        <i class="ph ph-pencil-simple"></i>
                    </button>
                </div>
            `);
        });
    }
    
    applyLang();
}

function handleDogEdit(data) {
    const section = $(".dogmanage-menu .section");
    section.empty();
    
    const breedName = data.dog.breed === "German Shepherd" ? 'Shepherd' : data.dog.breed;
    
    section.append(`
        <div class="dog-card">
            <img src="assets/dogs/${breedName}.png" class="dog-img" />
            <div class="dog-info">
                <div class="dog-name">${data.dog.name}</div>
                <div class="dog-meta">
                    <span><i class="ph ph-crown"></i> ${data.dog.ownerName}</span>
                    <span><i class="ph ph-dog"></i> ${data.dog.breed}</span>
                </div>
            </div>
        </div>

        <div class="box-c">
            <label class="label">Action</label>
            <div class="buttons">
                <button class="btn revive-managedog" data-id="${data.dog.id}">
                    <i class="ph ph-arrow-counter-clockwise"></i> Revive
                </button>
                <button class="btn delete-managedog" data-id="${data.dog.id}">
                    <i class="ph ph-trash"></i> Delete
                </button>
            </div>
        </div>

        <div class="box-c">
            <label class="label">Dog Name</label>
            <div class="input-box">
                <i class="ph ph-paw-print"></i>
                <input type="text" class="gentitle dev-name" data-id="${data.dog.id}" 
                       placeholder="Dog Name" value="${data.dog.name}" style="width: 100%;">
            </div>
        </div>  

        <div class="box-c">
            <label class="label">Dog Stat's</label>
            <div class="stat-grid">
                <div class="stat-box">
                    <div class="stat-label"><i class="ph ph-sword icon-red"></i> Attack</div>
                    <div class="stat-value">
                        <input type="number" class="metavalue dev-attack" value="${data.dog.attack}">
                        <span>/100</span>
                    </div>
                </div>
                <div class="stat-box">
                    <div class="stat-label"><i class="ph ph-shield-checkered icon-blue"></i> Defence</div>
                    <div class="stat-value">
                        <input type="number" class="metavalue dev-defence" value="${data.dog.defence}">
                        <span>/100</span>
                    </div>
                </div>
                <div class="stat-box">
                    <div class="stat-label"><i class="ph ph-person-simple-run icon-green"></i> Stamina</div>
                    <div class="stat-value">
                        <input type="number" class="metavalue dev-stamina" value="${data.dog.stamina}">
                        <span>/100</span>
                    </div>
                </div>
                <div class="stat-box">
                    <div class="stat-label"><i class="ph ph-waves icon-cyan"></i> Smell</div>
                    <div class="stat-value">
                        <input type="number" class="metavalue dev-smell" value="${data.dog.smell}">
                        <span>/100</span>
                    </div>
                </div>
            </div>
        </div>
    `);
    
    applyLang();
}

// Developer menu event handlers
$(".developermenu").on("click", ".edit-dog-list", function(e) {
    e.preventDefault();
    $(".dogmanage-menu").css("display", 'flex');
    $(".doglist-menu").css("display", "none");
    $(".tab").removeClass('active');
    setTimeout(() => {
        $(".dogs-side").addClass("active");
    }, 200);
    
    let dogId = $(this).data('dogid');
    $.post(`https://${GetParentResourceName()}/editdogdev`, JSON.stringify({ dogid: dogId }));
});

$(".developermenu").on("click", ".revive-managedog", function(e) {
    e.preventDefault();
    let dogId = $(this).data('id');
    
    $.post(`https://${GetParentResourceName()}/ReviveorDeleteDogEditDev`, JSON.stringify({
        action: "revive",
        dogid: dogId
    }));
    
    $(".dogmanage-menu").css("display", "none");
    setTimeout(function() {
        $(".dogmanage-menu").css("display", "flex");
        $.post(`https://${GetParentResourceName()}/editdogdev`, JSON.stringify({ dogid: dogId }));
    }, 200);
});

$(".developermenu").on('click', ".delete-managedog", function(e) {
    e.preventDefault();
    let dogId = $(this).data('id');
    
    $.post(`https://${GetParentResourceName()}/ReviveorDeleteDogEditDev`, JSON.stringify({
        action: "delete",
        dogid: dogId
    }));
    
    $(".houselist-menu").css("display", 'none');
    $(".dogmanage-menu").css("display", "none");
    $(".doglist-menu").css("display", "flex");
    $('.tab').removeClass("active");
    setTimeout(() => {
        $('.dogs-side').addClass("active");
    }, 200);
    
    $.post(`https://${GetParentResourceName()}/managedogdev`, JSON.stringify({}));
});

$('.developermenu').on("click", ".save-managedog", function(e) {
    e.preventDefault();
    const section = $(".dogmanage-menu .section");
    const dogData = {
        id: section.find(".delete-managedog").data('id'),
        name: section.find('.dev-name').val(),
        attack: parseInt(section.find('.dev-attack').val()) || 0,
        defence: parseInt(section.find(".dev-defence").val()) || 0,
        stamina: parseInt(section.find(".dev-stamina").val()) || 0,
        smell: parseInt(section.find(".dev-smell").val()) || 0
    };
    
    $.post(`https://${GetParentResourceName()}/SaveDogEditMenu`, JSON.stringify(dogData));
});

$('.managedog-back').off("click").on('click', function() {
    $(".houselist-menu").css('display', "none");
    $(".housecreate-menu").css("display", "none");
    $(".dogmanage-menu").css('display', "none");
    $.post(`https://${GetParentResourceName()}/managedogdev`, JSON.stringify({}));
    $(".doglist-menu").css("display", "flex");
});

$(".developermenu").on("input", ".search-dogs", function(e) {
    const searchTerm = $(this).val().toLowerCase();
    
    $(".dog-list .dog-card").each(function() {
        const name = $(this).find(".dog-name").text().toLowerCase();
        const owner = $(this).find(".dog-meta i.ph-crown").parent().text().toLowerCase();
        const breed = $(this).find(".dog-meta i.ph-dog").parent().text().toLowerCase();
        
        if (name.includes(searchTerm) || owner.includes(searchTerm) || breed.includes(searchTerm)) {
            $(this).show();
        } else {
            $(this).hide();
        }
    });
});

function applyLang() {
    $('[data-lang]').each(function() {
        const key = $(this).data('lang');
        if (typeof lang !== 'undefined' && lang[key]) {
            const translatedText = lang[key];
            if ($(this).find('i').length > 0) {
                // Preserve icon if it exists
                const icon = $(this).find('i').prop('outerHTML');
                $(this).html(icon + translatedText);
            } else {
                $(this).text(translatedText);
            }
        }
    });

    $('[data-lang-placeholder]').each(function() {
        const key = $(this).data('lang-placeholder');
        if (typeof lang !== 'undefined' && lang[key]) {
            $(this).attr('placeholder', lang[key]);
        }
    });
}

// Run when developer menu is displayed
function runWhenDisplayedFlex(selector, callback) {
    const element = document.querySelector(selector);
    if (!element) return;
    
    let hasRun = false;
    const observer = new MutationObserver(() => {
        const style = window.getComputedStyle(element);
        if (style.display === "flex" && !hasRun) {
            hasRun = true;
            callback();
        }
    });
    
    observer.observe(element, {
        attributes: true,
        attributeFilter: ["style"]
    });
    
    if (window.getComputedStyle(element).display === "flex" && !hasRun) {
        hasRun = true;
        callback();
    }
}

// Delegated handler for the /k9manage Create button — works even if the
// developermenu container hasn't fired the MutationObserver yet (e.g. when
// the resource folder name does not match GetParentResourceName output, or
// if the observer's hasRun flag is set before binding completes).
$(document).off("click.createhouse").on("click.createhouse", ".createhouse-btn", function() {
    const houseName = $(".house-name").val().trim();
    const minGrade = $(".min-grade").val().trim();

    if (!selectedModel) {
        $(".model-card").css("border-color", "#ff4444");
        setTimeout(() => $(".model-card").css("border-color", ""), 1500);
        return;
    }
    if (!houseName) {
        $(".house-name").css("border-color", "#ff4444");
        setTimeout(() => $(".house-name").css("border-color", ""), 1500);
        return;
    }

    const departments = [];
    $(".access-grid input:checked").each(function() {
        departments.push($(this).data("name"));
    });

    const houseData = {
        model: selectedModel,
        name: houseName,
        minimumgrade: minGrade,
        departments: departments
    };

    console.log("[k9manage] createhouse →", houseData);
    $.post(`https://${GetParentResourceName()}/createhouse`, JSON.stringify({ house: houseData }));

    $(".gentitle").val("");
    $(".access-grid input").prop("checked", false);
    $(".model-card").removeClass("selected");
    selectedModel = null;
    $(".developermenu").css("display", "none");
});

// Delegated handler for selecting a house model card — same reason as above.
$(document).off("click.modelcard").on("click.modelcard", ".model-card", function() {
    $(".model-card").removeClass("selected");
    $(this).addClass("selected");
    selectedModel = $(this).find("span").data("house");
    console.log("[k9manage] selectedModel →", selectedModel);
});

runWhenDisplayedFlex(".developermenu", function() {
    if (!developClickBound) {
        developClickBound = true;
        
        setTimeout(() => {
            $(".house-side").off("click").on("click", function() {
                $(".houselist-menu").css('display', "flex");
                $(".doglist-menu").css("display", "none");
                $(".tab").removeClass("active");
                setTimeout(() => {
                    $(".house-side").addClass("active");
                }, 200);
            });
            
            $(".dogs-side").off("click").on("click", function() {
                $.post(`https://${GetParentResourceName()}/managedogdev`, JSON.stringify({}));
                $('.houselist-menu').css("display", 'none');
                $(".doglist-menu").css("display", 'flex');
                $(".tab").removeClass("active");
                setTimeout(() => {
                    $('.dogs-side').addClass("active");
                }, 200);
            });
            
            $('.create-house').off("click").on('click', function() {
                $(".jobs-grid").html('');
                jobs.forEach(job => {
                    $(".jobs-grid").append(`
                        <label>
                            <input type="checkbox" data-name="${job.name}"/> ${job.label}
                        </label>
                    `);
                });
                
                $(".houselist-menu").css("display", "none");
                $(".doglist-menu").css("display", "none");
                $('.housecreate-menu').css("display", 'flex');
                $(".tab").removeClass('active');
                setTimeout(() => {
                    $(".house-side").addClass("active");
                }, 200);
            });
            
            $(".house-back").off("click").on('click', function() {
                $(".houselist-menu").css('display', 'flex');
                $(".doglist-menu").css("display", "none");
                $('.housecreate-menu').css("display", "none");
                $(".tab").removeClass("active");
                setTimeout(() => {
                    $(".house-side").addClass("active");
                }, 200);
            });
            
            $(".model-card").off("click").on("click", function() {
                $('.model-card').removeClass("selected");
                $(this).addClass("selected");
                selectedModel = $(this).find("span").data("house");
            });
            
            // Note: the .createhouse-btn click is handled by the delegated
            // listener above (in case this observer never fires).
            
            $(document).off("click.removehouse").on("click.removehouse", ".remove-house", function() {
                let houseId = $(this).closest(".card").data("houseid");
                $.post(`https://${GetParentResourceName()}/deletehousedev`, JSON.stringify({ houseId: houseId }));
                $('.developermenu').css("display", "none");
            });
        }, 200);
    }
});

function removeHouse(element) {
    let houseId = $(element).closest(".card").data("houseid");
    $.post(`https://${GetParentResourceName()}/deletehousedev`, JSON.stringify({ houseId: houseId }));
    $(".developermenu").css("display", "none");
}

// ============================================================================
// Tag System
// ============================================================================

function handleTagIcon(data) {
    const actions = $(".profile .actions");
    const tag = $(`<p class="tag ${data.color}" data-reason="${data.reason}">
        <i class="ph ph-${data.icon}"></i>
    </p>`);
    
    if (data.stats) {
        if (actions.find(`.tag.${data.color}[data-reason="${data.reason}"]`).length === 0) {
            actions.append(tag);
        }
    } else {
        actions.find(`.tag[data-reason="${data.reason}"]`).remove();
    }
}

function handleTagText(data) {
    const actions = $(".profile .actions");
    const existingTag = actions.find(".tag.tagtext");
    const content = `<i class="ph ph-${data.icon}"></i>${data.text}`;
    
    if (existingTag.length > 0) {
        if (existingTag.html() !== content) {
            existingTag.html(content);
            $(".doghud .tagtext").removeClass('tag-animate');
            void existingTag[0].offsetWidth;
            $(".doghud .tagtext").addClass("tag-animate");
        }
    } else {
        const newTag = $(`<p class="tag tagtext gray">${content}</p>`);
        $(".doghud .tagtext").addClass('tag-animate');
        actions.prepend(newTag);
    }
}

// ============================================================================
// Currency Symbol Replacement
// ============================================================================

function replaceDollarSigns(symbol) {
    $("body").find('*').addBack().contents().each(function() {
        if (this.nodeType === 3 && this.nodeValue.includes('$')) {
            this.nodeValue = this.nodeValue.replace(/\$/g, symbol);
        }
    });
}

const observer = new MutationObserver(function(mutations) {
    mutations.forEach(function(mutation) {
        mutation.addedNodes.forEach(function(node) {
            if (node.nodeType === 1 && $(node).is(":visible")) {
                replaceDollarSigns(currentSymbol);
            }
        });
        
        if (mutation.type === 'attributes' && mutation.attributeName === "style") {
            const element = $(mutation.target);
            if (element.is(':visible')) {
                replaceDollarSigns(currentSymbol);
            }
        }
    });
});

observer.observe(document.body, {
    childList: true,
    subtree: true,
    attributes: true,
    attributeFilter: ["style"]
});

// ============================================================================
// Escape Key Animation
// ============================================================================

$(document).on("keydown", function(e) {
    if (e.key === "Escape") {
        const keyButton = $(".key-button");
        keyButton.addClass("animate-esc");
        setTimeout(function() {
            keyButton.removeClass('animate-esc');
        }, 700);
    }
});