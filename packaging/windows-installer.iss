[Setup]
AppId=EchoLexicon
AppName=Echo Lexicon
AppVersion=0.1.0-alpha.1
DefaultDirName={localappdata}\Programs\Echo Lexicon
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=Echo-Lexicon-Windows-x64-Setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\echo_lexicon.exe

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "..\dist\runtime\*"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\Echo Lexicon"; Filename: "{app}\echo_lexicon.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\Echo Lexicon"; Filename: "{app}\echo_lexicon.exe"; WorkingDir: "{app}"
