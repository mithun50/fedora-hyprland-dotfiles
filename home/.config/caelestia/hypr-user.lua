-- Personal Hyprland additions (loaded last by ~/.config/hypr/hyprland.lua)

-- Qt theme: Caelestia's default "qtengine" isn't packaged on Fedora
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- Lenovo, Ryzen 5 7235HS (no iGPU): the RTX 3050 drives the panel directly.
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Performance: let fullscreen games bypass the compositor
hl.config({
    render = { direct_scanout = 2 },
})

-- (No auto-login / lock-at-start on this machine: the disk isn't encrypted, so you log in normally.)

-- 150% scaling, same as this machine's previous setup
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@144",
    position = "0x0",
    scale    = 1.5,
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
