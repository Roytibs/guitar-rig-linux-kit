#!/usr/bin/env bash
# Install kit: Guitar Rig 7 on Linux (Wine + WineASIO + PipeWire)
#
#   ./install.sh                          full install
#   ./install.sh --gr /path/to/setup.exe  same + run the Guitar Rig installer
#   ./install.sh --skip-packages          don't touch system packages
#
# Guitar Rig itself is NOT included: install it with the official Native
# Instruments installer (valid license, or the free Guitar Rig 7 Player).
#
# Language: follows the system locale (French if it starts with "fr", English
# otherwise). Force it with GR_LANG=en or GR_LANG=fr.

set -u
KIT="$(cd "$(dirname "$0")" && pwd)"
export WINEPREFIX="${WINEPREFIX:-$HOME/.wine}"
export WINEDEBUG=-all

case "${GR_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}}" in fr*) GR_LANG=fr ;; *) GR_LANG=en ;; esac
export GR_LANG
t() { [[ $GR_LANG == fr ]] && printf '%s' "$1" || printf '%s' "$2"; }   # t "français" "English"

SKIP_PKG=0; GR_SETUP=""
while (( $# )); do
  case $1 in
    --skip-packages) SKIP_PKG=1 ;;
    --gr) GR_SETUP=${2:-}; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "$(t "Option inconnue" "Unknown option") : $1"; exit 1 ;;
  esac; shift
