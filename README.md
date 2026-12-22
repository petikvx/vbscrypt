# vbscrypt

Utilitaire Win32 (GUI) pour **obfusquer** des scripts `.vbs`, en assembleur x86 (TASM 5).

Copyright © PetiK (2026)

## Prérequis

- [TASM 5](https://en.wikipedia.org/wiki/Turbo_Assembler) (`tasm32`, `tlink32`, `import32.lib`)
- Borland Resource Compiler (`brcc32`) pour `vbscrypt.rc`

## Compilation

Sous Windows, depuis ce dossier :

```bat
build.bat
```

Compilation manuelle :

```bat
brcc32 vbscrypt.rc
tasm32 /ml /m3 /z vbscrypt.asm
tlink32 /Tpe /aa /c /x vbscrypt.obj,,,import32.lib,,vbscrypt.res
```

## Techniques

Voir [OBFUSCATION.md](OBFUSCATION.md) pour le catalogue (v1 : suppression des lignes vides/`Rem` et encodage **Chr** + **Execute**).

Exemple : `samples/demo.vbs` → `samples/demo_obf.vbs`.

## Binaire

Un exécutable précompilé est disponible dans les [Releases](../../releases) GitHub (`vbscrypt.exe`).