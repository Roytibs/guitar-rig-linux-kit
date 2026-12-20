#!/usr/bin/env bash
# Kit d'installation : Guitar Rig 7 sous Linux (Wine + WineASIO + PipeWire)
#
#   ./install.sh                         installation complète
#   ./install.sh --gr /chemin/setup.exe  idem + lance l'installateur de Guitar Rig
#   ./install.sh --skip-packages         ne touche pas aux paquets système
#
# Guitar Rig lui-même n'est PAS inclus : installe-le avec l'installateur officiel
# Native Instruments (licence valide, ou Guitar Rig 7 Player, gratuit).

set -u
KIT="$(cd "$(dirname "$0")" && pwd)"
export WINEPREFIX="${WINEPREFIX:-$HOME/.wine}"
export WINEDEBUG=-all
SKIP_PKG=0; GR_SETUP=""
while (( $# )); do
  case $1 in
    --skip-packages) SKIP_PKG=1 ;;
    --gr) GR_SETUP=$2; shift ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "Option inconnue : $1"; exit 1 ;;
  esac; shift
done

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!\033[0m %s\n' "$*"; }
die()  { printf '\n\033[31mERREUR : %s\033[0m\n' "$*"; exit 1; }

[[ $EUID -eq 0 ]] && die "Lance ce script avec ton utilisateur normal, pas en root (il demandera sudo si besoin)."

# ------------------------------------------------------------------ paquets --
step "1. Paquets système"
if (( SKIP_PKG )); then
  warn "ignoré (--skip-packages)"
elif command -v pacman >/dev/null; then
  sudo pacman -S --needed --noconfirm wine pipewire pipewire-jack wireplumber \
       realtime-privileges base-devel git || die "installation des paquets impossible"
  if ! pacman -Q wineasio >/dev/null 2>&1; then
    if   command -v paru >/dev/null; then paru -S --needed --noconfirm wineasio
    elif command -v yay  >/dev/null; then yay  -S --needed --noconfirm wineasio
    else
      tmp=$(mktemp -d); git clone -q https://aur.archlinux.org/wineasio.git "$tmp/wineasio" \
        && (cd "$tmp/wineasio" && makepkg -si --noconfirm) || die "compilation de wineasio (AUR) impossible"
      rm -rf "$tmp"
    fi
  fi
  pacman -Q wineasio >/dev/null 2>&1 && ok "wineasio installé" || die "wineasio absent"
  if ! id -nG | grep -qw realtime; then
    sudo usermod -aG realtime "$USER" && warn "ajouté au groupe « realtime » : il faudra te déconnecter/reconnecter (ou redémarrer)"
  fi
else
  warn "Distribution non Arch : installe toi-même wine, pipewire-jack et wineasio"
  warn "(Debian/Ubuntu : wineasio via le dépôt KXStudio ; Fedora : paquet wineasio de RPM Fusion/COPR),"
  warn "puis relance : ./install.sh --skip-packages"
fi
for c in wine pw-link pw-metadata; do command -v $c >/dev/null || die "commande « $c » introuvable"; done

# ---------------------------------------------------------------- PipeWire --
step "2. Réglages PipeWire (48 kHz, buffer 128 par défaut)"
mkdir -p ~/.config/pipewire/pipewire.conf.d
if ! cmp -s "$KIT/files/10-guitare.conf" ~/.config/pipewire/pipewire.conf.d/10-guitare.conf; then
  cp "$KIT/files/10-guitare.conf" ~/.config/pipewire/pipewire.conf.d/
  systemctl --user restart pipewire pipewire-pulse wireplumber 2>/dev/null; sleep 3
fi
ok "~/.config/pipewire/pipewire.conf.d/10-guitare.conf"

# --------------------------------------------------------------- préfixe Wine --
step "3. Préfixe Wine ($WINEPREFIX)"
if [[ ! -f $WINEPREFIX/system.reg ]]; then
  wineboot -i >/dev/null 2>&1; wineserver -w
  ok "préfixe créé"
else
  ok "préfixe existant conservé"
fi

# ------------------------------------------------------------------ WineASIO --
step "4. Pilote WineASIO"
find_one() { for f in "$@"; do [[ -e $f ]] && { echo "$f"; return; }; done; }
DLL=$(find_one /usr/lib/wine/x86_64-windows/wineasio64.dll /usr/lib64/wine/x86_64-windows/wineasio64.dll \
               /usr/lib/x86_64-linux-gnu/wine/x86_64-windows/wineasio64.dll /opt/wine-stable/lib64/wine/x86_64-windows/wineasio64.dll)
SO=$(find_one  /usr/lib/wine/x86_64-unix/wineasio64.dll.so /usr/lib64/wine/x86_64-unix/wineasio64.dll.so \
               /usr/lib/x86_64-linux-gnu/wine/x86_64-unix/wineasio64.dll.so /opt/wine-stable/lib64/wine/x86_64-unix/wineasio64.dll.so)
[[ -n $DLL && -n $SO ]] || die "fichiers wineasio64.dll / .dll.so introuvables (wineasio est-il installé ?)"

# Même méthode que sur le PC d'origine : copie locale + WINEDLLPATH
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

# Réglages WineASIO (identiques au PC d'origine)
K='HKCU\Software\Wine\WineASIO'
wine reg add "$K" /v "Number of inputs"      /t REG_DWORD /d 16  /f >/dev/null 2>&1
wine reg add "$K" /v "Number of outputs"     /t REG_DWORD /d 16  /f >/dev/null 2>&1
wine reg add "$K" /v "Fixed buffersize"      /t REG_DWORD /d 1   /f >/dev/null 2>&1
wine reg add "$K" /v "Preferred buffersize"  /t REG_DWORD /d 256 /f >/dev/null 2>&1
wine reg add "$K" /v "Connect to hardware"   /t REG_DWORD /d 0   /f >/dev/null 2>&1
wine reg add "$K" /v "Autostart server"      /t REG_DWORD /d 0   /f >/dev/null 2>&1
wineserver -w
if grep -aq 'InProcServer32' <(grep -a -A3 '48D0C522-BFCC-45CC-8B84-17F25F33E6E8' "$WINEPREFIX/system.reg"); then
  ok "WineASIO enregistré (16 entrées/sorties, buffer 256)"
else
  die "l'enregistrement de WineASIO a échoué"
fi

# ------------------------------------------------------------------- lanceur --
step "5. Lanceur « guitar-rig7 » et entrée de menu"
mkdir -p ~/.local/bin ~/.local/share/applications
install -m 755 "$KIT/files/guitar-rig7" ~/.local/bin/guitar-rig7
cat > ~/.local/share/applications/guitar-rig-7-linux.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Guitar Rig 7
Comment=Guitar Rig 7 (Wine + WineASIO), branché automatiquement sur la carte son
Exec=$HOME/.local/bin/guitar-rig7
Icon=audio-input-microphone
Categories=Audio;AudioVideo;Music;
StartupWMClass=guitar rig 7.exe
EOF
ok "~/.local/bin/guitar-rig7 + menu « Guitar Rig 7 »"

# ------------------------------------------------------------ carte son -------
step "6. Carte son"
"$HOME/.local/bin/guitar-rig7" --config || die "configuration de la carte son interrompue"

# --------------------------------------------------------------- Guitar Rig ---
step "7. Guitar Rig 7"
if [[ -n $GR_SETUP ]]; then
  [[ -f $GR_SETUP ]] || die "installateur introuvable : $GR_SETUP"
  warn "Lancement de l'installateur Native Instruments (laisse les dossiers par défaut)…"
  wine "$GR_SETUP"; wineserver -w
fi
# Masque l'entrée de menu créée par Wine (elle lance GR sans les branchements)
find ~/.local/share/applications/wine -name 'Guitar Rig 7*.desktop' ! -iname '*sinstall*' ! -iname '*uninst*' 2>/dev/null \
  | while read -r f; do grep -q '^NoDisplay=true' "$f" || echo 'NoDisplay=true' >> "$f"; done
if find "$WINEPREFIX/drive_c/Program Files/Native Instruments" -maxdepth 3 -name 'Guitar Rig 7*.exe' 2>/dev/null | grep -q .; then
  ok "Guitar Rig 7 détecté"
else
  warn "Guitar Rig 7 n'est pas encore installé. Installe-le avec l'installateur officiel :"
  warn "    WINEPREFIX=$WINEPREFIX wine /chemin/vers/installateur-Guitar-Rig.exe"
  warn "puis relance ./install.sh --skip-packages (pour masquer l'entrée de menu Wine)."
fi

cat <<EOF

$(printf '\033[1;32m')Installation terminée.$(printf '\033[0m')

  • Lance « Guitar Rig 7 » depuis le menu (pas l'entrée créée par Wine).
  • Au 1er lancement : File > Audio and MIDI Settings > Audio
      Driver « ASIO », Device « WineASIO Driver », puis choisis l'Input de ta guitare.
  • Changer de carte son :      guitar-rig7 --config
  • Changer le buffer/latence : wineasio-settings (« Preferred buffersize »), puis relance Guitar Rig.
  • Ferme toujours Guitar Rig normalement (croix / File > Quit).
EOF
id -nG | grep -qw realtime || printf '\n\033[33m  ⚠ Déconnecte-toi puis reconnecte-toi (groupe realtime) avant de jouer.\033[0m\n'
