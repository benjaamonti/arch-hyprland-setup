# Arch Linux + Hyprland Setup

My Hyprland desktop in one script. It turns a fresh Arch Linux + Hyprland install (e.g. the `archinstall` Hyprland profile) into my full setup: installs my packages, sets up zsh with Powerlevel10k, and deploys my dotfiles (Hyprland, Waybar, Rofi, Dunst, Kitty, Fastfetch...).

Sister project: [arch-gnome-setup](https://github.com/benjaamonti/arch-gnome-setup).

---

## Requirements

- A fresh Arch Linux install with Hyprland
- An internet connection
- Run as your regular user via `sudo` (not directly as root)

---

## Usage

```bash
git clone https://github.com/benjaamonti/arch-hyprland-setup.git
cd arch-hyprland-setup
chmod +x setup.sh
sudo ./setup.sh
```

Pass `-y` to skip all optional prompts and accept defaults:

```bash
sudo ./setup.sh -y
```

---

## What it does

1. **Enables multilib** (needed for Steam).
2. **BlackArch repository** (optional, asks first).
3. **Full system upgrade** (`pacman -Syyu`).
4. **Removes** `dolphin`, `vim` and `htop` if present.
5. **Installs pacman packages**: Hyprland stack, PipeWire, Bluetooth, printing, CLI tools, Nerd Fonts, apps, dev tools and LaTeX. See `PACKAGES_INSTALL` in `setup.sh`.
   - Laptop (battery detected): `power-profiles-daemon`.
   - NVIDIA (optional, asks first; the default follows GPU detection): `nvidia-open-dkms`, headers for each installed kernel, CUDA, cuDNN, `nvidia-container-toolkit`, the NVIDIA suspend services and the `modprobe.d` options in `nvidia/`.
6. **Installs yay** and the AUR packages (`PACKAGES_AUR`): Powerlevel10k, `sddm-astronaut-theme`, `clipvault`, `input-remapper`, `logiops`, Brave, VS Code, Vesktop...
7. **Hides** terminal-only launchers (btop, micro...) from the app menu.
8. **Installs Flatpak apps** (optional): Flatseal, Chrome, Weylus, Gear Lever, Iotas, LibreOffice, Refine.
9. **Configures zsh** as the default shell for the user and root, root shares the user's `.zshrc`.
10. **Deploys config files**: the repo mirrors the real filesystem (see below).
11. **SDDM theme**: copies `sddm-astronaut-theme` to `sddm-astronaut-custom` with the *pixel_sakura* variant.
12. **Enables services**: sddm, NetworkManager (iwd backend), bluetooth, cups, docker, input-remapper, fstrim.timer. Adds the user to the `docker` and `input` groups.

The bootloader, kernel and microcode are left as the installer set them up.

---

## Layout

```
arch-hyprland-setup/
├── setup.sh
├── home/user/                 →  /home/<user>/
│   ├── .zshrc  .p10k.zsh
│   ├── .local/bin/auto-share-picker
│   ├── Pictures/Backgrounds/   (wallpaper + lock screen)
│   └── .config/
│       ├── hypr/               hyprland.lua, hyprlock, hypridle, hyprpaper, xdph
│       ├── waybar/  rofi/  dunst/  kitty/  fastfetch/  btop/
│       └── mimeapps.list  user-dirs.dirs
├── root/                       →  /root/
│   ├── .p10k.zsh
│   └── .config/fastfetch/      mini.jsonc + bx-mini.txt (mini logo)
├── usr/share/zsh-sudo/         →  /usr/share/zsh-sudo/   (Esc Esc adds sudo)
├── etc/                        →  /etc/
│   ├── sddm.conf.d/theme.conf
│   ├── NetworkManager/conf.d/wifi-backend.conf
│   └── systemd/zram-generator.conf
└── nvidia/etc/modprobe.d/      →  /etc/modprobe.d/   (only if NVIDIA is chosen)
```

> Some configs (hyprpaper, hyprlock, xdph) use absolute `$HOME/...` paths, so the user should be called `user`.

---

## Error handling

On any failure the script pauses and asks:

```
1) Skip and continue
2) Abort script
```
