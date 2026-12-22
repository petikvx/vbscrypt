; =============================================================================
; vbscrypt.asm - Obfuscateur VBScript Win32 GUI
; Copyright : PetiK (c) 2026
;
; Description :
;   Application Win32 (TASM 5) permettant de nettoyer et d'obfusquer des
;   scripts VBScript (.vbs) via une interface graphique :
;     1. Suppression des commentaires (Rem et ') et des lignes vides
;     2. Casse aleatoire (Random Case) sur les lettres ASCII
;     3. Chiffrement XOR multi-octets (cle 8 octets) + Hex + Execute
;     4. Inversion de chaine (StrReverse) + Execute
;     5. Encodage Base64 + Execute
;     6. Encodage Chr() + Execute
;   Supporte egalement le glisser-deposer (Drag & Drop) d'un fichier .vbs.
;
; Compilation (TASM 5) :
;   brc32 -r vbscrypt.rc
;   tasm32 /ml /m3 /z vbscrypt.asm
;   tlink32 /Tpe /aa /c /x vbscrypt.obj,,,import32.lib,,vbscrypt.res
; =============================================================================

.386
.model flat, stdcall
locals @@

MAX_SCRIPT_SIZE     equ 131072
MAX_OUT_SIZE        equ 1572864

NULL                equ 0
SW_SHOWNORMAL       equ 1
CW_USEDEFAULT       equ 80000000h

CS_HREDRAW          equ 0002h
CS_VREDRAW          equ 0001h

COLOR_BTNFACE       equ 15
IDC_ARROW           equ 32512
DEFAULT_GUI_FONT    equ 17

WS_OVERLAPPED       equ 00000000h
WS_CAPTION          equ 00C00000h
WS_SYSMENU          equ 00080000h
WS_MINIMIZEBOX      equ 00020000h
WS_VISIBLE          equ 10000000h
WS_CHILD            equ 40000000h
WS_TABSTOP          equ 00010000h
WS_BORDER           equ 00800000h

WS_EX_CLIENTEDGE    equ 00000200h
WS_EX_ACCEPTFILES   equ 00000010h

ES_AUTOHSCROLL      equ 0080h
ES_LEFT             equ 0000h
BS_PUSHBUTTON       equ 0000h
BS_DEFPUSHBUTTON    equ 0001h
BS_AUTOCHECKBOX     equ 0003h
BM_GETCHECK         equ 00F0h
BM_SETCHECK         equ 00F1h
BST_CHECKED         equ 1
SS_LEFT             equ 0000h
SS_RIGHT            equ 0002h

WM_CREATE           equ 0001h
WM_DESTROY          equ 0002h
WM_CLOSE            equ 0010h
WM_QUIT             equ 0012h
WM_SETFONT          equ 0030h
WM_COMMAND          equ 0111h
WM_CTLCOLORBTN      equ 0135h
WM_CTLCOLORSTATIC   equ 0138h
WM_DROPFILES        equ 0233h

PM_REMOVE           equ 1

EM_SETLIMITTEXT     equ 00C5h

GENERIC_READ        equ 80000000h
GENERIC_WRITE       equ 40000000h
FILE_SHARE_READ     equ 00000001h
CREATE_ALWAYS       equ 2
OPEN_EXISTING       equ 3
FILE_ATTRIBUTE_NORMAL equ 00000080h
INVALID_HANDLE_VALUE equ -1

OFN_FILEMUSTEXIST   equ 00001000h
OFN_PATHMUSTEXIST   equ 00000800h
OFN_OVERWRITEPROMPT equ 00000002h
SHGFI_ICON          equ 00000100h
SHGFI_USEFILEATTRIBUTES equ 00000010h

ID_EDIT_SRC         equ 101
ID_BTN_BROWSE_SRC   equ 102
ID_EDIT_DST         equ 103
ID_BTN_BROWSE_DST   equ 104
ID_CHK_STRIP        equ 105
ID_CHK_CHR          equ 106
ID_CHK_CASE         equ 107
ID_CHK_XOR          equ 108
ID_CHK_REV          equ 109
ID_CHK_B64          equ 110
ID_BTN_OBFUSC       equ 201
ID_BTN_QUIT         equ 202
ID_LABEL_STATUS     equ 301

extrn GetModuleHandleA:PROC
extrn ExitProcess:PROC
extrn RegisterClassA:PROC
extrn CreateWindowExA:PROC
extrn ShowWindow:PROC
extrn UpdateWindow:PROC
extrn GetMessageA:PROC
extrn PeekMessageA:PROC
extrn IsDialogMessageA:PROC
extrn TranslateMessage:PROC
extrn DispatchMessageA:PROC
extrn DefWindowProcA:PROC
extrn PostQuitMessage:PROC
extrn DestroyWindow:PROC
extrn LoadCursorA:PROC
extrn LoadIconA:PROC
extrn SHGetFileInfoA:PROC
extrn SendMessageA:PROC
extrn GetWindowTextA:PROC
extrn SetWindowTextA:PROC
extrn SetFocus:PROC
extrn EnableWindow:PROC
extrn InvalidateRect:PROC
extrn GetStockObject:PROC
extrn GetSysColor:PROC
extrn GetSysColorBrush:PROC
extrn SetBkColor:PROC
extrn CreateFileA:PROC
extrn ReadFile:PROC
extrn WriteFile:PROC
extrn CloseHandle:PROC
extrn GetOpenFileNameA:PROC
extrn GetSaveFileNameA:PROC
extrn GetFileSize:PROC
extrn lstrcmpiA:PROC
extrn GetTickCount:PROC
extrn DragQueryFileA:PROC
extrn DragFinish:PROC

WNDCLASSA struc
    wc_style         dd ?
    wc_lpfnWndProc   dd ?
    wc_cbClsExtra    dd ?
    wc_cbWndExtra    dd ?
    wc_hInstance     dd ?
    wc_hIcon         dd ?
    wc_hCursor       dd ?
    wc_hbrBackground dd ?
    wc_lpszMenuName  dd ?
    wc_lpszClassName dd ?
WNDCLASSA ends

MSG struc
    msg_hwnd         dd ?
    msg_message      dd ?
    msg_wParam       dd ?
    msg_lParam       dd ?
    msg_time         dd ?
    msg_pt_x         dd ?
    msg_pt_y         dd ?
MSG ends

OPENFILENAMEA struc
    ofn_lStructSize       dd ?
    ofn_hwndOwner         dd ?
    ofn_hInstance         dd ?
    ofn_lpstrFilter       dd ?
    ofn_lpstrCustomFilter dd ?
    ofn_nMaxCustFilter    dd ?
    ofn_nFilterIndex      dd ?
    ofn_lpstrFile         dd ?
    ofn_nMaxFile          dd ?
    ofn_lpstrFileTitle    dd ?
    ofn_nMaxFileTitle     dd ?
    ofn_lpstrInitialDir   dd ?
    ofn_lpstrTitle        dd ?
    ofn_Flags             dd ?
    ofn_nFileOffset       dw ?
    ofn_nFileExtension    dw ?
    ofn_lpstrDefExt       dd ?
    ofn_lCustData         dd ?
    ofn_lpfnHook          dd ?
    ofn_lpTemplateName    dd ?
OPENFILENAMEA ends

SHFILEINFOA struc
    sfi_hIcon         dd ?
    sfi_iIcon         dd ?
    sfi_dwAttributes  dd ?
    sfi_szDisplayName db 260 dup (?)
    sfi_szTypeName    db 80 dup (?)
SHFILEINFOA ends

.data
szClassName     db "VBScryptClass", 0
szWindowTitle   db "VBScrypt - Obfuscateur VBS (TASM 5)", 0

szStaticClass   db "STATIC", 0
szEditClass     db "EDIT", 0
szButtonClass   db "BUTTON", 0

szLblSrc        db "Fichier source (.vbs) :", 0
szLblDst        db "Fichier destination :", 0
szBtnBrowse     db "...", 0
szBtnObfusc     db "Obfusquer", 0
szBtnQuit       db "Quitter", 0
szChkStrip      db "Supprimer Rem et lignes vides", 0
szChkChr        db "Encodage Chr + Execute", 0
szChkCase       db "Casse aleatoire (Random Case)", 0
szChkXor        db "Chiffrement XOR + Hex + Execute", 0
szChkRev        db "Inversion StrReverse + Execute", 0
szChkB64        db "Encodage Base64 + Execute", 0
szEmpty         db 0
szSuffixObf     db "_obf", 0
szDefExtVbs     db "vbs", 0
szVbsExt        db ".vbs", 0

szFilter        db "Scripts VBScript (*.vbs)", 0, "*.vbs", 0, "Tous les fichiers (*.*)", 0, "*.*", 0, 0
szTitleOpen     db "Choisir le script source", 0
szTitleSave     db "Choisir le script obfusque", 0

szStatusReady   db "Selectionnez un fichier et cochez au moins une option.", 0
szStatusWorking db "Traitement en cours...", 0
szStatusOk      db "Succes : fichier obfusque cree.", 0
szStatusNoSrc   db "Erreur : fichier source manquant.", 0
szStatusNoDst   db "Erreur : fichier destination manquant.", 0
szStatusNoOpt   db "Erreur : cochez au moins une option d'obfuscation.", 0
szStatusOpenErr db "Erreur : impossible d'ouvrir le fichier source.", 0
szStatusSaveErr db "Erreur : impossible de creer le fichier destination.", 0
szStatusIoErr   db "Erreur : echec de lecture ou d'ecriture.", 0
szStatusSame    db "Erreur : source et destination identiques.", 0
szStatusTooBig  db "Erreur : script trop volumineux (max 128 Ko).", 0
szStatusOutBig  db "Erreur : sortie Chr depasse le buffer.", 0
szCopyright     db "PetiK (c) 2026", 0

szExecPfx       db "Execute ", 0
szChrOpen       db "Chr(", 0
szChrClose      db ")", 0
szAmp           db "&", 0
szXorPfx1       db "k=", 34, 0
szXorPfx2       db 34, ":s=", 34, 0
szXorSfx        db 34, ":For i=1 To Len(s) Step 2:r=r&Chr(CInt(", 34, "&H", 34, "&Mid(s,i,2)) Xor CInt(", 34, "&H", 34, "&Mid(k,((i-1) Mod 16)+1,2))):Next:Execute r", 13, 10, 0
szRevPfx        db "Execute StrReverse(", 34, 0
szRevSfx        db 34, ")", 13, 10, 0
szRevCr         db 34, "&Chr(13)&", 34, 0
szRevLf         db 34, "&Chr(10)&", 34, 0
szB64Pfx        db "s=", 34, 0
szB64Sfx        db 34, ":t=", 34, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 34, ":For i=1 To Len(s) Step 4:n=0:For j=0 To 3:c=Mid(s,i+j,1):If c<>", 34, "=", 34, " Then n=n*64+InStr(t,c)-1 Else n=n*64", 13, 10, "Next:r=r&Chr((n\65536) And 255):If Mid(s,i+2,1)<>", 34, "=", 34, " Then r=r&Chr((n\256) And 255)", 13, 10, "If Mid(s,i+3,1)<>", 34, "=", 34, " Then r=r&Chr(n And 255)", 13, 10, "Next:Execute r", 13, 10, 0
szB64Table      db "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 0
szHexDigits     db "0123456789ABCDEF", 0

.data?
hInstance       dd ?
hWndMain        dd ?
hFont           dd ?
hEditSrc        dd ?
hEditDst        dd ?
hChkStrip       dd ?
hChkChr         dd ?
hChkCase        dd ?
hChkXor         dd ?
hChkRev         dd ?
hChkB64         dd ?
hLblStatus      dd ?
xorKey          db 8 dup (?)

wc              WNDCLASSA <>
msg             MSG <>
ofn             OPENFILENAMEA <>
sfi             SHFILEINFOA <>

szSrcPath       db 260 dup (?)
szDstPath       db 260 dup (?)

hFileIn         dd ?
hFileOut        dd ?
dwBytesRead     dd ?
dwBytesWritten  dd ?
dwScriptLen     dd ?
dwOutLen        dd ?
dwPumpCounter   dd ?

scriptBuf       db MAX_SCRIPT_SIZE dup (?)
workBuf         db MAX_SCRIPT_SIZE dup (?)
outBuf          db MAX_OUT_SIZE dup (?)

.code

; =============================================================================
; Point d'entree principal : initialisation de la fenetre et boucle de messages
; =============================================================================
start:
    push NULL
    call GetModuleHandleA
    mov  hInstance, eax

    mov  wc.wc_style, CS_HREDRAW or CS_VREDRAW
    mov  wc.wc_lpfnWndProc, offset WndProc
    mov  wc.wc_cbClsExtra, 0
    mov  wc.wc_cbWndExtra, 0
    mov  eax, hInstance
    mov  wc.wc_hInstance, eax

    push 1
    push hInstance
    call LoadIconA
    mov  wc.wc_hIcon, eax

    push IDC_ARROW
    push NULL
    call LoadCursorA
    mov  wc.wc_hCursor, eax

    mov  wc.wc_hbrBackground, COLOR_BTNFACE + 1
    mov  wc.wc_lpszMenuName, NULL
    mov  wc.wc_lpszClassName, offset szClassName

    push offset wc
    call RegisterClassA
    test eax, eax
    jz   @@exit_err

    push NULL
    push hInstance
    push NULL
    push NULL
    push 348
    push 480
    push CW_USEDEFAULT
    push CW_USEDEFAULT
    push WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_MINIMIZEBOX or WS_VISIBLE
    push offset szWindowTitle
    push offset szClassName
    push WS_EX_ACCEPTFILES
    call CreateWindowExA
    test eax, eax
    jz   @@exit_err
    mov  hWndMain, eax

    push SW_SHOWNORMAL
    push hWndMain
    call ShowWindow

    push hWndMain
    call UpdateWindow

@@msg_loop:
    push 0
    push 0
    push NULL
    push offset msg
    call GetMessageA
    test eax, eax
    jz   @@exit_ok
    cmp  eax, -1
    je   @@exit_err

    push offset msg
    push hWndMain
    call IsDialogMessageA
    test eax, eax
    jnz  @@msg_loop

    push offset msg
    call TranslateMessage

    push offset msg
    call DispatchMessageA
    jmp  @@msg_loop

@@exit_ok:
    push msg.msg_wParam
    call ExitProcess

@@exit_err:
    push 1
    call ExitProcess

; -----------------------------------------------------------------------------
; SetCtrlFont : applique la police GUI par defaut (hFont) a un controle
; -----------------------------------------------------------------------------
SetCtrlFont proc hwndCtrl:DWORD
    push 1
    push hFont
    push WM_SETFONT
    push hwndCtrl
    call SendMessageA
    ret
SetCtrlFont endp

; -----------------------------------------------------------------------------
; PumpMessages : garde l'interface reactive pendant un traitement long
; -----------------------------------------------------------------------------
PumpMessages proc uses eax ebx ecx edx
@@pm_loop:
    push PM_REMOVE
    push 0
    push 0
    push NULL
    push offset msg
    call PeekMessageA
    test eax, eax
    jz   @@pm_done

    cmp  msg.msg_message, WM_QUIT
    jne  @@pm_dispatch
    push msg.msg_wParam
    call PostQuitMessage
    jmp  @@pm_done

@@pm_dispatch:
    push offset msg
    call TranslateMessage
    push offset msg
    call DispatchMessageA
    jmp  @@pm_loop

@@pm_done:
    ret
PumpMessages endp

; -----------------------------------------------------------------------------
; CopyZ : copie la chaine ESI vers EDI (avec terminateur)
; -----------------------------------------------------------------------------
CopyZ proc uses esi edi
@@loop:
    lodsb
    stosb
    test al, al
    jnz  @@loop
    ret
CopyZ endp

; -----------------------------------------------------------------------------
; IsVbsExt : ESI -> extension apres le point, AL=1 si .vbs insensible a la casse
; -----------------------------------------------------------------------------
IsVbsExt proc uses ebx ecx
    mov  al, [esi]
    or   al, 20h
    cmp  al, 'v'
    jne  @@no
    mov  al, [esi+1]
    or   al, 20h
    cmp  al, 'b'
    jne  @@no
    mov  al, [esi+2]
    or   al, 20h
    cmp  al, 's'
    jne  @@no
    mov  al, [esi+3]
    test al, al
    jz   @@yes
@@no:
    xor  al, al
    ret
@@yes:
    mov  al, 1
    ret
IsVbsExt endp

; -----------------------------------------------------------------------------
; SuggestDstPath : <source>.vbs -> <source>_obf.vbs
; -----------------------------------------------------------------------------
SuggestDstPath proc uses eax ebx ecx esi edi
    mov  esi, offset szSrcPath
    xor  ebx, ebx                    ; index du dernier '.' ou -1
    mov  eax, -1
@@find_dot:
    mov  cl, [esi + ebx]
    test cl, cl
    jz   @@got
    cmp  cl, '.'
    jne  @@next_i
    mov  eax, ebx
@@next_i:
    inc  ebx
    jmp  @@find_dot

@@got:
    cmp  eax, -1
    je   @@copy_plain
    mov  edx, eax
    mov  esi, offset szSrcPath
    add  esi, edx
    inc  esi
    call IsVbsExt
    test al, al
    jz   @@copy_plain

    mov  ecx, edx
    mov  esi, offset szSrcPath
    mov  edi, offset szDstPath
@@cp_prefix:
    mov  al, [esi]
    mov  [edi], al
    inc  esi
    inc  edi
    loop @@cp_prefix

    mov  esi, offset szSuffixObf
@@cp_obf:
    mov  al, [esi]
    mov  [edi], al
    inc  esi
    inc  edi
    test al, al
    jnz  @@cp_obf
    dec  edi

    mov  esi, offset szSrcPath
    add  esi, edx
@@cp_suffix:
    mov  al, [esi]
    mov  [edi], al
    inc  esi
    inc  edi
    test al, al
    jnz  @@cp_suffix
    jmp  @@set_dst

@@copy_plain:
    mov  esi, offset szSrcPath
    mov  edi, offset szDstPath
    call CopyZ

@@set_dst:
    push offset szDstPath
    push hEditDst
    call SetWindowTextA
    ret
SuggestDstPath endp

; -----------------------------------------------------------------------------
; IsLineSkippable : EBX=debut ligne, EDX=longueur -> EAX=1 si ignorer
; -----------------------------------------------------------------------------
IsLineSkippable proc uses ebx ecx edx esi
    mov  esi, ebx
    mov  ecx, edx
@@skip_ws:
    test ecx, ecx
    jz   @@skip_yes
    mov  al, [esi]
    cmp  al, ' '
    je   @@ws
    cmp  al, 9
    je   @@ws
    jmp  @@check_rem
@@ws:
    inc  esi
    dec  ecx
    jmp  @@skip_ws

@@check_rem:
    test ecx, ecx
    jz   @@skip_yes
    cmp  byte ptr [esi], 39
    je   @@skip_yes
    cmp  ecx, 3
    jb   @@skip_no
    mov  al, [esi]
    or   al, 20h
    cmp  al, 'r'
    jne  @@skip_no
    mov  al, [esi+1]
    or   al, 20h
    cmp  al, 'e'
    jne  @@skip_no
    mov  al, [esi+2]
    or   al, 20h
    cmp  al, 'm'
    jne  @@skip_no
    cmp  ecx, 3
    je   @@skip_yes
    mov  al, [esi+3]
    cmp  al, ' '
    je   @@skip_yes
    cmp  al, 9
    je   @@skip_yes
@@skip_no:
    xor  eax, eax
    ret
@@skip_yes:
    mov  eax, 1
    ret
IsLineSkippable endp

; -----------------------------------------------------------------------------
; StripRemBlankLines : scriptBuf/dwScriptLen -> workBuf, eax=nouvelle longueur
; -----------------------------------------------------------------------------
StripRemBlankLines proc uses ebx ecx edx esi edi
    mov  esi, offset scriptBuf
    mov  edi, offset workBuf
    mov  ecx, dwScriptLen
    test ecx, ecx
    jz   @@done

@@next_line:
    mov  ebx, esi
@@scan:
    test ecx, ecx
    jz   @@eol_eof
    mov  al, [esi]
    cmp  al, 0Dh
    je   @@eol_cr
    cmp  al, 0Ah
    je   @@eol_lf_only
    inc  esi
    dec  ecx
    jmp  @@scan

@@eol_cr:
    inc  esi
    dec  ecx
    test ecx, ecx
    jz   @@have_line
    cmp  byte ptr [esi], 0Ah
    jne  @@have_line
    inc  esi
    dec  ecx
    jmp  @@have_line

@@eol_lf_only:
    inc  esi
    dec  ecx
    jmp  @@have_line

@@eol_eof:
@@have_line:
    mov  edx, esi
    sub  edx, ebx
    push ecx
    call IsLineSkippable
    pop  ecx
    test eax, eax
    jnz  @@after_line
@@cpy_line:
    mov  edx, esi
    sub  edx, ebx
@@cpy_byte:
    test edx, edx
    jz   @@after_line
    mov  al, [ebx]
    mov  [edi], al
    inc  ebx
    inc  edi
    dec  edx
    jmp  @@cpy_byte

@@after_line:
    call PumpMessages
    test ecx, ecx
    jnz  @@next_line

@@done:
    sub  edi, offset workBuf
    mov  eax, edi
    ret
StripRemBlankLines endp

; -----------------------------------------------------------------------------
; AppendStr : ESI=source Z, EDI=cursor -> EDI avance
; -----------------------------------------------------------------------------
AppendStr proc
@@as_loop:
    mov  al, [esi]
    mov  [edi], al
    inc  esi
    inc  edi
    test al, al
    jnz  @@as_loop
    dec  edi
    ret
AppendStr endp

; -----------------------------------------------------------------------------
; AppendDecByte : AL=0..255, EDI=cursor -> EDI avance
; -----------------------------------------------------------------------------
AppendDecByte proc uses ebx ecx edx
    movzx eax, al
    mov  ebx, 10
    xor  ecx, ecx
@@push_digits:
    xor  edx, edx
    div  ebx
    push edx
    inc  ecx
    test eax, eax
    jnz  @@push_digits
@@pop_digits:
    pop  eax
    add  al, '0'
    mov  [edi], al
    inc  edi
    loop @@pop_digits
    ret
AppendDecByte endp

; -----------------------------------------------------------------------------
; EncodeChrExecute : scriptBuf/dwScriptLen -> outBuf, eax=dwOutLen ou 0 si erreur
; -----------------------------------------------------------------------------
EncodeChrExecute proc uses ebx ecx edx esi edi
    mov  eax, dwScriptLen
    test eax, eax
    jz   @@enc_empty
    imul eax, 12
    add  eax, 16
    cmp  eax, MAX_OUT_SIZE
    jb   @@enc_ok_size
    xor  eax, eax
    ret
@@enc_empty:
@@enc_ok_size:
    mov  edi, offset outBuf
    mov  esi, offset szExecPfx
    call AppendStr

    xor  ebx, ebx
    mov  ecx, dwScriptLen
    xor  edx, edx
    mov  dwPumpCounter, edx
@@enc_loop:
    test ecx, ecx
    jz   @@enc_finish

    mov  eax, edi
    sub  eax, offset outBuf
    add  eax, 16
    cmp  eax, MAX_OUT_SIZE
    jb   @@enc_room
    xor  eax, eax
    ret

@@enc_room:
    mov  al, [ebx + offset scriptBuf]
    push ebx ecx eax

    mov  esi, offset szChrOpen
    call AppendStr
    pop  eax
    call AppendDecByte
    mov  esi, offset szChrClose
    call AppendStr

    pop  ecx
    pop  ebx
    dec  ecx
    jz   @@enc_finish
    inc  ebx

    mov  esi, offset szAmp
    call AppendStr

    inc  dword ptr dwPumpCounter
    test dword ptr dwPumpCounter, 0000003Fh
    jnz  @@enc_loop
    call PumpMessages
    jmp  @@enc_loop

@@enc_finish:
    mov  byte ptr [edi], 0Dh
    inc  edi
    mov  byte ptr [edi], 0Ah
    inc  edi
    sub  edi, offset outBuf
    mov  eax, edi
    ret
EncodeChrExecute endp

; -----------------------------------------------------------------------------
; RandomCaseScript : modifie aleatoirement la casse des lettres dans scriptBuf
; -----------------------------------------------------------------------------
RandomCaseScript proc uses eax ebx ecx edx esi
    call GetTickCount
    or   eax, 1
    mov  edx, eax
    mov  ecx, dwScriptLen
    test ecx, ecx
    jz   @@rc_done
    mov  esi, offset scriptBuf
@@rc_loop:
    mov  al, [esi]
    cmp  al, 'A'
    jb   @@rc_next
    cmp  al, 'Z'
    jbe  @@rc_letter
    cmp  al, 'a'
    jb   @@rc_next
    cmp  al, 'z'
    ja   @@rc_next
@@rc_letter:
    imul edx, edx, 1103515245
    add  edx, 12345
    test edx, 00010000h
    jz   @@rc_lower
    and  al, 0DFh
    jmp  @@rc_store
@@rc_lower:
    or   al, 20h
@@rc_store:
    mov  [esi], al
@@rc_next:
    inc  esi
    dec  ecx
    jnz  @@rc_loop
@@rc_done:
    ret
RandomCaseScript endp

; -----------------------------------------------------------------------------
; EncodeXorHexExecute : scriptBuf/dwScriptLen -> outBuf, eax=dwOutLen ou 0
; -----------------------------------------------------------------------------
EncodeXorHexExecute proc uses ebx ecx edx esi edi
    mov  eax, dwScriptLen
    shl  eax, 1
    add  eax, 192
    cmp  eax, MAX_OUT_SIZE
    jb   @@xor_ok_size
    xor  eax, eax
    ret
@@xor_ok_size:
    call GetTickCount
    or   eax, 1
    mov  edx, eax
    xor  ecx, ecx
@@gen_key:
    imul edx, edx, 1103515245
    add  edx, 12345
    mov  eax, edx
    shr  eax, 16
    and  al, 0FFh
    jnz  @@key_nz
    mov  al, 5Ah
@@key_nz:
    mov  [ecx + offset xorKey], al
    inc  ecx
    cmp  ecx, 8
    jb   @@gen_key

    mov  edi, offset outBuf
    mov  esi, offset szXorPfx1
    call AppendStr

    xor  ecx, ecx
@@emit_key:
    mov  al, [ecx + offset xorKey]
    movzx edx, al
    shr  edx, 4
    mov  dl, [edx + offset szHexDigits]
    mov  [edi], dl
    inc  edi
    movzx edx, al
    and  edx, 0Fh
    mov  dl, [edx + offset szHexDigits]
    mov  [edi], dl
    inc  edi
    inc  ecx
    cmp  ecx, 8
    jb   @@emit_key

    mov  esi, offset szXorPfx2
    call AppendStr

    mov  esi, offset scriptBuf
    mov  ecx, dwScriptLen
    test ecx, ecx
    jz   @@xor_finish
    xor  ebx, ebx
@@xor_loop:
    mov  al, [esi]
    mov  dl, [ebx + offset xorKey]
    xor  al, dl
    movzx edx, al
    shr  edx, 4
    mov  dl, [edx + offset szHexDigits]
    mov  [edi], dl
    inc  edi
    movzx edx, al
    and  edx, 0Fh
    mov  dl, [edx + offset szHexDigits]
    mov  [edi], dl
    inc  edi
    inc  esi
    inc  ebx
    and  ebx, 7
    dec  ecx
    jnz  @@xor_loop

@@xor_finish:
    mov  esi, offset szXorSfx
    call AppendStr
    sub  edi, offset outBuf
    mov  eax, edi
    ret
EncodeXorHexExecute endp

; -----------------------------------------------------------------------------
; EncodeStrReverseExecute : scriptBuf/dwScriptLen -> outBuf, eax=dwOutLen ou 0
; -----------------------------------------------------------------------------
EncodeStrReverseExecute proc uses ebx ecx edx esi edi
    mov  edi, offset outBuf
    mov  esi, offset szRevPfx
    call AppendStr

    mov  ecx, dwScriptLen
    test ecx, ecx
    jz   @@rev_finish
    mov  ebx, offset scriptBuf
    add  ebx, ecx
    dec  ebx
@@rev_loop:
    mov  eax, edi
    sub  eax, offset outBuf
    add  eax, 32
    cmp  eax, MAX_OUT_SIZE
    jb   @@rev_room
    xor  eax, eax
    ret
@@rev_room:
    mov  al, [ebx]
    cmp  al, 34
    je   @@rev_quote
    cmp  al, 0Dh
    je   @@rev_cr
    cmp  al, 0Ah
    je   @@rev_lf
    mov  [edi], al
    inc  edi
    jmp  @@rev_next
@@rev_quote:
    mov  byte ptr [edi], 34
    mov  byte ptr [edi+1], 34
    add  edi, 2
    jmp  @@rev_next
@@rev_cr:
    mov  esi, offset szRevCr
    call AppendStr
    jmp  @@rev_next
@@rev_lf:
    mov  esi, offset szRevLf
    call AppendStr
@@rev_next:
    dec  ebx
    dec  ecx
    jnz  @@rev_loop

@@rev_finish:
    mov  esi, offset szRevSfx
    call AppendStr
    sub  edi, offset outBuf
    mov  eax, edi
    ret
EncodeStrReverseExecute endp

; -----------------------------------------------------------------------------
; EncodeBase64Execute : scriptBuf/dwScriptLen -> outBuf, eax=dwOutLen ou 0
; -----------------------------------------------------------------------------
EncodeBase64Execute proc uses ebx ecx edx esi edi
    mov  eax, dwScriptLen
    shl  eax, 1
    add  eax, 384
    cmp  eax, MAX_OUT_SIZE
    jb   @@b64_ok_size
    xor  eax, eax
    ret
@@b64_ok_size:
    mov  edi, offset outBuf
    mov  esi, offset szB64Pfx
    call AppendStr

    mov  esi, offset scriptBuf
    mov  ecx, dwScriptLen
@@b64_loop:
    cmp  ecx, 3
    jb   @@b64_tail
    movzx eax, byte ptr [esi]
    shl  eax, 16
    movzx edx, byte ptr [esi+1]
    shl  edx, 8
    or   eax, edx
    movzx edx, byte ptr [esi+2]
    or   eax, edx

    mov  ebx, eax
    shr  ebx, 18
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi], dl

    mov  ebx, eax
    shr  ebx, 12
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi+1], dl

    mov  ebx, eax
    shr  ebx, 6
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi+2], dl

    and  eax, 3Fh
    mov  dl, [eax + offset szB64Table]
    mov  [edi+3], dl

    add  edi, 4
    add  esi, 3
    sub  ecx, 3
    jmp  @@b64_loop

