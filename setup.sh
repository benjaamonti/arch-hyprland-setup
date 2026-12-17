#!/usr/bin/env bash
# =============================================================================
#  Arch Linux + Hyprland Post-Install Setup Script
# =============================================================================

set -uo pipefail

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Helpers ───────────────────────────────────────────────────────────────────
info()    { echo -e "${CYAN}${BOLD}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}${BOLD}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}${BOLD}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}${BOLD}[ERROR]${RESET} $*" >&2; }

# Ask the user what to do on failure. Returns 0 to continue, exits to abort.
ask_on_error() {
    local msg="$1"
    error "$msg"
    echo -e "${YELLOW}What would you like to do?${RESET}"
    select choice in "Skip and continue" "Abort script"; do
        case "$REPLY" in
            1) warn "Skipping."; return 0 ;;
            2) error "Aborting."; exit 1 ;;
        esac
    done
}

# Run a command as the normal user (not root)
run_as_user() {
    sudo -u "$USERNAME" "$@"
}

# Install whichever of the given packages exist in the repos, in one transaction
pacman_install() {
    local to_install=() missing=()
    for pkg in "$@"; do
        if pacman -Si "$pkg" &>/dev/null; then to_install+=("$pkg"); else missing+=("$pkg"); fi
    done
    [[ ${#missing[@]} -gt 0 ]] && warn "Not found in repos — skipping: ${missing[*]}"
    [[ ${#to_install[@]} -eq 0 ]] && return 0
    if ! pacman -S --needed --noconfirm "${to_install[@]}"; then
        ask_on_error "Failed to install one or more packages."
    else
        success "Installed ${#to_install[@]} packages."
    fi
}

# Argument parsing
YES_MODE=false
for arg in "$@"; do
    [[ "$arg" == "-y" ]] && YES_MODE=true
done

# Require root
if [[ "$EUID" -ne 0 ]]; then
    error "Please run this script as root (e.g. sudo ./setup.sh)"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Detect the non-root user who invoked sudo
if [[ -z "${SUDO_USER:-}" || "${SUDO_USER:-}" == "root" ]]; then
    error "Could not detect a non-root user. Please run with: sudo ./setup.sh"
    exit 1
fi
USERNAME="${SUDO_USER}"
USER_HOME="$(getent passwd "$USERNAME" | cut -d: -f6)"
info "Detected user: ${USERNAME} (home: ${USER_HOME})"

# Temporary passwordless sudo for makepkg/yay; always removed, even on abort
SUDOERS_TMP="/etc/sudoers.d/99-setup-nopwd"
trap 'rm -f "$SUDOERS_TMP"' EXIT

# ── Configuration ─────────────────────────────────────────────────────────────

# Packages to install via pacman
PACKAGES_INSTALL=(
    # Hyprland & desktop
    hyprland hypridle hyprlock hyprpaper hyprshot uwsm xdg-desktop-portal-hyprland
    waybar rofi wofi dunst kitty sddm nautilus network-manager-applet blueman
    grim slurp wl-clipboard cliphist wtype ydotool wev wf-recorder
    brightnessctl playerctl pamixer pavucontrol
    polkit-gnome polkit-kde-agent gnome-keyring kwin
    nwg-look qt5ct qt6ct qt5-wayland qt6-wayland gtk4-layer-shell gnome-themes-extra breeze
    xdg-utils xorg-server xorg-xinit
    # System
    base-devel sudo networkmanager iwd wpa_supplicant bluez bluez-utils sof-firmware
    pipewire pipewire-alsa pipewire-jack pipewire-pulse wireplumber libpulse alsa-utils
    gst-libav gst-plugin-pipewire gst-plugins-bad gst-plugins-good gst-plugins-ugly
    cups cups-pk-helper system-config-printer
    ntfs-3g ntfsprogs zram-generator smartmontools flatpak flatpak-builder
    # Shell & CLI
    zsh zsh-autosuggestions zsh-syntax-highlighting fzf bat lsd ripgrep jq plocate man-db
    nano micro btop fastfetch inxi calc yazi 7zip unzip cpio wget
    speedtest-cli yt-dlp mkvtoolnix-cli
    # Fonts
    noto-fonts-cjk noto-fonts-emoji woff2-font-awesome
    ttf-cascadia-code-nerd ttf-firacode-nerd ttf-hack-nerd ttf-iosevka-nerd ttf-jetbrains-mono-nerd
    ttf-meslo-nerd ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono ttf-roboto-mono-nerd
    # Apps
    firefox librewolf thunderbird vlc vlc-plugins-all gimp inkscape kdenlive keepass qbittorrent
    loupe papers foliate gedit gnome-calculator baobab pdfarranger metadata-cleaner
    prismlauncher steam zed
    # Development
    git github-cli docker docker-compose lazydocker rustup uv
    python-pip python-aiohttp python-tomlkit jupyterlab
    dotnet-sdk aspnet-runtime aspnet-targeting-pack cloudflared glaze litehtml
    # LaTeX
    texlive-latex texlive-latexrecommended texlive-latexextra texlive-mathscience
    texlive-fontsrecommended texlive-fontsextra texlive-langspanish
)

# Only installed when an NVIDIA GPU is detected (+ headers for each installed kernel)
PACKAGES_NVIDIA=(
    nvidia-open-dkms nvidia-settings libva-nvidia-driver lib32-nvidia-utils dkms
    cuda cudnn nvidia-container-toolkit
)

# Packages to remove via pacman (from the archinstall Hyprland profile, replaced by the above)
PACKAGES_REMOVE=(
    dolphin
    vim
    htop
)

# AUR packages to install via yay
PACKAGES_AUR=(
    zsh-theme-powerlevel10k-git
    sddm-astronaut-theme
    clipvault
    input-remapper
    logiops
    wlogout
    mpris-ctl
    hardcode-tray
    adwaita-qt5
    adwaita-qt6
    nautilus-open-any-terminal
    paccache-hook
    scrub
    mdcat
    localsend
    brave-origin-beta-bin
    visual-studio-code-bin
    vesktop
    ytmdesktop
    anydesk-bin
)

# Flatpak apps to install
PACKAGES_FLATPAK=(
    com.github.tchx84.Flatseal
    com.google.Chrome
    io.github.electronstudio.WeylusCommunityEdition
    it.mijorus.gearlever
    org.gnome.World.Iotas
    org.libreoffice.LibreOffice
    page.tesk.Refine
)

# System services to enable
SERVICES=(
    NetworkManager
    iwd
    bluetooth
    cups
    docker
    input-remapper
    fstrim.timer
)

# ── Mirror directories ────────────────────────────────────────────────────────
# The project folder structure mirrors the real filesystem.
#   home/user/  →  /home/<user>/
#   root/        →  /root/
#   usr/         →  /usr/
#   etc/         →  /etc/
MIRROR_DIRS=(
    "home/user|${USER_HOME}"
    "root|/root"
    "usr|/usr"
    "etc|/etc"
)

# ── Multilib repository ───────────────────────────────────────────────────────
echo
info "═══ Enabling multilib repository ═══"
if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
    success "[multilib] enabled."
else
    warn "[multilib] is already enabled — skipping."
fi

# ── BlackArch repository ──────────────────────────────────────────────────────
echo
info "═══ BlackArch repository ═══"
if grep -q '^\[blackarch\]' /etc/pacman.conf; then
    warn "BlackArch repository is already configured — skipping."
else
    if [[ "$YES_MODE" == true ]]; then
        _blackarch_ans="Y"
    else
        read -rp "$(echo -e "${YELLOW}Do you want to add the BlackArch repository? [Y/n]${RESET} ")" _blackarch_ans
        _blackarch_ans="${_blackarch_ans:-Y}"
    fi

    if [[ "$_blackarch_ans" =~ ^[Yy]$ ]]; then
        STRAP_PATH="/tmp/strap.sh"
        if ! curl -fsSL https://blackarch.org/strap.sh -o "$STRAP_PATH"; then
            ask_on_error "Failed to download strap.sh from blackarch.org."
        elif ! bash "$STRAP_PATH"; then
            ask_on_error "strap.sh encountered an error."
        else
            success "BlackArch repository added successfully."
        fi
        rm -f "$STRAP_PATH"
    else
        warn "Skipping BlackArch repository setup."
    fi
fi

# ── Sync & upgrade ────────────────────────────────────────────────────────────
echo
info "═══ Syncing and upgrading system ═══"
if ! pacman -Syyu --noconfirm; then
    ask_on_error "System upgrade failed."
else
    success "System fully upgraded."
fi

# ── Package removal ───────────────────────────────────────────────────────────
echo
info "═══ Removing packages ═══"
_to_remove=()
for pkg in "${PACKAGES_REMOVE[@]}"; do
    pacman -Qi "$pkg" &>/dev/null && _to_remove+=("$pkg")
done
if [[ ${#_to_remove[@]} -gt 0 ]]; then
    if ! pacman -Rns --noconfirm "${_to_remove[@]}"; then
        ask_on_error "Failed to remove: ${_to_remove[*]}"
    else
        success "Removed: ${_to_remove[*]}"
    fi
else
    warn "No listed packages were installed — nothing to remove."
fi

# ── Pacman packages ───────────────────────────────────────────────────────────
echo
info "═══ Installing pacman packages ═══"

# NVIDIA (optional): default answer follows GPU detection
if grep -qs 0x10de /sys/bus/pci/devices/*/vendor; then
    _nvidia_default="Y"; info "NVIDIA GPU detected."
else
    _nvidia_default="N"; info "No NVIDIA GPU detected."
fi
if [[ "$YES_MODE" == true ]]; then
    _nvidia_ans="$_nvidia_default"
else
    read -rp "$(echo -e "${YELLOW}Install NVIDIA drivers, CUDA and the nvidia module config? [y/n] (default ${_nvidia_default})${RESET} ")" _nvidia_ans
    _nvidia_ans="${_nvidia_ans:-$_nvidia_default}"
fi

# GPU drivers first, so steam/vulkan pick the NVIDIA providers instead of a default
if [[ "$_nvidia_ans" =~ ^[Yy]$ ]]; then
    info "Installing NVIDIA drivers..."
    mapfile -t _headers < <(pacman -Qq linux linux-lts linux-zen linux-hardened 2>/dev/null | sed 's/$/-headers/')
    pacman_install "${PACKAGES_NVIDIA[@]}" "${_headers[@]}"
    SERVICES+=(nvidia-suspend nvidia-resume nvidia-hibernate)
    MIRROR_DIRS+=("nvidia/etc|/etc")   # modprobe.d options for the nvidia modules
else
    warn "Skipping NVIDIA packages and module config."
fi

pacman_install "${PACKAGES_INSTALL[@]}"

if compgen -G '/sys/class/power_supply/BAT*' >/dev/null; then
    info "Battery detected — installing power-profiles-daemon..."
    pacman_install power-profiles-daemon
fi

# ── Install yay ───────────────────────────────────────────────────────────────
echo
info "═══ Installing yay (AUR helper) ═══"
echo "${USERNAME} ALL=(ALL) NOPASSWD: ALL" > "$SUDOERS_TMP"
chmod 440 "$SUDOERS_TMP"

if command -v yay &>/dev/null; then
    warn "yay is already installed — skipping."
else
    YAY_BUILD_DIR="/tmp/yay-build"
    rm -rf "$YAY_BUILD_DIR"
    if ! run_as_user git clone https://aur.archlinux.org/yay.git "$YAY_BUILD_DIR"; then
        ask_on_error "Failed to clone yay repository."
    elif ! run_as_user bash -c "cd '${YAY_BUILD_DIR}' && makepkg -si --noconfirm"; then
        ask_on_error "Failed to build/install yay."
    else
        success "yay installed successfully."
    fi
    rm -rf "$YAY_BUILD_DIR"
fi

# ── AUR packages ──────────────────────────────────────────────────────────────
echo
info "═══ Installing AUR packages ═══"
if ! command -v yay &>/dev/null; then
    ask_on_error "yay is not available — cannot install AUR packages."
elif run_as_user yay -S --needed --noconfirm "${PACKAGES_AUR[@]}"; then
    success "AUR packages installed."
else
    # One broken package fails the whole batch: retry one by one
    warn "Batch install failed — retrying AUR packages one by one..."
    for pkg in "${PACKAGES_AUR[@]}"; do
        run_as_user yay -S --needed --noconfirm "$pkg" || warn "Failed to install AUR package '$pkg' — skipping."
    done
fi
rm -f "$SUDOERS_TMP"

# ── Hide unwanted desktop entries ─────────────────────────────────────────────
echo
info "═══ Hiding unwanted desktop entries ═══"
HIDDEN_ENTRIES=(
    /usr/share/applications/avahi-discover.desktop
    /usr/share/applications/bssh.desktop
    /usr/share/applications/bvnc.desktop
    /usr/share/applications/qv4l2.desktop
    /usr/share/applications/qvidcap.desktop
    /usr/share/applications/btop.desktop
    /usr/share/applications/micro.desktop
    /usr/share/applications/cmake-gui.desktop
)
for entry in "${HIDDEN_ENTRIES[@]}"; do
    if [[ -f "$entry" ]] && ! grep -q '^NoDisplay=true' "$entry"; then
        echo 'NoDisplay=true' >> "$entry"
        success "Hidden: $(basename "$entry")"
    fi
done

# ── Flatpak packages ──────────────────────────────────────────────────────────
echo
info "═══ Installing Flatpak packages ═══"
if ! command -v flatpak &>/dev/null; then
    warn "Flatpak is not installed — skipping."
else
    if [[ "$YES_MODE" == true ]]; then
        _install_flatpaks="Y"
    else
        read -rp "$(echo -e "${YELLOW}Do you want to install Flatpak packages? [Y/n]${RESET} ")" _install_flatpaks
        _install_flatpaks="${_install_flatpaks:-Y}"
    fi

    if [[ "$_install_flatpaks" =~ ^[Yy]$ ]]; then
        flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
        if ! flatpak install --noninteractive flathub "${PACKAGES_FLATPAK[@]}"; then
            ask_on_error "Failed to install one or more Flatpak apps."
        else
            success "Flatpak apps installed."
        fi
    else
        warn "Skipping Flatpak package installation."
    fi
fi

# ── zsh setup ─────────────────────────────────────────────────────────────────
echo
info "═══ Configuring zsh ═══"
for u in "$USERNAME" root; do
    if ! usermod --shell /usr/bin/zsh "$u"; then
        ask_on_error "Failed to set zsh shell for '${u}'."
    else
        success "Default shell set to zsh for '${u}'."
    fi
done

# root shares the user's .zshrc (root/ in this repo must not ship its own .zshrc,
# cp would write through this symlink and overwrite the user's file)
if ! ln -sf "${USER_HOME}/.zshrc" /root/.zshrc; then
    ask_on_error "Failed to symlink .zshrc for root."
else
    success "Symlinked /root/.zshrc → ${USER_HOME}/.zshrc"
fi

# ── Config files (directory mirror) ──────────────────────────────────────────
echo
info "═══ Copying config files ═══"

# Hyprland writes a default hyprland.conf on first login; this setup uses hyprland.lua
if [[ -f "${USER_HOME}/.config/hypr/hyprland.conf" ]]; then
    mv "${USER_HOME}/.config/hypr/hyprland.conf" "${USER_HOME}/.config/hypr/hyprland.conf.bak"
    warn "Moved the default hyprland.conf to hyprland.conf.bak"
fi

for entry in "${MIRROR_DIRS[@]}"; do
    src_subdir="${entry%%|*}"
    dst_prefix="${entry##*|}"
    src_path="${SCRIPT_DIR}/${src_subdir}"

    if [[ ! -d "$src_path" ]]; then
        warn "Mirror directory '${src_subdir}/' not found in project — skipping."
        continue
    fi

    info "Mirroring '${src_subdir}/' → '${dst_prefix}/'"
    while IFS= read -r -d '' file; do
        rel="${file#"${src_path}/"}"
        dst="${dst_prefix}/${rel}"
        mkdir -p "$(dirname "$dst")"
        if ! cp -a "$file" "$dst"; then
            ask_on_error "Failed to copy '${file}' → '${dst}'."
        else
            success "Copied: ${rel} → ${dst}"
        fi
    done < <(find "$src_path" -type f -print0)
done

info "Fixing ownership of ${USER_HOME}..."
chown -R "${USERNAME}:${USERNAME}" "$USER_HOME"
success "Ownership set for ${USER_HOME}."

# ── SDDM theme ────────────────────────────────────────────────────────────────
echo
info "═══ Setting up SDDM theme ═══"
THEMES=/usr/share/sddm/themes
if [[ -d "${THEMES}/sddm-astronaut-theme" ]]; then
    # Own copy so package updates don't reset the chosen variant
    rm -rf "${THEMES}/sddm-astronaut-custom"
    cp -r "${THEMES}/sddm-astronaut-theme" "${THEMES}/sddm-astronaut-custom"
    sed -i 's|^ConfigFile=.*|ConfigFile=Themes/pixel_sakura.conf|' "${THEMES}/sddm-astronaut-custom/metadata.desktop"
    success "SDDM theme 'sddm-astronaut-custom' (pixel_sakura) ready."
else
    warn "sddm-astronaut-theme is not installed — skipping."
fi

# ── Services & groups ─────────────────────────────────────────────────────────
echo
info "═══ Enabling services ═══"
for svc in "${SERVICES[@]}"; do
    if ! systemctl enable "$svc"; then
        ask_on_error "Failed to enable '${svc}'."
    fi
done
# -f replaces whatever display manager the installer enabled
if ! systemctl enable -f sddm; then
    ask_on_error "Failed to enable sddm."
fi
success "Services enabled."

if ! usermod -aG docker,input "$USERNAME"; then
    ask_on_error "Failed to add '${USERNAME}' to the docker/input groups."
else
    success "Added '${USERNAME}' to the docker and input groups."
fi

# ── Open in kitty option in Files ────────────────────────────────────────────
_uid=$(id -u "$USERNAME")
run_as_user env \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${_uid}/bus" \
    XDG_RUNTIME_DIR="/run/user/${_uid}" \
    gsettings set com.github.stunkymonkey.nautilus-open-any-terminal terminal kitty \
    || warn "Could not set kitty as the Files terminal (run this script from your Hyprland session)."

# ── Done ──────────────────────────────────────────────────────────────────────
echo
success "═══ Setup complete! ═══"

if [[ "$YES_MODE" == true ]]; then
    _reboot_ans="Y"
else
    read -rp "$(echo -e "${YELLOW}Do you want to reboot now? [y/N]${RESET} ")" _reboot_ans
    _reboot_ans="${_reboot_ans:-N}"
fi

if [[ "$_reboot_ans" =~ ^[Yy]$ ]]; then
    info "Rebooting system..."
    reboot
else
    info "Please reboot later for the shell, groups and services to take effect."
fi
