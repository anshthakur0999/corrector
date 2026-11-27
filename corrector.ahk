#Requires AutoHotkey v2.0
#SingleInstance Force

; Select text, press Win+Alt+J -> pick an action -> the local model's result replaces the selection.
; The model lives in corrector.py. On any error nothing is pasted and the selection stays as it was.
Python := A_Args.Length ? A_Args[1] : "python"  ; setup.ps1 passes the real python.exe path as the first argument
Script := A_ScriptDir "\corrector.py"
InFile := A_Temp "\corrector_in.txt"
OutFile := A_Temp "\corrector_out.txt"

Actions := Map("Fix grammar", "grammar", "Make formal", "formal", "Make shorter", "shorter")
Sel := ""
Target := 0

Menu1 := Menu()
for label in Actions
    Menu1.Add(label, Pick)

Note(msg, ms := 2500) {
    ToolTip msg
    SetTimer () => ToolTip(), -ms
}

$#!j:: {  ; Win+Alt+J; $ forces the keyboard hook so it still fires if Windows reserved the combo
    global Sel, Target
    ; Ctrl+C in a terminal interrupts the running program instead of copying
    if WinActive("ahk_exe WindowsTerminal.exe") || WinActive("ahk_class ConsoleWindowClass") {
        Note "Not supported in terminals"
        return
    }
    Target := WinExist("A")
    saved := ClipboardAll()
    A_Clipboard := ""
    Send "^c"
    if !ClipWait(1) {
        A_Clipboard := saved
        Note "No text selected"
        return
    }
    Sel := A_Clipboard
    A_Clipboard := saved
    Menu1.Show()
}

Pick(name, *) {
    ToolTip "Working..."
    try FileDelete InFile
    try FileDelete OutFile
    FileAppend Sel, InFile, "UTF-8-RAW"
    ran := false
    try {
        code := RunWait('"' Python '" "' Script '" ' Actions[name] ' "' InFile '" "' OutFile '"', , "Hide")
        ran := true
    }
    ToolTip
    result := FileExist(OutFile) ? FileRead(OutFile, "UTF-8") : "no output file"
    try FileDelete InFile  ; the user's text must not stay on disk
    try FileDelete OutFile
    if !ran {
        Note "Could not start Python. Run setup.cmd again.", 5000
        return
    }
    if code != 0 {
        Note "Corrector failed: " SubStr(result, 1, 200), 5000
        return
    }
    try {
        WinActivate "ahk_id " Target
        WinWaitActive "ahk_id " Target, , 1
    } catch {
        Note "The window you were typing in is gone", 4000
        return
    }
    saved := ClipboardAll()
    A_Clipboard := result
    ClipWait 1
    Send "^v"
    Sleep 300  ; restoring the clipboard sooner pastes the old content instead
    A_Clipboard := saved
}
