-- HP laptop (the default machine): hybrid Intel iGPU + NVIDIA RTX 4050, LUKS + btrfs.
-- Loaded by hypr-user.lua. Other laptops get their own copy from machines/<name>/home/.

-- The Intel iGPU drives the panel, the RTX 4050 renders on demand.
-- Keep Hyprland on the Intel GPU for battery life; run games/apps on NVIDIA with `nvidia-run <app>`.

-- Auto-login is enabled in /etc/plasmalogin.conf.d/10-autologin.conf,
-- so lock with Caelestia as soon as the shell is up after boot.
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'for i in $(seq 60); do caelestia shell lock lock 2>/dev/null && break; sleep 0.25; done'")
end)