done

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!\033[0m %s\n' "$*"; }
die()  { printf '\n\033[31m%s : %s\033[0m\n' "$(t ERREUR ERROR)" "$*"; exit 1; }

[[ $EUID -eq 0 ]] && die "$(t "Lance ce script avec ton utilisateur normal, pas en root (il demandera sudo si besoin)." \
                              "Run this script as your normal user, not as root (it will ask for sudo when needed).")"

# ----------------------------------------------------------------- packages --
step "$(t "1. Paquets système" "1. System packages")"
if (( SKIP_PKG )); then
  warn "$(t "ignoré (--skip-packages)" "skipped (--skip-packages)")"
elif command -v pacman >/dev/null; then
  sudo pacman -S --needed --noconfirm wine pipewire pipewire-jack wireplumber \
       realtime-privileges base-devel git || die "$(t "installation des paquets impossible" "package installation failed")"
  if ! pacman -Q wineasio >/dev/null 2>&1; then
    if   command -v paru >/dev/null; then paru -S --needed --noconfirm wineasio
    elif command -v yay  >/dev/null; then yay  -S --needed --noconfirm wineasio
    else
      tmp=$(mktemp -d); git clone -q https://aur.archlinux.org/wineasio.git "$tmp/wineasio" \
        && (cd "$tmp/wineasio" && makepkg -si --noconfirm) \
        || die "$(t "compilation de wineasio (AUR) impossible" "building wineasio (AUR) failed")"
      rm -rf "$tmp"
    fi
  fi
  pacman -Q wineasio >/dev/null 2>&1 && ok "$(t "wineasio installé" "wineasio installed")" \
    || die "$(t "wineasio absent" "wineasio missing")"
  if ! id -nG | grep -qw realtime; then
    sudo usermod -aG realtime "$USER" && warn "$(t "ajouté au groupe « realtime » : il faudra te déconnecter/reconnecter (ou redémarrer)" \
                                                   "added to the « realtime » group: you'll need to log out and back in (or reboot)")"
  fi
else
  if [[ $GR_LANG == fr ]]; then
    warn "Distribution non Arch : installe toi-même wine, pipewire-jack et wineasio"
    warn "(Debian/Ubuntu : wineasio via le dépôt KXStudio ; Fedora : paquet wineasio de RPM Fusion/COPR),"
    warn "puis relance : ./install.sh --skip-packages"
  else
    warn "Not an Arch-based distribution: install wine, pipewire-jack and wineasio yourself"
    warn "(Debian/Ubuntu: wineasio from the KXStudio repository; Fedora: wineasio from RPM Fusion/COPR),"
    warn "then run: ./install.sh --skip-packages"
  fi
fi
for c in wine pw-link pw-metadata; do
  command -v $c >/dev/null || die "$(t "commande « $c » introuvable" "command « $c » not found")"
done

# ----------------------------------------------------------------- PipeWire --
step "$(t "2. Réglages PipeWire (48 kHz, buffer 128 par défaut)" "2. PipeWire settings (48 kHz, 128 buffer by default)")"
mkdir -p ~/.config/pipewire/pipewire.conf.d
if ! cmp -s "$KIT/files/10-guitare.conf" ~/.config/pipewire/pipewire.conf.d/10-guitare.conf; then
  cp "$KIT/files/10-guitare.conf" ~/.config/pipewire/pipewire.conf.d/
  systemctl --user restart pipewire pipewire-pulse wireplumber 2>/dev/null; sleep 3
fi
ok "~/.config/pipewire/pipewire.conf.d/10-guitare.conf"

# -------------------------------------------------------------- Wine prefix --
step "$(t "3. Préfixe Wine" "3. Wine prefix") ($WINEPREFIX)"
if [[ ! -f $WINEPREFIX/system.reg ]]; then
  wineboot -i >/dev/null 2>&1; wineserver -w
  ok "$(t "préfixe créé" "prefix created")"
else
  ok "$(t "préfixe existant conservé" "existing prefix kept")"
fi

# ----------------------------------------------------------------- WineASIO --
step "$(t "4. Pilote WineASIO" "4. WineASIO driver")"
find_one() { for f in "$@"; do [[ -e $f ]] && { echo "$f"; return; }; done; }
DLL=$(find_one /usr/lib/wine/x86_64-windows/wineasio64.dll /usr/lib64/wine/x86_64-windows/wineasio64.dll \
               /usr/lib/x86_64-linux-gnu/wine/x86_64-windows/wineasio64.dll /opt/wine-stable/lib64/wine/x86_64-windows/wineasio64.dll)
SO=$(find_one  /usr/lib/wine/x86_64-unix/wineasio64.dll.so /usr/lib64/wine/x86_64-unix/wineasio64.dll.so \
               /usr/lib/x86_64-linux-gnu/wine/x86_64-unix/wineasio64.dll.so /opt/wine-stable/lib64/wine/x86_64-unix/wineasio64.dll.so)
[[ -n $DLL && -n $SO ]] || die "$(t "fichiers wineasio64.dll / .dll.so introuvables (wineasio est-il installé ?)" \
                                    "wineasio64.dll / .dll.so not found (is wineasio installed?)")"

# Local copy + WINEDLLPATH (method that works with recent Wine versions)
L=~/.local/lib/wineasio
mkdir -p $L/x86_64-windows $L/x86_64-unix
cp "$DLL" $L/x86_64-windows/wineasio.dll;    cp "$DLL" $L/x86_64-windows/wineasio64.dll
cp "$SO"  $L/x86_64-unix/wineasio.dll.so;    cp "$SO"  $L/x86_64-unix/wineasio64.dll.so
export WINEDLLPATH=$L
mkdir -p ~/.config/environment.d
printf 'WINEDLLPATH=%s\n' "$L" > ~/.config/environment.d/wineasio.conf
cp "$DLL" "$WINEPREFIX/drive_c/windows/system32/wineasio64.dll"
wine regsvr32 /s wineasio64.dll >/dev/null 2>&1
wine reg add 'HKLM\Software\ASIO\WineASIO' /v CLSID /d '{48D0C522-BFCC-45CC-8B84-17F25F33E6E8}' /f >/dev/null 2>&1
wine reg add 'HKLM\Software\ASIO\WineASIO' /v Description /d 'WineASIO Driver' /f >/dev/null 2>&1

# WineASIO settings
K='HKCU\Software\Wine\WineASIO'
wine reg add "$K" /v "Number of inputs"      /t REG_DWORD /d 16  /f >/dev/null 2>&1
wine reg add "$K" /v "Number of outputs"     /t REG_DWORD /d 16  /f >/dev/null 2>&1
wine reg add "$K" /v "Fixed buffersize"      /t REG_DWORD /d 1   /f >/dev/null 2>&1
wine reg add "$K" /v "Preferred buffersize"  /t REG_DWORD /d 256 /f >/dev/null 2>&1
wine reg add "$K" /v "Connect to hardware"   /t REG_DWORD /d 0   /f >/dev/null 2>&1
wine reg add "$K" /v "Autostart server"      /t REG_DWORD /d 0   /f >/dev/null 2>&1
wineserver -w
if grep -aq 'InProcServer32' <(grep -a -A3 '48D0C522-BFCC-45CC-8B84-17F25F33E6E8' "$WINEPREFIX/system.reg"); then
  ok "$(t "WineASIO enregistré (16 entrées/sorties, buffer 256)" "WineASIO registered (16 inputs/outputs, 256 buffer)")"
else
  die "$(t "l'enregistrement de WineASIO a échoué" "WineASIO registration failed")"
fi

# ----------------------------------------------------------------- launcher --
step "$(t "5. Lanceur « guitar-rig7 » et entrée de menu" "5. « guitar-rig7 » launcher and menu entry")"
mkdir -p ~/.local/bin ~/.local/share/applications
install -m 755 "$KIT/files/guitar-rig7" ~/.local/bin/guitar-rig7
cat > ~/.local/share/applications/guitar-rig-7-linux.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Guitar Rig 7
Comment=Guitar Rig 7 (Wine + WineASIO), auto-connected to your sound card
Comment[fr]=Guitar Rig 7 (Wine + WineASIO), branché automatiquement sur la carte son
Exec=$HOME/.local/bin/guitar-rig7
Icon=audio-input-microphone
Categories=Audio;AudioVideo;Music;
StartupWMClass=guitar rig 7.exe
EOF
ok "~/.local/bin/guitar-rig7 + $(t "menu" "menu entry") « Guitar Rig 7 »"

# --------------------------------------------------------------- sound card --
step "$(t "6. Carte son" "6. Sound card")"
"$HOME/.local/bin/guitar-rig7" --config \
  || die "$(t "configuration de la carte son interrompue" "sound card setup interrupted")"

# --------------------------------------------------------------- Guitar Rig --
step "7. Guitar Rig 7"
if [[ -n $GR_SETUP ]]; then
  [[ -f $GR_SETUP ]] || die "$(t "installateur introuvable" "installer not found") : $GR_SETUP"
  warn "$(t "Lancement de l'installateur Native Instruments (laisse les dossiers par défaut)…" \
            "Starting the Native Instruments installer (keep the default folders)…")"
  wine "$GR_SETUP"; wineserver -w
fi
# Hide the menu entry created by Wine (it starts GR without the connections)
find ~/.local/share/applications/wine -name 'Guitar Rig 7*.desktop' ! -iname '*sinstall*' ! -iname '*uninst*' 2>/dev/null \
  | while read -r f; do grep -q '^NoDisplay=true' "$f" || echo 'NoDisplay=true' >> "$f"; done
if find "$WINEPREFIX/drive_c/Program Files/Native Instruments" -maxdepth 3 -name 'Guitar Rig 7*.exe' 2>/dev/null | grep -q .; then
  ok "$(t "Guitar Rig 7 détecté" "Guitar Rig 7 found")"
else
  if [[ $GR_LANG == fr ]]; then
    warn "Guitar Rig 7 n'est pas encore installé. Installe-le avec l'installateur officiel :"
    warn "    WINEPREFIX=$WINEPREFIX wine /chemin/vers/installateur-Guitar-Rig.exe"
    warn "puis relance ./install.sh --skip-packages (pour masquer l'entrée de menu Wine)."
  else
    warn "Guitar Rig 7 is not installed yet. Install it with the official installer:"
    warn "    WINEPREFIX=$WINEPREFIX wine /path/to/Guitar-Rig-installer.exe"
    warn "then run ./install.sh --skip-packages again (to hide Wine's menu entry)."
  fi
fi

G=$(printf '\033[1;32m'); Y=$(printf '\033[33m'); N=$(printf '\033[0m')
if [[ $GR_LANG == fr ]]; then cat <<EOF

${G}Installation terminée.${N}

  • Lance « Guitar Rig 7 » depuis le menu (pas l'entrée créée par Wine).
  • Au 1er lancement : File > Audio and MIDI Settings > Audio
      Driver « ASIO », Device « WineASIO Driver », puis choisis l'Input de ta guitare.
  • Changer de carte son :      guitar-rig7 --config
  • Changer le buffer/latence : wineasio-settings (« Preferred buffersize »), puis relance Guitar Rig.
  • Ferme toujours Guitar Rig normalement (croix / File > Quit).
EOF
else cat <<EOF

${G}Installation complete.${N}

  • Start « Guitar Rig 7 » from the menu (not the entry created by Wine).
  • On first launch: File > Audio and MIDI Settings > Audio
      Driver « ASIO », Device « WineASIO Driver », then pick your guitar's Input.
  • Change sound card:       guitar-rig7 --config
  • Change buffer/latency:   wineasio-settings (« Preferred buffersize »), then restart Guitar Rig.
  • Always close Guitar Rig normally (close button / File > Quit).
EOF
fi
id -nG | grep -qw realtime || printf '\n%s  ⚠ %s%s\n' "$Y" \
  "$(t "Déconnecte-toi puis reconnecte-toi (groupe realtime) avant de jouer." \
       "Log out and back in (realtime group) before playing.")" "$N"
