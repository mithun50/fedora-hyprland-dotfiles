-- Personal overrides for Caelestia's Hyprland variables (~/.config/hypr/variables.lua)
return {
    terminal      = "kitty",
    browser       = "firefox",
    editor        = "code",
    fileExplorer  = "dolphin",
    audioSettings = "pavucontrol",
    cursorTheme   = "Adwaita",
    cursorSize    = 24,
    -- Suspend leaves a black screen on the HP (eDP link training fails on resume, TROUBLESHOOTING #4)
    -- and on the Lenovo LOQ it never woke up (#16), so "sleep" = lock + screen off instead
    sleepGestureCmd = [[caelestia shell lock lock; sleep 1; hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })']],
}
