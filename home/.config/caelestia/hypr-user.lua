-- Personal Hyprland additions (loaded last by ~/.config/hypr/hyprland.lua)

-- Qt theme: Caelestia's default "qtengine" isn't packaged on Fedora. "kde" (plasma-integration)
-- reads the colours theme-sync writes to kdeglobals and repaints open apps (Dolphin…) live on a
-- light/dark or wallpaper change; with qt6ct, KDE apps stayed on light Breeze.
hl.env("QT_QPA_PLATFORMTHEME", "kde")

hl.env("NVD_BACKEND", "direct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Per-laptop settings (GPU env, lock at startup): ~/.config/caelestia/hypr-machine.lua.
-- install.sh puts the right one there: home/ (HP, the default) or machines/<name>/home/.
local machine_cfg = io.open(os.getenv("HOME") .. "/.config/caelestia/hypr-machine.lua")
if machine_cfg then
    machine_cfg:close()
    require("hypr-machine")
end

-- Performance: let fullscreen games bypass the compositor
hl.config({
    render = { direct_scanout = 2 },
})

-- Windows-style 125% scaling for the 15.6" 1080p laptop panel (everything 25% bigger)
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@144",
    position = "0x0",
    scale    = 1.25,
})
-- Crisp XWayland apps at fractional scale
hl.config({ xwayland = { force_zero_scaling = true } })
hl.env("GDK_SCALE", "1")

-- Lid: screen off when closed, back on when opened (logind locks via Caelestia; no suspend)
hl.bind("switch:on:Lid Switch",  hl.dsp.dpms({ action = "disable" }), { locked = true })
hl.bind("switch:off:Lid Switch", hl.dsp.dpms({ action = "enable" }),  { locked = true })

-- Claude Code push-to-talk: in a kitty window whose foreground program is `claude`,
-- holding the RIGHT mouse button acts like holding SPACE (voice hold-to-talk, enable with /voice).
-- A short click is left alone (no stray space); the hold kicks in after 250 ms.
local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

local function runs_claude(pid)
    local kids = read_file("/proc/" .. pid .. "/task/" .. pid .. "/children") or ""
    for child in kids:gmatch("%d+") do
        local stat = read_file("/proc/" .. child .. "/stat")
        local rest = stat and stat:match("%) (.*)")
        if rest then
            local _, _, _, _, _, tpgid = rest:match("(%S+) (%S+) (%S+) (%S+) (%S+) (%S+)")
            local comm = tpgid and read_file("/proc/" .. tpgid .. "/comm")
            if comm and comm:match("^claude") then return true end
        end
    end
    return false
end

local ptt = { timer = nil, win = nil, held = false }

local function ptt_key(state)
    hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "space", state = state, window = ptt.win }))
end

hl.bind("mouse:273", function()
    local w = hl.get_active_window()
    if not (w and w.class == "kitty" and runs_claude(w.pid)) then return end
    ptt.win = "address:" .. w.address
    ptt.timer = hl.timer(function()
        ptt.timer = nil
        ptt.held = true
        ptt_key("down")
    end, { timeout = 250, type = "oneshot" })
end, { non_consuming = true })

hl.bind("mouse:273", function()
    if ptt.timer then ptt.timer:set_enabled(false); ptt.timer = nil end
    if ptt.held then ptt_key("up"); ptt.held = false end
end, { release = true, non_consuming = true })

-- Router app (internet sharing panel): floating, centred, phone-like size
hl.window_rule({ match = { class = "io.github.mithun50.Router" }, float = true, size = "580 800", center = true })
hl.window_rule({ match = { class = "io.github.mithun50.Router" }, opacity = "1 override" })
hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("router-panel"))

-- Look: next random wallpaper (recolours everything with the dynamic scheme) / light-dark
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("theme wall next"))
hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd("theme mode toggle"))

-- Appearance app (wallpapers & themes)
hl.window_rule({ match = { class = "io.github.mithun50.Appearance" }, float = true, size = "960 760", center = true })
hl.window_rule({ match = { class = "io.github.mithun50.Appearance" }, opacity = "1 override" })
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("look-panel"))

-- Face unlock app (saved faces, camera and lock screen settings)
hl.window_rule({ match = { class = "io.github.mithun50.FaceUnlock" }, float = true, size = "620 780", center = true })
hl.window_rule({ match = { class = "io.github.mithun50.FaceUnlock" }, opacity = "1 override" })

-- Tasks app (background programs, ports, services, containers)
hl.window_rule({ match = { class = "io.github.mithun50.Tasks" }, float = true, size = "760 820", center = true })
hl.window_rule({ match = { class = "io.github.mithun50.Tasks" }, opacity = "1 override" })
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("task-panel"))

-- Minimise (Hyprland has none): hidden workspace special:minimized, via `minimize`
hl.bind("SUPER + H", hl.dsp.exec_cmd("minimize"))
hl.bind("SUPER + CTRL + H", hl.dsp.exec_cmd("minimize last"))
hl.bind("SUPER + ALT + H", hl.dsp.exec_cmd("minimize menu"))

-- External screens: mirror the laptop panel (screen sharing over HDMI) or extend the desktop.
-- Mode comes from `display-mode mirror|extend|toggle` (quick toggle "Mirror screen" in the sidebar).
-- As the catch-all rule, it also applies to screens plugged in later and survives reloads.
local display_state = os.getenv("HOME") .. "/.local/state/caelestia/display"
if (read_file(display_state) or ""):match("^mirror") then
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1, mirror = "eDP-1" })
end
hl.bind("SUPER + SHIFT + P", hl.dsp.exec_cmd("display-mode toggle"))

-- VS Code: when made fullscreen (SUPER+F), don't tell it so. VS Code hides its title bar and
-- menu (File ... Terminal) in fullscreen; this keeps them while the window still fills the screen.
hl.window_rule({ match = { class = "com.microsoft.VSCode" }, sync_fullscreen = false })