@@b64_tail:
    test ecx, ecx
    jz   @@b64_finish
    movzx eax, byte ptr [esi]
    shl  eax, 16
    cmp  ecx, 1
    je   @@b64_one
    movzx edx, byte ptr [esi+1]
    shl  edx, 8
    or   eax, edx

    mov  ebx, eax
    shr  ebx, 18
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi], dl

    mov  ebx, eax
    shr  ebx, 12
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi+1], dl

    mov  ebx, eax
    shr  ebx, 6
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi+2], dl
    mov  byte ptr [edi+3], '='
    add  edi, 4
    jmp  @@b64_finish

@@b64_one:
    mov  ebx, eax
    shr  ebx, 18
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi], dl

    mov  ebx, eax
    shr  ebx, 12
    and  ebx, 3Fh
    mov  dl, [ebx + offset szB64Table]
    mov  [edi+1], dl
    mov  byte ptr [edi+2], '='
    mov  byte ptr [edi+3], '='
    add  edi, 4

@@b64_finish:
    mov  esi, offset szB64Sfx
    call AppendStr
    sub  edi, offset outBuf
    mov  eax, edi
    ret
EncodeBase64Execute endp

; -----------------------------------------------------------------------------
; CopyWorkToScript : reprend workBuf dans scriptBuf, ECX=longueur
; -----------------------------------------------------------------------------
CopyWorkToScript proc uses esi edi
    mov  esi, offset workBuf
    mov  edi, offset scriptBuf
    mov  ecx, eax
    rep  movsb
    mov  dwScriptLen, eax
    ret
