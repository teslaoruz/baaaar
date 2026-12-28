; The installer: for one user, without administrator rights. Build: pyinstaller first (see .github/workflows/test.yml), then iscc windows\setup.iss
#ifndef Version
  #define Version "0.0.0"
#endif
[Setup]
AppId={{6C1B8E52-3B7A-4E0C-9A55-BAAAA2026122}
AppName=baaaar
AppVersion={#Version}
AppPublisher=teslaoruz
AppPublisherURL=https://github.com/teslaoruz/baaaar
DefaultDirName={autopf}\baaaar
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
LicenseFile=..\LICENSE
SetupIconFile=..\assets\logo.ico
UninstallDisplayIcon={app}\baaaar.exe
OutputDir=..\dist
OutputBaseFilename=baaaar-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: startup; Description: "Start baaaar when I sign in"

[InstallDelete]
Type: filesandordirs; Name: "{app}\_internal"

[Files]
Source: "..\dist\baaaar\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\baaaar"; Filename: "{app}\baaaar.exe"

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "baaaar"; ValueData: """{app}\baaaar.exe"""; Tasks: startup; Flags: uninsdeletevalue

[Run]
Filename: "{app}\baaaar.exe"; Description: "Start baaaar"; Flags: nowait postinstall skipifsilent

[Code]
{ A bar that runs keeps its files open: it is asked to end before they are replaced or removed. }
procedure EndBar;
var Code: Integer;
begin
  if FileExists(ExpandConstant('{app}\baaaar.exe')) then begin
    Exec(ExpandConstant('{app}\baaaar.exe'), 'quit', '', SW_HIDE, ewWaitUntilTerminated, Code);
    Sleep(1500);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  EndBar;
end;

procedure CurUninstallStepChanged(Step: TUninstallStep);
begin
  if Step = usUninstall then EndBar;
end;
