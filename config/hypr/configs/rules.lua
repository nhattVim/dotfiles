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
local oauth_width_ratio = 0.34
local oauth_height_ratio = 0.70
local oauth_popup_size = {
    string.format("(monitor_w * %.2f)", oauth_width_ratio),
    string.format("(monitor_h * %.2f)", oauth_height_ratio),
}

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
-- Static rules apply when the window spawns with the login title already set as initial_title.
hl.window_rule({
    match = {
        initial_title = "^(Sign in|Đăng nhập) [-–—] (Google Accounts|Tài khoản Google).*$",
    },
    float = true,
    center = true,
    size = oauth_popup_size,
})

hl.window_rule({
    match = {
        initial_title = "^(Sign in with Google|Đăng nhập bằng Google|Choose an account [-–—] Google|Chọn tài khoản [-–—] Google|Sign in to your account|Sign in to your Microsoft account|Đăng nhập vào tài khoản|Sign in with Apple|Đăng nhập bằng Apple|Sign in to GitHub|Log in to Facebook|Đăng nhập Facebook|Authorize application|Authorize access|Discord \\| Authorize).*$",
    },
    float = true,
    center = true,
    size = oauth_popup_size,
})

-- Browser popups usually spawn with a generic initialTitle (e.g. "Mozilla Firefox")
-- and update their title only after the page loads. Hyprland does not re-evaluate
-- static float rules on later title updates, so handle OAuth title changes dynamically,
-- but only for freshly opened popup windows (never existing tabbed main windows).
local oauth_lua_patterns = {
    "^Sign in %- Google Accounts",
    "^Đăng nhập %- Tài khoản Google",
    "^Sign in with Google",
    "^Đăng nhập bằng Google",
    "^Choose an account %- Google",
    "^Chọn tài khoản %- Google",
    "^Sign in to your account",
    "^Sign in to your Microsoft account",
    "^Đăng nhập vào tài khoản",
    "^Sign in with Apple",
    "^Đăng nhập bằng Apple",
    "^Sign in to GitHub",
    "^Log in to Facebook",
    "^Đăng nhập Facebook",
    "^Authorize application",
    "^Authorize access",
    "^Discord | Authorize",
}

local oauth_pending_window_ms = 10000
local pending_oauth_windows = {}
local handled_oauth_windows = {}
local pending_oauth_seq = 0

local function has_any_tag(w, targets)
    local tags = w.tags
    if type(tags) == "string" then
        local clean = tags:gsub("%*$", "")
        return targets[clean] == true
    elseif type(tags) == "table" then
        for _, tag in ipairs(tags) do
            if type(tag) == "string" then
                local clean = tag:gsub("%*$", "")
                if targets[clean] then
                    return true
                end
            end
        end
    end
    return false
end

local function has_sibling_same_class(w)
    local cls = w and w.class
    if type(cls) ~= "string" or cls == "" then
        return false
    end
    local ok, windows = pcall(hl.get_windows)
    if not ok or type(windows) ~= "table" then
        return false
    end
    for _, other in ipairs(windows) do
        if other.address ~= w.address and other.class == cls then
            return true
        end
    end
    return false
end

local function is_oauth_title(title)
    if type(title) ~= "string" or title == "" then
        return false
    end
    local normalized = title:gsub("–", "-"):gsub("—", "-")
    for _, pattern in ipairs(oauth_lua_patterns) do
        if normalized:match(pattern) then
            return true
        end
    end
    return false
end

local function get_monitor_logical_size(mon)
    if mon then
        local scale = (type(mon.scale) == "number" and mon.scale > 0) and mon.scale or 1
        local ok, sx, sy = pcall(function()
            return mon.size.x, mon.size.y
        end)
        if ok and type(sx) == "number" and type(sy) == "number" and sx > 0 and sy > 0 then
            return sx, sy
        end
        if type(mon.width) == "number" and type(mon.height) == "number" then
            return mon.width / scale, mon.height / scale
        end
    end
    return 1920, 1080
end

local excluded_oauth_tags = {
    terminal = true,
    projects = true,
    games = true,
}

local browser_tags = {
    browser = true,
}

local function apply_oauth_popup_layout(w)
    if not w or w.floating then
        return
    end
    local addr = w.address
    if not addr or handled_oauth_windows[addr] then
        return
    end
    local pending = pending_oauth_windows[addr]
    if not pending then
        return
    end
    if has_any_tag(w, excluded_oauth_tags) then
        return
    end
    if has_any_tag(w, browser_tags) and not pending.had_sibling then
        return
    end
    if not is_oauth_title(w.title) then
        return
    end

    pending_oauth_windows[addr] = nil
    handled_oauth_windows[addr] = true

    local mon_w, mon_h = get_monitor_logical_size(w.monitor or hl.get_active_monitor())
    local target_w = math.floor(mon_w * oauth_width_ratio)
    local target_h = math.floor(mon_h * oauth_height_ratio)

    hl.dispatch(hl.dsp.window.float({ action = "set", window = w }))
    hl.dispatch(hl.dsp.window.resize({ x = target_w, y = target_h, relative = false, window = w }))
    hl.dispatch(hl.dsp.window.center({ window = w }))
end

hl.on("window.open", function(w)
    if not w or w.floating or not w.address then
        return
    end
    if has_any_tag(w, excluded_oauth_tags) then
        return
    end

    local addr = w.address
    pending_oauth_seq = pending_oauth_seq + 1
    local token = pending_oauth_seq
    pending_oauth_windows[addr] = {
        token = token,
        had_sibling = has_sibling_same_class(w),
    }

    -- Expire candidate status so a normal new window used for browsing won't float later
    hl.timer(function()
        local entry = pending_oauth_windows[addr]
        if entry and entry.token == token then
            pending_oauth_windows[addr] = nil
        end
    end, { timeout = oauth_pending_window_ms, type = "oneshot" })
end)

hl.on("window.title", function(w)
    apply_oauth_popup_layout(w)
end)

local function clear_oauth_tracking(w)
    if w and w.address then
        pending_oauth_windows[w.address] = nil
        handled_oauth_windows[w.address] = nil
    end
end

hl.on("window.close", clear_oauth_tracking)
hl.on("window.destroy", clear_oauth_tracking)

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

-- Power Menu Blur (disable compositor fade so lockscreen never freezes/flashes closing layer)
hl.layer_rule({
    name = "ei-power-menu-blur",
    match = {
        namespace = "^ei:powerMenu$",
    },
    blur = true,
    ignore_alpha = 0.25,
    no_anim = true,
})
