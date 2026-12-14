; Windows installer for Hollowmere: Embers & Moons, built with NSIS (makensis) by
; .github/workflows/release.yml. It installs for the current user only, so it
; needs no administrator rights, and puts the game in Start and on the desktop.
;
;
; The game updates itself by running a newer installer with /S /UPDATE: no
; windows, it waits for the game to close, keeps the shortcuts as they were,
; and starts the game again when done.
;
; Installs from before the game was named Hollowmere (when it was "Survival
; Game") are updated in place: the installer finds their folder in the
; registry, and swaps the old Start and desktop shortcuts for new ones. File
; names, registry keys, and the save folder keep the old name on purpose,
; because the updater and existing installs depend on them.
;
;   makensis -DVERSION=0.1.0 -DSOURCE=build/windows -DOUTFILE=dist/SurvivalGame-Windows-Setup.exe installer/windows.nsi

Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"

!ifndef VERSION
  !define VERSION "0.0.0"
!endif
!ifndef SOURCE
  !define SOURCE "..\build\windows"
!endif
!ifndef OUTFILE
  !define OUTFILE "SurvivalGame-Windows-Setup.exe"
!endif

!define NAME "Hollowmere"
!define FULLNAME "Hollowmere: Embers & Moons"
!define OLDNAME "Survival Game"
!define EXE "SurvivalGame.exe"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\SurvivalGame"

Name "${FULLNAME}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\${NAME}"
InstallDirRegKey HKCU "Software\SurvivalGame" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "${FULLNAME} ${VERSION}"

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${FULLNAME}"
VIAddVersionKey "FileDescription" "${FULLNAME} installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "${NAME}"

!define MUI_ICON "game.ico"
!define MUI_UNICON "game.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Play ${NAME} now"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Var IsUpdate

Function .onInit
  StrCpy $IsUpdate 0
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/UPDATE" $R1
  ${IfNot} ${Errors}
    StrCpy $IsUpdate 1
  ${EndIf}
FunctionEnd

Function .onInstSuccess
  ${If} $IsUpdate == 1
    Exec '"$INSTDIR\${EXE}"'
  ${EndIf}
FunctionEnd

Section "${NAME}" SecGame
  SectionIn RO
  SetOutPath "$INSTDIR"
  ; The game that started this update may take a moment to close.
  StrCpy $R2 0
  ${Do}
    ClearErrors
    FileOpen $R3 "$INSTDIR\${EXE}" a
    ${IfNot} ${Errors}
      FileClose $R3
      ${Break}
    ${EndIf}
    ${IfNot} ${FileExists} "$INSTDIR\${EXE}"
      ${Break}
    ${EndIf}
    IntOp $R2 $R2 + 1
    ${If} $R2 > 60
      ${Break}
    ${EndIf}
    Sleep 500
  ${Loop}
  Delete "$INSTDIR\*.old"
  File /r "${SOURCE}\*.*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"

  ; Shortcuts from before the rename go; new ones take their place below.
  RMDir /r "$SMPROGRAMS\${OLDNAME}"
  CreateDirectory "$SMPROGRAMS\${NAME}"
  CreateShortcut "$SMPROGRAMS\${NAME}\${NAME}.lnk" "$INSTDIR\${EXE}"
  CreateShortcut "$SMPROGRAMS\${NAME}\${NAME} server.lnk" "$INSTDIR\Start server.cmd" "" "$INSTDIR\${EXE}"
  CreateShortcut "$SMPROGRAMS\${NAME}\Uninstall ${NAME}.lnk" "$INSTDIR\Uninstall.exe"

  WriteRegStr HKCU "Software\SurvivalGame" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${FULLNAME}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\${EXE}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
SectionEnd

Section "Desktop shortcut" SecDesktop
  ; An update leaves the desktop as the person left it, with a shortcut from
  ; before the rename swapped for one with the new name.
  ${If} ${FileExists} "$DESKTOP\${OLDNAME}.lnk"
    Delete "$DESKTOP\${OLDNAME}.lnk"
  ${ElseIf} $IsUpdate == 1
  ${AndIfNot} ${FileExists} "$DESKTOP\${NAME}.lnk"
    Return
  ${EndIf}
  CreateShortcut "$DESKTOP\${NAME}.lnk" "$INSTDIR\${EXE}"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecGame} "The game itself."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "Put a shortcut to the game on the desktop."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

; Worlds, characters, and settings live in %APPDATA%\Godot\app_userdata\Survival Game
; and are left alone, so uninstalling or updating never loses a save.
Section "Uninstall"
  Delete "$DESKTOP\${NAME}.lnk"
  Delete "$DESKTOP\${OLDNAME}.lnk"
  RMDir /r "$SMPROGRAMS\${NAME}"
  RMDir /r "$SMPROGRAMS\${OLDNAME}"
  Delete "$INSTDIR\${EXE}"
  Delete "$INSTDIR\SurvivalGame.console.exe"
  Delete "$INSTDIR\Start server.cmd"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir /r "$INSTDIR\D3D12"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
  DeleteRegKey HKCU "Software\SurvivalGame"
SectionEnd