CopyWorkToScript endp

; -----------------------------------------------------------------------------
; DoBrowseSrc : ouvre la boite de dialogue "Ouvrir" et suggere le chemin dst
; -----------------------------------------------------------------------------
DoBrowseSrc proc
    push 260
    push offset szSrcPath
    push hEditSrc
    call GetWindowTextA

    mov  ofn.ofn_lStructSize, SIZE OPENFILENAMEA
    mov  eax, hWndMain
    mov  ofn.ofn_hwndOwner, eax
    mov  eax, hInstance
    mov  ofn.ofn_hInstance, eax
    mov  ofn.ofn_lpstrFilter, offset szFilter
    mov  ofn.ofn_lpstrCustomFilter, NULL
    mov  ofn.ofn_nMaxCustFilter, 0
    mov  ofn.ofn_nFilterIndex, 1
    mov  ofn.ofn_lpstrFile, offset szSrcPath
    mov  ofn.ofn_nMaxFile, 260
    mov  ofn.ofn_lpstrFileTitle, NULL
    mov  ofn.ofn_nMaxFileTitle, 0
    mov  ofn.ofn_lpstrInitialDir, NULL
    mov  ofn.ofn_lpstrTitle, offset szTitleOpen
    mov  ofn.ofn_Flags, OFN_FILEMUSTEXIST or OFN_PATHMUSTEXIST
    mov  ofn.ofn_lpstrDefExt, offset szDefExtVbs

    push offset ofn
    call GetOpenFileNameA
    test eax, eax
    jz   @@ret

    push offset szSrcPath
    push hEditSrc
    call SetWindowTextA
    call SuggestDstPath
