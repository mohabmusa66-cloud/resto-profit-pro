[Setup]
AppName=RestoZone
AppVersion=2.2.3
AppPublisher=Mohab Musa
AppPublisherURL=https://github.com/mohabmusa66-cloud/resto-profit-pro
DefaultDirName={autopf}\RestoZone
DefaultGroupName=RestoZone
OutputDir=..\..\build\windows\installer
OutputBaseFilename=RestoZone-Setup-v2.2.3
SetupIconFile=..\runner\resources\app_icon.ico
Compression=lzma
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\RestoZone"; Filename: "{app}\resto_profit.exe"
Name: "{autodesktop}\RestoZone"; Filename: "{app}\resto_profit.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\resto_profit.exe"; Description: "{cm:LaunchProgram,RestoZone}"; Flags: nowait postinstall skipifsilent
