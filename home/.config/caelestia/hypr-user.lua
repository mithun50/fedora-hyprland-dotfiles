-- Personal Hyprland additions (loaded last by ~/.config/hypr/hyprland.lua)

-- Qt theme: Caelestia's default "qtengine" isn't packaged on Fedora
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- NVIDIA hybrid laptop (Intel iGPU drives the panel, RTX 4050 renders on demand).
-- Keep Hyprland on the Intel GPU for battery life; run games/apps on NVIDIA with `nvidia-run <app>`.
hl.env("NVD_BACKEND", "direct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Performance: let fullscreen games bypass the compositor
hl.config({
    render = { direct_scanout = 2 },
})

-- Auto-login is enabled in /etc/plasmalogin.conf.d/10-autologin.conf,
-- so lock with Caelestia as soon as the shell is up after boot.
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'for i in $(seq 60); do caelestia shell lock lock 2>/dev/null && break; sleep 0.25; done'")
end)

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