@@ret:
    ret
DoBrowseSrc endp

; -----------------------------------------------------------------------------
; DoBrowseDst : ouvre la boite de dialogue "Enregistrer sous" pour la destination
; -----------------------------------------------------------------------------
DoBrowseDst proc
    push 260
    push offset szDstPath
    push hEditDst
    call GetWindowTextA

    mov  ofn.ofn_lStructSize, SIZE OPENFILENAMEA
    mov  eax, hWndMain
    mov  ofn.ofn_hwndOwner, eax
    mov  eax, hInstance
    mov  ofn.ofn_hInstance, eax
    mov  ofn.ofn_lpstrFilter, offset szFilter
    mov  ofn.ofn_lpstrCustomFilter, NULL
    mov  ofn.ofn_nMaxCustFilter, 0
    mov  ofn.ofn_nFilterIndex, 1
    mov  ofn.ofn_lpstrFile, offset szDstPath
    mov  ofn.ofn_nMaxFile, 260
    mov  ofn.ofn_lpstrFileTitle, NULL
    mov  ofn.ofn_nMaxFileTitle, 0
    mov  ofn.ofn_lpstrInitialDir, NULL
    mov  ofn.ofn_lpstrTitle, offset szTitleSave
    mov  ofn.ofn_Flags, OFN_PATHMUSTEXIST or OFN_OVERWRITEPROMPT
    mov  ofn.ofn_lpstrDefExt, offset szDefExtVbs

    push offset ofn
    call GetSaveFileNameA
    test eax, eax
    jz   @@ret

    push offset szDstPath
    push hEditDst
    call SetWindowTextA
