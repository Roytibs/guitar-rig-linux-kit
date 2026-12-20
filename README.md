# Guitar Rig 7 on Linux — install kit

**[English](#english) · [Français](#français)**

---

## English

Sets up a Linux PC to run **Guitar Rig 7** (Windows version) with Wine,
WineASIO and PipeWire: low latency, and **no qpwgraph needed**.

> Guitar Rig is **not** included. Install it with the official Native
> Instruments installer (valid license), or use the free **Guitar Rig 7 Player**.

Tested on CachyOS / Arch with a Behringer UMC204HD. Other distributions work
too, but you install the packages yourself (see below).

> The installer's prompts and messages are in French. The two questions it asks
> are translated in the sound card section below.

### Install (3 steps)

```bash
git clone https://github.com/Roytibs/guitar-rig-linux-kit.git
cd guitar-rig-linux-kit
./install.sh --gr /path/to/Guitar-Rig-installer.exe
```

(without `--gr`, the script prepares everything and you run the Guitar Rig installer later)

The script:

1. installs `wine`, `pipewire-jack`, `realtime-privileges` and `wineasio` (from the AUR);
2. tunes PipeWire for guitar (48 kHz, 128 buffer by default);
3. creates the Wine prefix `~/.wine`;
4. installs and registers the **WineASIO** driver (16 inputs/outputs, 256 buffer);
5. installs the `guitar-rig7` launcher and the **Guitar Rig 7** menu entry;
6. **asks for your sound card** (see below);
7. runs the Guitar Rig installer if you passed `--gr`.

Then **log out and back in** (for the `realtime` group).

### ⚠ Choosing the sound card: the launcher does it, not WineASIO

A lot of people look for a place to enter their sound card's name in the
**WineASIO Settings** panel. **There is no such field.** That panel only sets
the number of inputs/outputs and the buffer size.

You choose the card during installation, or later with:

```bash
guitar-rig7 --config
```

The script lists the cards it finds and asks two questions:

| Question (shown in French) | Meaning | Answer |
|---|---|---|
| **1/2** *Sur quelle carte son est branchée ta GUITARE (entrée) ?* | Which sound card is your **guitar** plugged into (input)? | the card your guitar cable goes into |
| **2/2** *Sur quelle carte son veux-tu ÉCOUTER le son (sortie) ?* | Which card do you want to **listen** on (output)? | usually the same card |

Tip: with a USB interface (UMC204HD, Focusrite…), pick the input entry that has
**all the jacks** (e.g. “UMC204HD 192k 0 — 2 entrée(s)”), not “Input 1” alone.

The mapping is then fixed:

- card jack 1 → Guitar Rig **Input 1**, jack 2 → **Input 2**…
- Guitar Rig **Output 1/2** → card outputs 1/2 (headphones / monitors)

#### In Guitar Rig (first launch)

*File › Audio and MIDI Settings › Audio*

- **Driver**: `ASIO` — **Device**: `WineASIO Driver`
- **Routing › Inputs**: pick the Input that matches your guitar's jack
  (guitar in jack 2 of the card → `Input 2`).

### Everyday use

- Start **Guitar Rig 7** from the menu. The launcher starts Guitar Rig, waits a
  few seconds, then connects the guitar input and the outputs. You don't need qpwgraph.
- **Close Guitar Rig normally** (window close button or *File › Quit*).
- Clicking the shortcut twice won't start a second instance.

| I want to… | Command |
|---|---|
| change sound card | `guitar-rig7 --config` |
| change latency (buffer) | `wineasio-settings` → *Preferred buffersize* (64 / 128 / 256…), then restart Guitar Rig |
| reconnect a Guitar Rig that's already open | `guitar-rig7 --link` |

### Troubleshooting

| Symptom | Cause / fix |
|---|---|
| No sound | Guitar Rig was started some other way than the menu → `guitar-rig7 --link`. Or the card changed → `guitar-rig7 --config`. |
| “An instance is already running” when it isn't | Lock file left by a crash. The launcher removes it itself: start again from the menu. |
| Your own presets missing from the browser | Same lock. Close Guitar Rig, then start it again from the menu. |
| Crackling | Buffer too small: raise *Preferred buffersize* (128 → 256) in `wineasio-settings`. |
| Latency doesn't change | The value is read at startup: close and restart Guitar Rig. |
| Sound card missing from the list | Plug it in before running `guitar-rig7 --config`, and check it shows up in the system's audio settings. |

### Other distributions

Install `wine`, `pipewire-jack` and **wineasio** yourself:

- Debian/Ubuntu: KXStudio repository;
- Fedora: RPM Fusion or COPR.

Add yourself to the realtime group (`realtime` or `audio`), then run:

```bash
./install.sh --skip-packages
```

### Installed files

| File | Purpose |
|---|---|
| `~/.local/bin/guitar-rig7` | launcher (connections, buffer, lock) |
| `~/.config/guitar-rig7/ports.conf` | chosen sound card |
| `~/.config/pipewire/pipewire.conf.d/10-guitare.conf` | 48 kHz / 128 buffer |
| `~/.local/lib/wineasio/`, `~/.config/environment.d/wineasio.conf` | WineASIO driver |
| `~/.local/share/applications/guitar-rig-7-linux.desktop` | menu entry |

To uninstall, delete these files (and `~/.wine` if you don't use it for anything else).

### License

MIT, see [LICENSE](LICENSE). Guitar Rig is a Native Instruments product and is not covered by this license.

---

## Français

Prépare un PC Linux pour faire tourner **Guitar Rig 7** (version Windows) avec
Wine, WineASIO et PipeWire, avec une latence basse et **sans qpwgraph**.

> Guitar Rig n'est **pas** inclus. Installe-le avec l'installateur officiel
> Native Instruments (licence valide), ou utilise **Guitar Rig 7 Player**, qui est gratuit.

Testé sur CachyOS / Arch avec une Behringer UMC204HD. Les autres distributions
marchent aussi, mais il faut installer les paquets à la main (voir plus bas).

---

### Installation (3 étapes)

```bash
git clone https://github.com/Roytibs/guitar-rig-linux-kit.git
cd guitar-rig-linux-kit
./install.sh --gr /chemin/vers/installateur-Guitar-Rig.exe
```

(sans `--gr`, le script prépare tout et tu lances l'installateur de Guitar Rig plus tard)

Le script :

1. installe `wine`, `pipewire-jack`, `realtime-privileges` et `wineasio` (depuis l'AUR) ;
2. règle PipeWire pour la guitare (48 kHz, buffer 128 par défaut) ;
3. crée le préfixe Wine `~/.wine` ;
4. installe et enregistre le pilote **WineASIO** (16 entrées/sorties, buffer 256) ;
5. installe le lanceur `guitar-rig7` et l'entrée de menu **Guitar Rig 7** ;
6. **te demande ta carte son** (voir ci-dessous) ;
7. lance l'installateur de Guitar Rig si tu as donné `--gr`.

Ensuite, **déconnecte-toi puis reconnecte-toi** (pour le groupe `realtime`).

---

### ⚠ Choisir la carte son : c'est le lanceur qui le fait, pas WineASIO

Beaucoup de gens cherchent où mettre le nom de leur carte son dans le panneau
**WineASIO Settings**. **Il n'y a pas de champ pour ça.** Ce panneau ne règle que
le nombre d'entrées/sorties et la taille du buffer.

Le choix de la carte se fait pendant l'installation, ou plus tard avec :

```bash
guitar-rig7 --config
```

Le script affiche la liste des cartes détectées et pose deux questions :

| Question | Réponse |
|---|---|
| **1/2** Sur quelle carte son est branchée ta **guitare** (entrée) ? | la carte où est branché le jack de la guitare |
| **2/2** Sur quelle carte veux-tu **écouter** le son (sortie) ? | souvent la même carte |

Astuce : avec une carte USB (UMC204HD, Focusrite…), choisis l'entrée qui a
**toutes les prises** (par ex. « UMC204HD 192k 0 — 2 entrées »), pas « Input 1 » seul.

La correspondance est ensuite fixe :

- prise 1 de la carte → **Input 1** de Guitar Rig, prise 2 → **Input 2**…
- **Output 1/2** de Guitar Rig → sorties 1/2 de la carte (casque / enceintes)

#### Dans Guitar Rig (au premier lancement)

*File › Audio and MIDI Settings › Audio*

- **Driver** : `ASIO` — **Device** : `WineASIO Driver`
- **Routing › Inputs** : prends l'Input qui correspond à la prise de ta guitare
  (guitare branchée sur la prise 2 de la carte → `Input 2`).

---

### Utilisation au quotidien

- Lance **Guitar Rig 7** depuis le menu. Le lanceur démarre Guitar Rig, attend
  quelques secondes puis branche l'entrée guitare et les sorties. Tu n'as pas
  besoin de qpwgraph.
- **Ferme Guitar Rig normalement** (croix ou *File › Quit*).
- Si tu cliques deux fois sur le raccourci, ça ne lance pas une deuxième instance.

| Je veux… | Commande |
|---|---|
| changer de carte son | `guitar-rig7 --config` |
| changer la latence (buffer) | `wineasio-settings` → *Preferred buffersize* (64 / 128 / 256…), puis relancer Guitar Rig |
| rebrancher un Guitar Rig déjà ouvert | `guitar-rig7 --link` |

---

### Dépannage

| Symptôme | Cause / solution |
|---|---|
| Pas de son | Guitar Rig a été lancé autrement que par le menu → `guitar-rig7 --link`. Ou la carte a changé → `guitar-rig7 --config`. |
| « Une instance est déjà lancée » alors que non | Verrou laissé par un plantage. Le lanceur le supprime tout seul : relance depuis le menu. |
| Presets perso absents du navigateur | Même verrou. Ferme Guitar Rig puis relance depuis le menu. |
| Craquements | Buffer trop petit : monte *Preferred buffersize* (128 → 256) dans `wineasio-settings`. |
| La latence ne change pas | La valeur est lue au lancement : ferme et relance Guitar Rig. |
| Carte son absente de la liste | Branche-la avant de lancer `guitar-rig7 --config`, et vérifie qu'elle apparaît dans les réglages audio du système. |

### Autres distributions

Installe toi-même `wine`, `pipewire-jack` et **wineasio** :

- Debian/Ubuntu : dépôt KXStudio ;
- Fedora : RPM Fusion ou COPR.

Ajoute-toi au groupe temps réel (`realtime` ou `audio`), puis lance :

```bash
./install.sh --skip-packages
```

### Fichiers installés

| Fichier | Rôle |
|---|---|
| `~/.local/bin/guitar-rig7` | lanceur (branchements, buffer, verrou) |
| `~/.config/guitar-rig7/ports.conf` | carte son choisie |
| `~/.config/pipewire/pipewire.conf.d/10-guitare.conf` | 48 kHz / buffer 128 |
| `~/.local/lib/wineasio/`, `~/.config/environment.d/wineasio.conf` | pilote WineASIO |
| `~/.local/share/applications/guitar-rig-7-linux.desktop` | entrée de menu |

Pour tout désinstaller, supprime ces fichiers (et `~/.wine` si tu ne t'en sers pas
pour autre chose).

### Licence

MIT, voir [LICENSE](LICENSE). Guitar Rig est un produit de Native Instruments et n'est pas couvert par cette licence.
