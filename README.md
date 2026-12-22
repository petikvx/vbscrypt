# vbscrypt

Utilitaire **Win32** (interface graphique) pour **obfusquer** des scripts `.vbs`, écrit en assembleur x86 (**TASM 5**). Cible **Windows Script Host 5.x** (`cscript.exe` / `wscript.exe`).

Copyright © PetiK (2026)

## Fonctionnalités

- Choix du fichier source et de la destination (parcourir ou **glisser-déposer** un `.vbs`).
- Suggestion automatique de la sortie : `mon_script.vbs` → `mon_script_obf.vbs`.
- Plusieurs options d’obfuscation (au moins une doit être cochée).
- Messages d’état dans la fenêtre (erreurs I/O, taille, etc.).

## Utilisation

1. Compiler ou télécharger `vbscrypt.exe` (voir ci-dessous).
2. Lancer l’exécutable.
3. Indiquer le script source et le fichier de sortie.
4. Cocher les transformations souhaitées, puis **Obfusquer** (ou la touche Entrée par défaut).

## Options de l’interface

| Option | Effet |
|--------|--------|
| Supprimer Rem et lignes vides | Retire les lignes vides et les lignes dont le premier token (hors espaces) est `Rem`. |
| Casse aléatoire (Random Case) | Mélange majuscules/minuscules des lettres ASCII dans tout le script. |
| Chiffrement XOR + Hex + Execute | XOR multi-octets (clé 8 octets aléatoire), payload en hex, stub VBScript de déchiffrement + `Execute`. |
| Inversion StrReverse + Execute | Entoure le script inversé dans `Execute StrReverse("...")` (guillemets et fins de ligne échappés). |
| Encodage Base64 + Execute | Encode en Base64 avec stub de décodage en pur VBScript + `Execute`. |
| Encodage Chr + Execute | Remplace le script par `Execute Chr(n)&Chr(n)&...` (option cochée par défaut à l’ouverture). |

### Ordre de traitement

1. Lecture du fichier ; suppression éventuelle d’un **BOM UTF-8** en tête.
2. **Supprimer Rem et lignes vides** (si coché).
3. **Casse aléatoire** (si coché).
4. **Un seul** encodage « Execute » parmi XOR, StrReverse, Base64 et Chr : la priorité est **XOR → StrReverse → Base64 → Chr** (première case cochée dans cet ordre). Les encodages ne s’enchaînent pas entre eux.
5. Si seuls nettoyage et/ou casse sont cochés, le résultat est écrit tel quel (sans stub `Execute`).

Limites internes : script source **128 Ko** maximum ; la sortie Chr peut atteindre environ **1,5 Mo** (sinon message d’erreur).

Détails, limites par technique et idées futures : [OBFUSCATION.md](OBFUSCATION.md).

## Vérification

Exemple fourni : `samples/demo.vbs` et `samples/demo_obf.vbs` (obfuscation **Chr** typique).

Sous Windows, les deux devraient se comporter pareil :

```bat
cscript //nologo samples\demo.vbs
cscript //nologo samples\demo_obf.vbs
```

Référence Python (nettoyage Rem / lignes vides et Chr, hors Windows) : `scripts/verify_transforms.py`.

## Prérequis (compilation)

- [TASM 5](https://en.wikipedia.org/wiki/Turbo_Assembler) (`tasm32`, `tlink32`, `import32.lib`)
- Borland Resource Compiler (`brcc32`) pour `vbscrypt.rc`

## Compilation

Depuis ce dossier, sous Windows :

```bat
build.bat
```

Compilation manuelle :

```bat
brcc32 -r vbscrypt.rc
tasm32 /ml /m3 /z vbscrypt.asm
tlink32 /Tpe /aa /c /x vbscrypt.obj,,,import32.lib,,vbscrypt.res
```

## Binaire

Un exécutable précompilé est disponible dans les [Releases](../../releases) GitHub (`vbscrypt.exe`).