@@ret:
    ret
DoBrowseDst endp

; -----------------------------------------------------------------------------
; DoObfuscate : orchestre la lecture, le nettoyage, l'obfuscation et l'ecriture
; -----------------------------------------------------------------------------
DoObfuscate proc uses ebx
    push 260
    push offset szSrcPath
    push hEditSrc
    call GetWindowTextA
    test eax, eax
    jnz  @@chk_dst
    push offset szStatusNoSrc
    jmp  @@stat

@@chk_dst:
    push 260
    push offset szDstPath
    push hEditDst
    call GetWindowTextA
    test eax, eax
    jnz  @@chk_same
    push offset szStatusNoDst
    jmp  @@stat

@@chk_same:
    push offset szDstPath
    push offset szSrcPath
    call lstrcmpiA
    test eax, eax
    jnz  @@chk_opt
    push offset szStatusSame
    jmp  @@stat

@@chk_opt:
    push 0
    push 0
    push BM_GETCHECK
    push hChkStrip
    call SendMessageA
    mov  ebx, eax

    push 0
    push 0
    push BM_GETCHECK
    push hChkChr
    call SendMessageA
    or   ebx, eax

    push 0
    push 0
    push BM_GETCHECK
    push hChkCase
    call SendMessageA
    or   ebx, eax

    push 0
    push 0
    push BM_GETCHECK
    push hChkXor
    call SendMessageA
    or   ebx, eax

    push 0
    push 0
    push BM_GETCHECK
    push hChkRev
    call SendMessageA
    or   ebx, eax

    push 0
    push 0
    push BM_GETCHECK
    push hChkB64
    call SendMessageA
    or   ebx, eax
    test ebx, ebx
    jnz  @@open
    push offset szStatusNoOpt
    jmp  @@stat

