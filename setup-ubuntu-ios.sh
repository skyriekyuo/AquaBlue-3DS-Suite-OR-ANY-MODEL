#!/data/data/com.termux/files/usr/bin/bash
set -e

termux-wake-lock
pkg update -y && pkg upgrade -y
pkg install -y x11-repo
pkg install -y proot-distro termux-x11-nightly pulseaudio git curl tmux openssh

proot-distro install ubuntu || true

proot-distro login ubuntu --shared-tmp -- bash -c '
  export DEBIAN_FRONTEND=noninteractive
  apt update
  apt install -y --no-install-recommends xfce4 xfce4-terminal plank dbus-x11 git ca-certificates gtk2-engines-murrine sassc rofi xfdashboard onboard xfce4-pulseaudio-plugin xfce4-whiskermenu-plugin

  mkdir -p ~/.themes ~/.icons ~/.config/autostart ~/src && cd ~/src
  rm -rf WhiteSur-gtk-theme WhiteSur-icon-theme
  git clone --depth=1 --single-branch https://github.com/vinceliuice/WhiteSur-gtk-theme.git
  ./WhiteSur-gtk-theme/install.sh -c Dark -t blue
  git clone --depth=1 --single-branch https://github.com/vinceliuice/WhiteSur-icon-theme.git
  ./WhiteSur-icon-theme/install.sh

  cat << "DESKTOP" > ~/.config/autostart/plank.desktop
[Desktop Entry]
Type=Application
Name=Plank
Exec=plank
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
DESKTOP

  apt clean && rm -rf /var/lib/apt/lists/*
  dbus-launch xfconf-query -c xsettings -p /Net/ThemeName -s "WhiteSur-Dark"
  dbus-launch xfconf-query -c xsettings -p /Net/IconThemeName -s "WhiteSur-dark"
  dbus-launch xfconf-query -c xfwm4 -p /general/theme -s "WhiteSur-Dark"
  dbus-launch xfconf-query -c xfce4-panel -p /panels/panel-1/position -s "p=6;x=0;y=0" -n -t string
  dbus-launch xfconf-query -c xfce4-panel -p /panels/panel-1/position-locked -s true -n -t bool
'

cat << 'LAUNCHER' > ~/start-ubuntu.sh
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock
pkill -9 -f termux-x11 2>/dev/null || true
pkill -9 -f pulseaudio 2>/dev/null || true
rm -rf ${TMPDIR}/.X*-lock ${TMPDIR}/.X11-unix/X* 2>/dev/null || true
pulseaudio --start --load="module-native-protocol-tcp auth-ip-acl=127.0.0.1 auth-anonymous=1" --exit-idle-time=-1
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 &
sleep 2
am start --user 0 -n com.termux.x11/com.termux.x11.MainActivity
proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 PULSE_SERVER=127.0.0.1 dbus-launch --exit-with-session startxfce4
LAUNCHER

chmod +x ~/start-ubuntu.sh
termux-wake-unlock
echo "Setup complete! Run ~/start-ubuntu.sh to launch."