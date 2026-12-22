# VBScrypt

Utilitaire **Win32** (interface graphique) pour **obfusquer** des scripts `.vbs`, écrit en assembleur x86 avec [TASM 5](https://en.wikipedia.org/wiki/Turbo_Assembler). Les transformations ciblent **Windows Script Host 5.x** (`cscript.exe` / `wscript.exe`).

Copyright © PetiK (2026)

## Fonctionnalités

L’application propose six options (au moins une doit être cochée) :

| Option | Effet |
|--------|--------|
| Supprimer Rem et lignes vides | Retire les lignes vides et les lignes dont le premier token (hors espaces) est `Rem` ou `'` (commentaire en début de ligne). |
| Casse aléatoire (Random Case) | Mélange majuscules/minuscules des lettres ASCII du script (VBScript reste insensible à la casse). |
| Chiffrement XOR + Hex + Execute | Stub VBScript qui déchiffre (clé 8 octets, dérivée au hasard) puis `Execute`. |
| Inversion StrReverse + Execute | Encapsule le script dans `Execute StrReverse("...")`. |
| Encodage Base64 + Execute | Stub de décodage Base64 intégré puis `Execute`. |
| Encodage Chr + Execute | Remplace le script par une concaténation `Chr(n)&…` exécutée via `Execute`. |

**Ordre d’application :** nettoyage → casse aléatoire (si cochée) → **une seule** couche d’encodage, selon la priorité **XOR → StrReverse → Base64 → Chr** si plusieurs cases d’encodage sont cochées. Sans encodage, la sortie reprend le script après nettoyage et/ou random case.

**Interface :** sélection des fichiers source et destination, bouton **Obfusquer**, ou **glisser-déposer** d’un `.vbs` sur la fenêtre (le chemin de sortie par défaut ajoute le suffixe `_obf`).

**Limites :** taille maximale du fichier source **128 Kio** ; retrait d’un éventuel BOM UTF-8 en tête de fichier.

## Prérequis

- TASM 5 (`tasm32`, `tlink32`, `import32.lib`)
- Borland Resource Compiler (`brcc32`) pour `vbscrypt.rc`

## Compilation

Sous Windows, depuis ce dossier :

```bat
build.bat
```

Par défaut, `build.bat` cherche TASM dans `C:\TASM` et ajoute `C:\TASM\BIN` au `PATH` si besoin.

Compilation manuelle :

```bat
brcc32 vbscrypt.rc
tasm32 /ml /m3 /z vbscrypt.asm
tlink32 /Tpe /aa /c /x vbscrypt.obj,,,import32.lib,,vbscrypt.res
```

Après un rebuild, si l’icône de `vbscrypt.exe` ne se met pas à jour dans l’Explorateur, vous pouvez lancer [`clear_icon_cache.bat`](clear_icon_cache.bat).

## Utilisation

1. Lancez `vbscrypt.exe`.
2. Indiquez le `.vbs` source et le fichier de sortie (ou déposez un fichier sur la fenêtre).
3. Cochez les transformations souhaitées, puis **Obfusquer**.

**Exemple fourni :** [`samples/demo.vbs`](samples/demo.vbs) — une sortie type nettoyage + Chr est dans [`samples/demo_obf.vbs`](samples/demo_obf.vbs).

Vérification sous Windows :

```bat
cscript //nologo samples\demo.vbs
cscript //nologo samples\demo_obf.vbs
```

Les deux exécutions doivent se comporter de la même façon (messages console et `MsgBox`).

## Documentation des techniques

Le catalogue détaillé (principes, limites, idées futures) est dans [OBFUSCATION.md](OBFUSCATION.md). Les techniques marquées « v1 GUI » dans ce document correspondent à l’outil actuel ; certaines entrées « ultérieur » y sont déjà partiellement couvertes par la GUI (casse aléatoire, XOR, etc.).

## Développement hors Windows

[`scripts/verify_transforms.py`](scripts/verify_transforms.py) reproduit en Python le nettoyage Rem/lignes vides et l’encodage Chr + Execute pour régénérer un `demo_obf.vbs` de référence sans exécuter l’assembleur :

```bash
python3 scripts/verify_transforms.py
```

## Binaire

Un exécutable précompilé est disponible dans les [Releases](../../releases) GitHub (`vbscrypt.exe`).

## Arborescence

| Élément | Rôle |
|---------|------|
| `vbscrypt.asm` | Application Win32 (logique d’obfuscation) |
| `vbscrypt.rc` / `vbscrypt.ico` | Ressources et icône |
| `build.bat` | Chaîne de build TASM |
| `samples/` | Script de démonstration et exemple obfusqué |
| `scripts/` | Outils de validation hors Windows |