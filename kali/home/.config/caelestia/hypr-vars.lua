-- Personal overrides for Caelestia's Hyprland variables (~/.config/hypr/variables.lua)
-- Kali on ASUS V16 (Core 5 14th gen + RTX 5050): tuned for battery and low GPU load.
return {
    terminal      = "kitty",
    browser       = "firefox-esr",
    editor        = "code",
    fileExplorer  = "dolphin",
    audioSettings = "pavucontrol",
    cursorTheme   = "Adwaita",
    cursorSize    = 24,

    -- Battery / GPU: opaque windows mean nothing behind them needs blurring every frame,
    -- one cheap blur pass for the shell's panels, no shadows.
    windowOpacity     = 1.0,
    blurPasses        = 1,
    blurSize          = 6,
    blurPopups        = false,
    blurInputMethods  = false,
    shadowEnabled     = false,
}
