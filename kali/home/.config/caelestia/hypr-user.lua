-- Personal Hyprland additions (loaded last by ~/.config/hypr/hyprland.lua)
-- Kali GNU/Linux on ASUS V16: Intel Core 5 (14th gen) iGPU + RTX 5050 (Blackwell), 16 GB.

-- Qt theme (qt6ct; Caelestia's "qtengine" isn't packaged)
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Hybrid graphics (Intel renders the desktop, RTX wakes on demand) is set up before Hyprland
-- starts, in /usr/local/bin/hyprland-session (the "Hyprland (Caelestia)" login session):
-- AQ_DRM_DEVICES=/dev/dri/igpu:/dev/dri/dgpu and Mesa EGL for desktop apps. Use `nvidia-run <app>`.

-- Battery & smoothness
hl.config({
    render = {
        direct_scanout = 2,          -- fullscreen games/video bypass compositing
        new_render_scheduling = true,
        cm_enabled = false,          -- no colour-management shader pass (SDR laptop panel)
    },
    misc = {
        vrr = 2,                     -- adaptive refresh for fullscreen apps
        render_unfocused_fps = 10,   -- unfocused/hidden windows don't burn frames
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
    },
    decoration = { dim_inactive = false },
})

-- Snappier, cheaper animations (Hyprland speed = duration in 100 ms units; lower = faster)
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "emphasizedDecel" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "emphasizedAccel" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "emphasizedDecel", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2, bezier = "emphasizedAccel", style = "slide" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "fadeDim", enabled = false, speed = 1, bezier = "standard" })
hl.animation({ leaf = "border", enabled = false, speed = 1, bezier = "standard" })

-- 16" laptop panel: highest refresh rate, 125% scale (use 1.6 if the panel is 2560x1600)
hl.monitor({ output = "eDP-1", mode = "highrr", position = "0x0", scale = 1.25 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })   -- external screens
hl.config({ xwayland = { force_zero_scaling = true } })
hl.env("GDK_SCALE", "1")

-- Claude Code push-to-talk: in a kitty window whose foreground program is `claude`,
-- holding the RIGHT mouse button acts like holding SPACE (voice hold-to-talk, enable with /voice).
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

-- Router app (internet sharing panel)
hl.window_rule({ match = { class = "io.github.mithun50.Router" }, float = true, size = "580 800", center = true })
hl.window_rule({ match = { class = "io.github.mithun50.Router" }, opacity = "1 override" })
hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("router-panel"))

-- Look: next random wallpaper / light-dark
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

-- Minimise: hidden workspace special:minimized, via `minimize`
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
