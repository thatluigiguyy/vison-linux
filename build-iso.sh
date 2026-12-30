#!/bin/bash
# Build the Vison Linux live ISO. This script is meant to run as root inside a
# privileged debian:bookworm container, so every live-build tool, mirror and
# path is the native Debian one (no Ubuntu-vs-Debian breakage).
set -eux

export DEBIAN_FRONTEND=noninteractive
WORK="${1:-/work}"          # repo is mounted here; wallpaper.png lives at its root
OUT="$WORK/out"             # finished ISO is copied here
mkdir -p "$OUT"

# --- tools ---
apt-get update
apt-get install -y \
  live-build xorriso isolinux syslinux syslinux-common syslinux-utils \
  grub-efi-amd64-bin grub-pc-bin mtools dosfstools ca-certificates

# --- fresh build tree ---
rm -rf /iso && mkdir -p /iso && cd /iso

lb config \
  --distribution bookworm \
  --archive-areas "main contrib non-free non-free-firmware" \
  --apt-indices false \
  --apt-recommends false \
  --debian-installer false \
  --linux-flavours amd64 \
  --bootappend-live "boot=live components quiet splash hostname=vison username=vison" \
  --iso-application "Vison Linux" \
  --iso-volume "Vison Linux" \
  --iso-publisher "LS Technologies and Entertainment"

# --- desktop + apps that go inside the image ---
mkdir -p config/package-lists
cat > config/package-lists/vison.list.chroot <<'EOF'
xorg
xfce4
xfce4-terminal
xfce4-goodies
lightdm
network-manager-gnome
firefox-esr
sudo
nano
neofetch
fonts-dejavu
EOF

# --- branding: rename the OS to Vison Linux ---
mkdir -p config/hooks/live
cat > config/hooks/live/0100-vison-branding.hook.chroot <<'EOF'
#!/bin/sh
set -e
cat > /etc/os-release <<OSR
PRETTY_NAME="Vison Linux 1.0"
NAME="Vison Linux"
ID=vison
ID_LIKE=debian
VERSION="1.0"
HOME_URL="https://github.com/thatluigiguyy/vison-linux"
OSR
echo "Vison Linux 1.0 \\n \\l" > /etc/issue
echo "Welcome to Vison Linux - made by Luigi and Claude" > /etc/motd
EOF
chmod +x config/hooks/live/0100-vison-branding.hook.chroot

# --- wallpaper + default XFCE background ---
mkdir -p config/includes.chroot/usr/share/backgrounds
cp "$WORK/wallpaper.png" config/includes.chroot/usr/share/backgrounds/vison.png || true

mkdir -p config/includes.chroot/etc/skel/.config/autostart
cat > config/includes.chroot/etc/skel/.config/autostart/vison-wall.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Vison Wallpaper
Exec=sh -c "sleep 3; xfconf-query -c xfce4-desktop -p /backdrop/screen0/monitorVirtual-1/workspace0/last-image -s /usr/share/backgrounds/vison.png || xfconf-query -c xfce4-desktop -l | grep last-image | while read p; do xfconf-query -c xfce4-desktop -p \"$p\" -s /usr/share/backgrounds/vison.png; done"
X-GNOME-Autostart-enabled=true
EOF

# --- build ---
lb build

# --- hand the ISO back to the runner ---
ISO=$(ls *.iso | head -1)
cp "$ISO" "$OUT/Vison-Linux-1.0-amd64.iso"
ls -lh "$OUT"
