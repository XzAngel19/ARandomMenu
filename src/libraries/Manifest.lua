export type ModuleEntry = {
    path: string,
    name: string,
    category: string,
}

export type GamePlaceEntry = {
    placeId: number,
    module: string,
    displayName: string,
}

export type CategoryCatalog = {
    order: {string},
    aliases: {[string]: string},
    default: string,
}

export type Manifest = {
    version: number,
    categories: CategoryCatalog,
    cards: {[string]: string},
    widgets: string,
    core: {string},
    libraries: {string},
    modules: {ModuleEntry},
    gamePlaces: {GamePlaceEntry},
    gameModules: {[string]: {string}},
}

local Manifest: Manifest = {
    version = 1,

    -- v138.9: the catalog also owns the windows. Wurst.lua and ClickGui.lua used
    -- to keep their own copies of these two lists, which is exactly how a card
    -- ended up in one window in the menu and another one in the code.
    categories = {
        order = {
            "Exploits",
            "Utilities",
            "World",
            "Render",
            "Blocks",
            "Items",
        },
        aliases = {
            ["Combat"] = "Exploits",
            ["Blatant"] = "Exploits",
            ["Movement"] = "World",
            ["Other"] = "Utilities",
            ["Visuals"] = "Render",
            ["Protection"] = "Utilities",
            ["Utility"] = "Utilities",
            ["Spoof"] = "Utilities",
            ["Fun"] = "Utilities",
            ["General"] = "Utilities",
            ["Player"] = "World",
        },
        default = "Utilities",
    },

    -- Display name of a card -> window. Only consulted when the card does not
    -- pass categoryName itself.
    cards = {
        -- <arandommenu:cards> managed by tools/card.py
        ["Aimbot"] = "Exploits",
        ["AnimationPlayer"] = "World",
        ["AntiAFK"] = "World",
        ["AntiFling"] = "Utilities",
        ["AutoShoot"] = "Utilities",
        ["BlurtRoles"] = "World",
        ["CameraZoom"] = "Render",
        ["Disguise"] = "World",
        ["FieldOfView"] = "Render",
        ["Fling"] = "Exploits",
        ["Fly"] = "Exploits",
        ["Fullbright"] = "Render",
        ["Gravity"] = "World",
        ["GunAimbot"] = "Exploits",
        ["Invisibility"] = "Utilities",
        ["JumpControl"] = "Exploits",
        ["KillAura"] = "Exploits",
        ["KnifeStab"] = "Exploits",
        ["KnifeThrow"] = "Exploits",
        ["MotionFreeze"] = "Utilities",
        ["Noclip"] = "Exploits",
        ["Optimizer"] = "World",
        ["ProximityPrompts"] = "Exploits",
        ["RejoinServer"] = "Other",
        ["RoundAlerts"] = "Utilities",
        ["ServerTools"] = "Utilities",
        ["SpeedControl"] = "Exploits",
        ["Spider"] = "Exploits",
        ["Teleport"] = "Utilities",
        ["Time Changer"] = "Render",
        ["XRay"] = "Render",
        -- </arandommenu:cards>
    },

    widgets = "src/guis/Wurst/Code/Widgets.lua",
    core = {
        "src/libraries/Framework.lua",
    },
    libraries = {
        "src/libraries/Entity.lua",
        "src/libraries/Targeting.lua",
        "src/libraries/Weapons.lua",
        "src/libraries/Render.lua",
        "src/libraries/GameRoles.lua",
        "src/libraries/CameraAccess.lua",

        "src/guis/Wurst/Code/Cards.lua",

        "src/guis/Wurst/Code/WindowManager.lua",

        "src/guis/Wurst/Code/ClickGui.lua",

        "src/guis/Wurst/Code/FloatingWindows.lua",

        "src/guis/Wurst/Code/SettingsPage.lua",

        "src/guis/Wurst/Code/MobileActions.lua",

        "src/guis/Wurst/Code/Furniture.lua",
    },
    modules = {
        -- <arandommenu:modules> managed by tools/card.py
        {path = "src/games/universal/Combat/Aimbot.lua", name = "Aimbot", category = "Exploits"},
        {path = "src/games/universal/Blatant/AirSwim.lua", name = "AirSwim", category = "Exploits"},
        {path = "src/games/universal/Movement/AirWalk.lua", name = "AirWalk", category = "Exploits"},
        {path = "src/games/universal/Other/AntiAFK.lua", name = "AntiAFK", category = "World"},
        {path = "src/games/universal/Movement/AntiFling.lua", name = "AntiFling", category = "Utilities"},
        {path = "src/games/universal/Render/Chams.lua", name = "Chams", category = "Render"},
        {path = "src/games/universal/Other/AnimationPlayer.lua", name = "AnimationPlayer", category = "World"},
        {path = "src/games/universal/Other/Disguise.lua", name = "Disguise", category = "World"},
        {path = "src/games/universal/Blatant/Fly.lua", name = "Fly", category = "Exploits"},
        {path = "src/games/universal/Render/FieldOfView.lua", name = "FieldOfView", category = "Render"},
        {path = "src/games/universal/Render/FreeCam.lua", name = "FreeCam", category = "World"},
        {path = "src/games/universal/Movement/MotionFreeze.lua", name = "MotionFreeze", category = "Utilities"},
        {path = "src/games/universal/Render/Fullbright.lua", name = "Fullbright", category = "Render"},
        {path = "src/games/universal/Movement/Gravity.lua", name = "Gravity", category = "World"},
        {path = "src/games/universal/Render/HealthBars.lua", name = "HealthBars", category = "Render"},
        {path = "src/games/universal/Other/Optimizer.lua", name = "Optimizer", category = "World"},
        {path = "src/games/universal/Movement/InfiniteJump.lua", name = "InfiniteJump", category = "Exploits"},
        {path = "src/games/universal/Blatant/Invisibility.lua", name = "Invisibility", category = "Utilities"},
        {path = "src/games/universal/Render/ItemESP.lua", name = "ItemESP", category = "Render"},
        {path = "src/games/universal/Movement/JumpControl.lua", name = "JumpControl", category = "Exploits"},
        {path = "src/games/universal/Combat/KillAura.lua", name = "KillAura", category = "Exploits"},
        {path = "src/games/universal/Render/Waypoints.lua", name = "Waypoints", category = "Render"},
        {path = "src/games/universal/Render/NameTags.lua", name = "NameTags", category = "Render"},
        {path = "src/games/universal/Blatant/Noclip.lua", name = "Noclip", category = "Exploits"},
        {path = "src/games/universal/Render/NpcESP.lua", name = "NpcESP", category = "Render"},
        {path = "src/games/universal/Render/PlayerArrows.lua", name = "PlayerArrows", category = "Render"},
        {path = "src/games/universal/Render/PlayerESP.lua", name = "PlayerESP", category = "Render"},
        {path = "src/games/universal/Other/ProximityPrompts.lua", name = "ProximityPrompts", category = "Exploits"},
        {path = "src/games/universal/Other/RejoinServer.lua", name = "RejoinServer", category = "Utilities"},
        {path = "src/games/universal/Other/ServerTools.lua", name = "ServerTools", category = "Utilities"},
        {path = "src/games/universal/Render/Spectate.lua", name = "Spectate", category = "World"},
        {path = "src/games/universal/Movement/SpeedControl.lua", name = "SpeedControl", category = "Exploits"},
        {path = "src/games/universal/Movement/Teleport.lua", name = "Teleport", category = "Utilities"},
        {path = "src/games/universal/Blatant/WalkFling.lua", name = "WalkFling", category = "Exploits"},
        {path = "src/games/universal/Blatant/WallClimb.lua", name = "WallClimb", category = "Exploits"},
        {path = "src/games/universal/Render/XRay.lua", name = "XRay", category = "Render"},
        {path = "src/games/universal/Render/CameraZoom.lua", name = "CameraZoom", category = "Render"},
        -- </arandommenu:modules>
    },

    gamePlaces = {
        {placeId = 142823291, module = "MM2", displayName = "Murder Mystery 2"},
    },

    gameModules = {
        -- Loaded in this order: Core/ first, then base.lua, then the cards.
        MM2 = {
            "src/games/MM2/Core/WeaponInfo.lua",
            "src/games/MM2/Core/Roles.lua",
            "src/games/MM2/Core/MapFinder.lua",
            "src/games/MM2/Core/Markers.lua",
            "src/games/MM2/Core/RoundState.lua",
            "src/games/MM2/Core/AimMath.lua",
            "src/games/MM2/Core/Calibration.lua",
            "src/games/MM2/Core/ShotFeedback.lua",
            "src/games/MM2/base.lua",
            "src/games/MM2/Prediction.lua",
            "src/games/MM2/Blatant/GunAimbot.lua",
            "src/games/MM2/Blatant/KnifeStab.lua",
            "src/games/MM2/Combat/AutoShoot.lua",
            "src/games/MM2/Combat/KnifeThrow.lua",
            "src/games/MM2/Render/GunTrapESP.lua",
            "src/games/MM2/Render/CoinESP.lua",
            "src/games/MM2/Movement/Sprint.lua",
            "src/games/MM2/Movement/MapTeleport.lua",
            "src/games/MM2/Fun/BlurtRoles.lua",
            "src/games/MM2/Other/RoundAlerts.lua",
            "src/games/MM2/Other/AutoUnbox.lua",
            "src/games/MM2/Other/FlingEngine.lua",
            "src/games/MM2/Other/Fling.lua",
            "src/games/MM2/Other/AutoFarm.lua",
            "src/games/MM2/Other/AutoVote.lua",
            "src/games/MM2/Other/CoinAura.lua",
            "src/games/MM2/Other/GunAura.lua",
            "src/games/MM2/Other/AutoWin.lua",
            "src/games/MM2/Other/EmoteUnlocker.lua",
        },
    },
}

return Manifest
