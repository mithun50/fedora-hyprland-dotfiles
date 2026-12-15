-- Lenovo LOQ 15ARP9 (83JC): Ryzen 5 7235HS (no iGPU) + RTX 3050 6GB, MT7921 Wi-Fi, no disk encryption.
-- Loaded by hypr-user.lua. Installed from machines/lenovo-loq/home/ by install.sh.

-- There's no integrated GPU: the RTX 3050 drives the panel and renders everything,
-- so point VA-API (video decode) and GLX at NVIDIA. `nvidia-run` isn't needed here.
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-- No auto-login (the disk isn't encrypted, so the login screen is the only lock at boot).
-- On battery the panel drops to 60 Hz (power-display.service): the RTX can't power off,
-- so fewer frames is the biggest GPU saving.
