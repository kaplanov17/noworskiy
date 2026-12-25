; INSID — Windows installer (Inno Setup).
; Built by .github/workflows/build-msys2.yml from the "INSID" folder (the app with INSID.exe).
; Installs for the current user only, so Windows does not ask for administrator rights.

#define MyAppName "INSID"
#define MyAppPublisher "INSID"
#define MyAppURL "https://insid.kz"
#define MyAppExeName "INSID.exe"
#define MyAppPath "..\INSID"
#define MyAppVersion() \
  GetVersionComponents(MyAppPath + "\" + MyAppExeName, Local[0], Local[1], Local[2], Local[3]), \
  Str(Local[0]) + "." + Str(Local[1]) + "." + Str(Local[2])

[Setup]
AppId={{6F1C2D8E-4B7A-4E39-9A51-3D2C7B8E1F04}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/contacts
AppUpdatesURL={#MyAppURL}/download
DefaultDirName={localappdata}\Programs\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=INSID-Setup
OutputDir=..
SetupIconFile=..\gui\insid.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
; an update closes a running INSID itself instead of waiting for it
CloseApplications=force
RestartApplications=no
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "Значок на рабочем столе"; GroupDescription: "Дополнительно:"

[Files]
Source: "{#MyAppPath}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\LICENSES\AGPL-3.0-only-OpenSSL.txt"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[InstallDelete]
; old files of a previous version that the new one no longer has
Type: filesandordirs; Name: "{app}\qml"

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Запустить INSID"; Flags: nowait postinstall skipifsilent
; the app updated itself (silent install): open the new version again
Filename: "{app}\{#MyAppExeName}"; Flags: nowait; Check: WizardSilent

[Code]
// The site's funnel: tell insid.kz that someone opened the installer (not on the app's own silent updates).
// Nothing about the person is sent; without internet it gives up after a few seconds and installs anyway.
function InitializeSetup(): Boolean;
var
  Http: Variant;
begin
  Result := True;
  if WizardSilent then
    exit;
  try
    Http := CreateOleObject('WinHttp.WinHttpRequest.5.1');
    Http.SetTimeouts(3000, 3000, 3000, 3000);
    Http.Open('GET', '{#MyAppURL}/api/v1/funnel/installer?p=windows', False);
    Http.Send('');
  except
  end;
end;
