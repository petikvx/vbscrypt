' =============================================================================
' demo.vbs - Script VBScript de reference pour VBScrypt (pedagogique)
' Executer : cscript //nologo demo.vbs
' =============================================================================
Option Explicit

Const APP_TITLE = "VBScrypt Demo"
Const APP_VERSION = "1.0"

Dim total, message, i

Rem --- Ceci est un commentaire sur sa propre ligne (cible du nettoyage) ---

WScript.Echo "Demarrage de " & APP_TITLE & " v" & APP_VERSION

total = ComputeSum(5)
message = FormatResult(total, "Resultat")

If total > 10 Then
    message = message & " (eleve)"
Else
    message = message & " (modere)"
End If

For i = 1 To 3
    WScript.Echo "Boucle #" & CStr(i)
Next

Select Case total Mod 3
    Case 0
        WScript.Echo "Cas A : multiple de 3"
    Case 1
        WScript.Echo "Cas B : reste 1"
    Case Else
        WScript.Echo "Cas C : reste 2"
End Select

MsgBox message & vbCrLf & "Accent : obfuscation et pedagogie.", vbInformation, APP_TITLE

WScript.Echo "Fin du script."

Function ComputeSum(n)
    Dim k, s
    s = 0
    For k = 1 To n
        s = s + k
    Next
    ComputeSum = s
End Function

Function FormatResult(value, label)
    FormatResult = label & " = " & CStr(value)
End Function