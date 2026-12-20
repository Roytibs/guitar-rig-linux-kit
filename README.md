# Guitar Rig 7 sous Linux — kit d'installation

Prépare un PC Linux pour faire tourner **Guitar Rig 7** (version Windows) avec
Wine, WineASIO et PipeWire, avec une latence basse et **sans qpwgraph**.

> Guitar Rig n'est **pas** inclus. Installe-le avec l'installateur officiel
> Native Instruments (licence valide), ou utilise **Guitar Rig 7 Player**, qui est gratuit.

Testé sur CachyOS / Arch avec une Behringer UMC204HD. Les autres distributions
marchent aussi, mais il faut installer les paquets à la main (voir plus bas).

---

## Installation (3 étapes)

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

## ⚠ Choisir la carte son : c'est le lanceur qui le fait, pas WineASIO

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

### Dans Guitar Rig (au premier lancement)

*File › Audio and MIDI Settings › Audio*

- **Driver** : `ASIO` — **Device** : `WineASIO Driver`
- **Routing › Inputs** : prends l'Input qui correspond à la prise de ta guitare
  (guitare branchée sur la prise 2 de la carte → `Input 2`).

---

## Utilisation au quotidien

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

## Dépannage

| Symptôme | Cause / solution |
|---|---|
| Pas de son | Guitar Rig a été lancé autrement que par le menu → `guitar-rig7 --link`. Ou la carte a changé → `guitar-rig7 --config`. |
| « Une instance est déjà lancée » alors que non | Verrou laissé par un plantage. Le lanceur le supprime tout seul : relance depuis le menu. |
| Presets perso absents du navigateur | Même verrou. Ferme Guitar Rig puis relance depuis le menu. |
| Craquements | Buffer trop petit : monte *Preferred buffersize* (128 → 256) dans `wineasio-settings`. |
| La latence ne change pas | La valeur est lue au lancement : ferme et relance Guitar Rig. |
| Carte son absente de la liste | Branche-la avant de lancer `guitar-rig7 --config`, et vérifie qu'elle apparaît dans les réglages audio du système. |

## Autres distributions

Installe toi-même `wine`, `pipewire-jack` et **wineasio** :

- Debian/Ubuntu : dépôt KXStudio ;
- Fedora : RPM Fusion ou COPR.

Ajoute-toi au groupe temps réel (`realtime` ou `audio`), puis lance :

```bash
./install.sh --skip-packages
```

## Fichiers installés

| Fichier | Rôle |
|---|---|
| `~/.local/bin/guitar-rig7` | lanceur (branchements, buffer, verrou) |
| `~/.config/guitar-rig7/ports.conf` | carte son choisie |
| `~/.config/pipewire/pipewire.conf.d/10-guitare.conf` | 48 kHz / buffer 128 |
| `~/.local/lib/wineasio/`, `~/.config/environment.d/wineasio.conf` | pilote WineASIO |
| `~/.local/share/applications/guitar-rig-7-linux.desktop` | entrée de menu |

Pour tout désinstaller, supprime ces fichiers (et `~/.wine` si tu ne t'en sers pas
pour autre chose).

## Licence

MIT, voir [LICENSE](LICENSE). Guitar Rig est un produit de Native Instruments et n'est pas couvert par cette licence.