@@open:
    push offset szStatusWorking
    push hLblStatus
    call SetWindowTextA
    push hLblStatus
    call UpdateWindow

    push 0
    push hWndMain
    call EnableWindow

    push NULL
    push FILE_ATTRIBUTE_NORMAL
    push OPEN_EXISTING
    push NULL
    push FILE_SHARE_READ
    push GENERIC_READ
    push offset szSrcPath
    call CreateFileA
    cmp  eax, INVALID_HANDLE_VALUE
    jne  @@got_in
    push offset szStatusOpenErr
    jmp  @@stat

@@got_in:
    mov  hFileIn, eax

    push NULL
    push hFileIn
    call GetFileSize
    cmp  eax, INVALID_HANDLE_VALUE
    je   @@io_err_in
    cmp  eax, MAX_SCRIPT_SIZE
    ja   @@too_big
    mov  dwScriptLen, eax

    push NULL
    push offset dwBytesRead
    push dwScriptLen
    push offset scriptBuf
    push hFileIn
    call ReadFile
    test eax, eax
    jz   @@io_err_in

    mov  eax, dwBytesRead
    cmp  eax, dwScriptLen
    jne  @@io_err_in
    mov  dwScriptLen, eax

    push hFileIn
    call CloseHandle

    ; Supprimer un eventuel BOM UTF-8 (EF BB BF) en debut de script
    cmp  dwScriptLen, 3
    jb   @@no_bom
    cmp  byte ptr [scriptBuf], 0EFh
    jne  @@no_bom
    cmp  byte ptr [scriptBuf+1], 0BBh
    jne  @@no_bom
    cmp  byte ptr [scriptBuf+2], 0BFh
    jne  @@no_bom
    mov  ecx, dwScriptLen
    sub  ecx, 3
    mov  dwScriptLen, ecx
    jz   @@no_bom
    mov  esi, offset scriptBuf + 3
    mov  edi, offset scriptBuf
    rep  movsb
