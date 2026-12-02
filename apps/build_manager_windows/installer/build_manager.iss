#define AppName "Nutribovinos Build Manager"
#define AppVersion "1.0.0"
#define AppExeName "nutribovinos_build_manager.exe"

[Setup]
AppId={{3EDDD2B3-73CA-48B4-9B4E-0E076A4B9674}
AppName={#AppName}
AppVersion={#AppVersion}
DefaultDirName={autopf}\Nutribovinos Build Manager
DefaultGroupName={#AppName}
OutputDir=output
OutputBaseFilename=Nutribovinos-Build-Manager-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=admin
UninstallDisplayIcon={app}\{#AppExeName}

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
Source: "vc_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall

[Run]
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Instalando componentes Microsoft Visual C++..."; Flags: waituntilterminated
Filename: "{app}\{#AppExeName}"; Description: "Abrir o Build Manager"; Flags: nowait postinstall skipifsilent

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na área de trabalho"; Flags: unchecked
