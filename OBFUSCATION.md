# VBScrypt — Catalogue d'obfuscation VBScript

Ce document décrit les techniques envisagees pour obfusquer des scripts `.vbs` executes sous **Windows Script Host 5.x** (`cscript.exe` / `wscript.exe`). Les exemples s'inspirent de [`samples/demo.vbs`](samples/demo.vbs).

## Pipeline recommande

1. **B** — Nettoyage `Rem` / lignes vides (optionnel, reduit la taille).
2. **A** — Encodage `Chr` + `Execute` (optionnel, masque le source).

Ordre fixe dans l'outil v1 : B puis A.

## Tableau des techniques

| Id | Technique | Lisibilite | WSH 5.x | v1 GUI |
|----|-----------|------------|---------|--------|
| A | Chr + Execute | Tres faible | Oui | **Oui** |
| B | Supprimer Rem / lignes vides | Moyenne | Oui | **Oui** |
| C | Decoupage de chaines | Moyenne | Oui | Non |
| D | Constantes numeriques obfusquees | Moyenne | Oui | Non |
| E | Melange de casse des mots-cles | Faible (cosmetique) | Oui | Non |
| F | Renommage d'identifiants | Faible | Oui | Non |
| G | XOR + tableau + decode | Tres faible | Oui | Non |
| H | ExecuteGlobal / Eval indirection | Tres faible | Oui | Non |
| I | Padding / bruit mort | Variable | Oui | Non |

---

## A. Encodage Chr + Execute

**Principe :** le script entier devient une seule instruction `Execute` dont l'argument est une concatenation de `Chr(n)`.

**Avant :**

```vbscript
WScript.Echo "Hello"
```

**Apres (extrait) :**

```vbscript
Execute Chr(87)&Chr(83)&Chr(99)&Chr(114)&Chr(105)&Chr(112)&Chr(116)&Chr(46)&Chr(69)&Chr(99)&Chr(104)&Chr(111)&Chr(32)&Chr(34)&Chr(72)&Chr(101)&Chr(108)&Chr(108)&Chr(111)&Chr(34)
```

**Limites :** tres long pour les gros fichiers ; limite de taille de ligne / memoire WSH selon l'hote ; comportement identique si la chaine reconstruite est exacte.

**Statut :** implemente dans `vbscrypt.asm` (`EncodeChrExecute`).

---

## B. Nettoyage Rem et lignes vides

**Principe :** supprimer les lignes vides et les lignes dont le premier token (hors espaces) est `Rem`.

**Avant :**

```vbscript
Dim x

Rem commentaire a supprimer

x = 1
```

**Apres :**

```vbscript
Dim x
x = 1
```

**Limites v1 :** analyse **ligne par ligne** — un `Rem` apres du code sur la meme ligne n'est pas retire ; les commentaires `'` ne sont pas traites.

**Statut :** implemente dans `vbscrypt.asm` (`StripRemBlankLines`).

---

## C. Decoupage de chaines

**Principe :** remplacer un litteral par plusieurs morceaux concatenes.

**Avant :** `MsgBox "Bonjour le monde"`

**Apres :** `MsgBox "Bon" & "jour le " & "monde"`

**Limites :** necessite un parseur respectant les guillemets doubles (`""` echappe).

**Statut :** ulterieur.

---

## D. Constantes numeriques

**Principe :** remplacer les entiers par des expressions equivalentes.

**Avant :** `For i = 1 To 10`

**Apres :** `For i = &H1 To (5 + 5)`

**Limites :** parseur ou heuristiques pour ne pas casser les chaines.

**Statut :** ulterieur.

---

## E. Melange de casse

**Principe :** VBScript est insensible a la casse : `MsgBox` → `mSgBoX`.

**Avant :** `WScript.Echo "Test"`

**Apres :** `wScRiPt.Echo "Test"`

**Limites :** obfuscation legere ; certains outils normalisent la casse.

**Statut :** ulterieur.

---

## F. Renommage d'identifiants

**Principe :** remplacer noms de variables / fonctions par des identifiants courts (`a1`, `z9`).

**Limites :** analyse de portee (fonctions, `Dim`, parametres) — hors scope d'un simple filtre ligne par ligne.

**Statut :** ulterieur.

---

## G. XOR + tableau + decode

**Principe :** stocker le payload chiffre dans un tableau d'entiers, boucle de dechiffrement, puis `Execute`.

**Limites :** choix de cle, taille du stub decodeur.

**Statut :** ulterieur.

---

## H. ExecuteGlobal / Eval

**Principe :** variante de A avec indirection (`ExecuteGlobal` sur une chaine construite par etapes).

**Statut :** ulterieur (variante de A).

---

## I. Padding et bruit

**Principe :** variables inutiles, branches jamais prises, `If False Then ...`, pour noyer le code utile.

**Statut :** ulterieur.

---

## Verification

```bat
cscript //nologo samples\demo.vbs
cscript //nologo samples\demo_obf.vbs
```

Les deux executions doivent produire les memes messages (console + MsgBox).