@@no_bom:

    call PumpMessages

    push 0
    push 0
    push BM_GETCHECK
    push hChkStrip
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@maybe_case

    call StripRemBlankLines
    call CopyWorkToScript

@@maybe_case:
    push 0
    push 0
    push BM_GETCHECK
    push hChkCase
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@maybe_xor
    call RandomCaseScript

@@maybe_xor:
    push 0
    push 0
    push BM_GETCHECK
    push hChkXor
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@maybe_rev
    call EncodeXorHexExecute
    test eax, eax
    jnz  @@got_out_len
    push offset szStatusOutBig
    jmp  @@stat

@@maybe_rev:
    push 0
    push 0
    push BM_GETCHECK
    push hChkRev
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@maybe_b64
    call EncodeStrReverseExecute
    test eax, eax
    jnz  @@got_out_len
    push offset szStatusOutBig
    jmp  @@stat

@@maybe_b64:
    push 0
    push 0
    push BM_GETCHECK
    push hChkB64
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@maybe_chr
    call EncodeBase64Execute
    test eax, eax
    jnz  @@got_out_len
    push offset szStatusOutBig
    jmp  @@stat

@@maybe_chr:
    push 0
    push 0
    push BM_GETCHECK
    push hChkChr
    call SendMessageA
    cmp  eax, BST_CHECKED
    jne  @@write_strip_only

    call EncodeChrExecute
    test eax, eax
    jnz  @@got_out_len
    push offset szStatusOutBig
    jmp  @@stat

@@got_out_len:
    mov  dwOutLen, eax
    mov  esi, offset outBuf
    jmp  @@create_out

@@write_strip_only:
    mov  eax, dwScriptLen
    mov  dwOutLen, eax
    mov  esi, offset scriptBuf

@@create_out:
    push NULL
    push FILE_ATTRIBUTE_NORMAL
    push CREATE_ALWAYS
    push NULL
    push 0
    push GENERIC_WRITE
    push offset szDstPath
    call CreateFileA
    cmp  eax, INVALID_HANDLE_VALUE
    jne  @@write_out
    push offset szStatusSaveErr
    jmp  @@stat

@@write_out:
    mov  hFileOut, eax
    push NULL
    push offset dwBytesWritten
    push dwOutLen
    push esi
    push hFileOut
    call WriteFile
    test eax, eax
    jz   @@io_err_out

    mov  eax, dwBytesWritten
    cmp  eax, dwOutLen
    jne  @@io_err_out

    push hFileOut
    call CloseHandle

    push offset szStatusOk
    jmp  @@stat

@@too_big:
    push hFileIn
    call CloseHandle
    push offset szStatusTooBig
    jmp  @@stat

@@io_err_in:
    push hFileIn
    call CloseHandle
    push offset szStatusIoErr
    jmp  @@stat

@@io_err_out:
    push hFileOut
    call CloseHandle
    push offset szStatusIoErr
    jmp  @@stat

@@stat:
    push 1
    push hWndMain
    call EnableWindow
@@stat_text:
    pop  edx
    push edx
    push hLblStatus
    call SetWindowTextA
    push hLblStatus
    call UpdateWindow
    ret
DoObfuscate endp

; =============================================================================
; WndProc : procedure de fenetre principale (creation, commandes, drag & drop)
; =============================================================================
WndProc proc hwnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    push ebx
    push esi
    push edi

    mov  eax, uMsg
    cmp  eax, WM_CREATE
    je   @@on_create
    cmp  eax, WM_COMMAND
    je   @@on_command
    cmp  eax, WM_CTLCOLORBTN
    je   @@on_ctlcolor
    cmp  eax, WM_CTLCOLORSTATIC
    je   @@on_ctlcolor
    cmp  eax, WM_DROPFILES
    je   @@on_dropfiles
    cmp  eax, WM_CLOSE
    je   @@on_close
    cmp  eax, WM_DESTROY
    je   @@on_destroy

    push lParam
    push wParam
    push uMsg
    push hwnd
    call DefWindowProcA
    jmp  @@exit

