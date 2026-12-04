---------------------------------------------------------------------------------------------
-- WINDOW & LAYER RULES CONFIGURATION
-- Defines application classification rules and window behaviors by tag/class/title
---------------------------------------------------------------------------------------------

-- Map application classes to tags
local tag_mappings = {
    ["+browser"] = {
        "^([Ff]irefox|org\\.mozilla\\.firefox|[Ff]irefox-(esr|bin))$",
        "^([Gg]oogle-chrome(-beta|-dev|-unstable)?)$",
        "^(chrome-.+-Default)$",
        "^([Cc]hromium)$",
        "^([Mm]icrosoft-edge(-stable|-beta|-dev|-unstable))$",
        "^(Brave-browser(-beta|-dev|-unstable)?)$",
        "^([Tt]horium-browser|[Cc]achy-browser)$",
        "^(zen|zen-alpha|zen-beta)$",
    },

    ["+terminal"] = {
        "^(Alacritty|kitty|kitty-dropterm)$",
    },

    ["+email"] = {
        "^([Tt]hunderbird|org\\.gnome\\.Evolution)$",
        "^(eu\\.betterbird\\.Betterbird)$",
    },

    ["+projects"] = {
        "^(codium|codium-url-handler|VSCodium)$",
        "^(VSCode|code-url-handler|code)$",
        "^(jetbrains-.+)$",
    },

    ["+im"] = {
        "^([Dd]iscord|[Ww]ebCord|[Vv]esktop)$",
        "^([Ff]erdium)$",
        "^([Ww]hatsapp-for-linux)$",
        "^(ZapZap|com\\.rtosta\\.zapzap)$",
        "^(org\\.telegram\\.desktop|io\\.github\\.tdesktop_x64\\.TDesktop)$",
        "^(teams-for-linux)$",
    },

    ["+games"] = {
        "^(gamescope)$",
        "^(steam_app_\\d+)$",
    },

    ["+gamestore"] = {
        "^([Ss]team)$",
        "^(com\\.heroicgameslauncher\\.hgl)$",
    },

    ["+multimedia"] = {
        "^([Aa]udacious)$",
    },

    ["+multimedia_video"] = {
        "^([Mm]pv|vlc)$",
    },

    ["+file-manager"] = {
        "^([Tt]hunar|org\\.gnome\\.Nautilus|[Pp]cmanfm-qt)$",
        "^(app\\.drey\\.Warp)$",
    },

    ["+screenshare"] = {
        "^(com\\.obsproject\\.Studio)$",
    },

    ["+wallpaper"] = {
        "^([Ww]aytrogen|org\\.[Ww]aytrogen\\.[Ww]aytrogen)$",
        "^([Ww]aypaper)$",
    },

    ["+viewer"] = {
        "^([Oo]rg\\.gnome\\.eog|org\\.gnome\\.Loupe)$",
        "^(evince)$",
        "^(gnome-system-monitor|org\\.gnome\\.SystemMonitor|io\\.missioncenter\\.MissionCenter)$",
    },

    ["+settings"] = {
        "^([Bb]aobab|org\\.gnome\\.[Bb]aobab)$",
        "^(gnome-disks|org\\.gnome\\.DiskUtility)$",
        "^(file-roller|org\\.gnome\\.FileRoller)$",
        "^(qt5ct|qt6ct|[Yy]ad)$",
        "^(nwg-displays|nwg-look)$",
    },

    ["+popup_medium"] = {
        "^(wihotspot(-gui)?)$",
        "^(nm-applet|nm-connection-editor|blueman-manager)$",
        "^(pavucontrol|org\\.pulseaudio\\.pavucontrol|com\\.saivert\\.pwvucontrol)$",
    },

    ["+popup_auth"] = {
        "^(polkit-gnome-authentication-agent-1|hyprpolkitagent)$",
        "^(org\\.kde\\.polkit-kde-authentication-agent-1)$",
        "^(gcr-prompter|pinentry.*|gnome-keyring-prompt.*)$",
    },

    ["+portal"] = {
        "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|xdg-desktop-portal-hyprland)$",
        "^(org\\.freedesktop\\.impl\\.portal\\.desktop\\..*)$",
    },
}

-- Apply tag rules based on application class matching
for tag, class_patterns in pairs(tag_mappings) do
    for _, pattern in ipairs(class_patterns) do
        hl.window_rule({
            match = { class = pattern },
            tag = tag,
        })
    end
end

-- Exception rules: assign tags using window title instead of class
hl.window_rule({ match = { title = "^([Ll]utris)$" }, tag = "+gamestore" })
hl.window_rule({ match = { title = "^(ROG Control)$" }, tag = "+settings" })
hl.window_rule({ match = { title = "(Kvantum Manager)" }, tag = "+settings" })

---------------------------------------------------------------------------------------------
-- GLOBAL & COMPATIBILITY RULES
---------------------------------------------------------------------------------------------

-- Prevent apps from self-maximizing unexpectedly in tiling mode
hl.window_rule({
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Ignore focus on empty/ghost XWayland helper windows
hl.window_rule({
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

---------------------------------------------------------------------------------------------
-- WINDOW BEHAVIOR RULES (by tag, dialog/popup, and special cases)
---------------------------------------------------------------------------------------------

local default_float_size = { "(monitor_w * 0.78)", "(monitor_h * 0.78)" }
local medium_popup_size = { "(monitor_w * 0.50)", "(monitor_h * 0.60)" }
local portal_popup_size = { "(monitor_w * 0.62)", "(monitor_h * 0.68)" }
local oauth_popup_size = { "(monitor_w * 0.34)", "(monitor_h * 0.70)" }

-- Tag-based window behavior rules
hl.window_rule({ match = { tag = "wallpaper" }, float = true, center = true, size = default_float_size })
hl.window_rule({ match = { tag = "settings" }, float = true, center = true, size = default_float_size })
hl.window_rule({ match = { tag = "viewer" }, float = true, center = true, size = default_float_size })
hl.window_rule({ match = { tag = "popup_medium" }, float = true, center = true, size = medium_popup_size })
hl.window_rule({ match = { tag = "popup_auth" }, float = true, center = true })
hl.window_rule({ match = { tag = "portal" }, float = true, center = true, size = portal_popup_size })
hl.window_rule({ match = { tag = "games" }, fullscreen = true, no_blur = true })

-- Generic modal dialogs (confirmation prompts, sub-dialogs, app popups)
hl.window_rule({
    match = { modal = true },
    float = true,
    center = true,
})

-- File chooser / Open / Save / Upload dialogs
hl.window_rule({
    match = {
        title = "^(Open File|Open Files|Open Folder|Select a File|Select Folder|Choose File|Choose Files|Save File|Save As|Save Image|All Files|File Upload|Enter name of file to save to.*|Mở tệp|Mở thư mục|Chọn tệp|Chọn thư mục|Lưu tệp|Lưu thành|Tải lên).*$",
    },
    float = true,
    center = true,
    size = portal_popup_size,
})

-- Google Sign-In / OAuth login popups
hl.window_rule({
    match = {
        title = "^(Sign in|Đăng nhập) [-–] (Google Accounts|Tài khoản Google).*$",
    },
    float = true,
    center = true,
    size = oauth_popup_size,
})

hl.window_rule({
    match = {
        title = "^(Sign in with Google|Đăng nhập bằng Google|Sign in to your account|Authorize application).*$",
    },
    float = true,
    center = true,
    size = oauth_popup_size,
})

-- Browser utility, extension, and print popups
hl.window_rule({
    match = {
        tag = "browser",
        title = "^(Library|About .*|Page Info|Clear Recent History|Extension: .*|Bitwarden|1Password|MetaMask)$",
    },
    float = true,
    center = true,
})

hl.window_rule({
    match = { title = "^(Print|In)$" },
    float = true,
    center = true,
    size = { "(monitor_w * 0.55)", "(monitor_h * 0.70)" },
})

-- Steam sub-windows (Friends, Settings, Properties)
hl.window_rule({
    match = {
        class = "^([Ss]team)$",
        title = "^(Friends List|Steam Settings|Properties.*)$",
    },
    float = true,
    center = true,
})

-- Calculator
hl.window_rule({
    match = { class = "^([Qq]alculate-gtk)$" },
    float = true,
    center = true,
})

-- Picture-in-Picture
hl.window_rule({
    match = { title = "^(Picture-in-Picture|Hình trong hình)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    size = { "(monitor_w * 0.30)", "(monitor_h * 0.30)" },
    move = { "(monitor_w - window_w - 20)", "(monitor_h - window_h - 20)" },
})