@@on_create:
    push DEFAULT_GUI_FONT
    call GetStockObject
    mov  hFont, eax

    push NULL
    push hInstance
    push 0
    push hwnd
    push 20
    push 120
    push 16
    push 16
    push WS_CHILD or WS_VISIBLE or SS_LEFT
    push offset szLblSrc
    push offset szStaticClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_EDIT_SRC
    push hwnd
    push 24
    push 272
    push 16
    push 140
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or WS_BORDER or ES_LEFT or ES_AUTOHSCROLL
    push offset szEmpty
    push offset szEditClass
    push WS_EX_CLIENTEDGE
    call CreateWindowExA
    mov  hEditSrc, eax
    push eax
    call SetCtrlFont
    push 0
    push 259
    push EM_SETLIMITTEXT
    push hEditSrc
    call SendMessageA

    push NULL
    push hInstance
    push ID_BTN_BROWSE_SRC
    push hwnd
    push 24
    push 36
    push 16
    push 420
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON
    push offset szBtnBrowse
    push offset szButtonClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push 0
    push hwnd
    push 20
    push 120
    push 56
    push 16
    push WS_CHILD or WS_VISIBLE or SS_LEFT
    push offset szLblDst
    push offset szStaticClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_EDIT_DST
    push hwnd
    push 24
    push 272
    push 52
    push 140
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or WS_BORDER or ES_LEFT or ES_AUTOHSCROLL
    push offset szEmpty
    push offset szEditClass
    push WS_EX_CLIENTEDGE
    call CreateWindowExA
    mov  hEditDst, eax
    push eax
    call SetCtrlFont
    push 0
    push 259
    push EM_SETLIMITTEXT
    push hEditDst
    call SendMessageA

    push NULL
    push hInstance
    push ID_BTN_BROWSE_DST
    push hwnd
    push 24
    push 36
    push 52
    push 420
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON
    push offset szBtnBrowse
    push offset szButtonClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_CHK_STRIP
    push hwnd
    push 20
    push 360
    push 92
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkStrip
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkStrip, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_CHK_CHR
    push hwnd
    push 20
    push 360
    push 116
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkChr
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkChr, eax
    push eax
    call SetCtrlFont
    push 0
    push BST_CHECKED
    push BM_SETCHECK
    push hChkChr
    call SendMessageA

    push NULL
    push hInstance
    push ID_CHK_CASE
    push hwnd
    push 20
    push 360
    push 140
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkCase
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkCase, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_CHK_XOR
    push hwnd
    push 20
    push 360
    push 164
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkXor
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkXor, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_CHK_REV
    push hwnd
    push 20
    push 360
    push 188
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkRev
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkRev, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_CHK_B64
    push hwnd
    push 20
    push 360
    push 212
    push 16
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_AUTOCHECKBOX
    push offset szChkB64
    push offset szButtonClass
    push 0
    call CreateWindowExA
    mov  hChkB64, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_BTN_OBFUSC
    push hwnd
    push 28
    push 140
    push 246
    push 120
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_DEFPUSHBUTTON
    push offset szBtnObfusc
    push offset szButtonClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_BTN_QUIT
    push hwnd
    push 28
    push 100
    push 246
    push 280
    push WS_CHILD or WS_VISIBLE or WS_TABSTOP or BS_PUSHBUTTON
    push offset szBtnQuit
    push offset szButtonClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push ID_LABEL_STATUS
    push hwnd
    push 20
    push 440
    push 286
    push 16
    push WS_CHILD or WS_VISIBLE or SS_LEFT
    push offset szStatusReady
    push offset szStaticClass
    push 0
    call CreateWindowExA
    mov  hLblStatus, eax
    push eax
    call SetCtrlFont

    push NULL
    push hInstance
    push 0
    push hwnd
    push 20
    push 100
    push 286
    push 356
    push WS_CHILD or WS_VISIBLE or SS_RIGHT
    push offset szCopyright
    push offset szStaticClass
    push 0
    call CreateWindowExA
    push eax
    call SetCtrlFont

    push hEditSrc
    call SetFocus
    xor  eax, eax
    jmp  @@exit

@@on_command:
    mov  eax, wParam
    movzx ecx, ax
    cmp  ecx, ID_BTN_BROWSE_SRC
    je   @@cmd_browse_src
    cmp  ecx, ID_BTN_BROWSE_DST
    je   @@cmd_browse_dst
    cmp  ecx, ID_BTN_OBFUSC
    je   @@cmd_obfusc
    cmp  ecx, 1
    je   @@cmd_obfusc
    cmp  ecx, ID_BTN_QUIT
    je   @@on_close
    xor  eax, eax
    jmp  @@exit

@@cmd_browse_src:
    call DoBrowseSrc
    xor  eax, eax
    jmp  @@exit

@@cmd_browse_dst:
    call DoBrowseDst
    xor  eax, eax
    jmp  @@exit

@@cmd_obfusc:
    call DoObfuscate
    xor  eax, eax
    jmp  @@exit

@@on_ctlcolor:
    push COLOR_BTNFACE
    call GetSysColor
    push eax
    push wParam
    call SetBkColor
    push COLOR_BTNFACE
    call GetSysColorBrush
    jmp  @@exit

@@on_dropfiles:
    push 260
    push offset szSrcPath
    push 0
    push wParam
    call DragQueryFileA
    push wParam
    call DragFinish
    push offset szSrcPath
    push hEditSrc
    call SetWindowTextA
    call SuggestDstPath
    xor  eax, eax
    jmp  @@exit

@@on_close:
    push hwnd
    call DestroyWindow
    xor  eax, eax
    jmp  @@exit

@@on_destroy:
    push 0
    call PostQuitMessage
    xor  eax, eax

@@exit:
    pop  edi
    pop  esi
    pop  ebx
    ret
WndProc endp

end start