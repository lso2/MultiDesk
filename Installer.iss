; MultiDesk one-click installer for Inno Setup (https://jrsoftware.org/isinfo.php).
;
; Produces MultiDeskSetup-<version>-release.exe in the Output folder beside app. The GitHub
; release assets use the same name. It installs the executable, adds a startup entry, and launches the app.
; Setup asks for one of two modes. For all users: Program Files, plus the task that starts MultiDesk
; with administrator rights. For the current user only: no administrator rights and no task. Uninstall preserves settings
; under %APPDATA%\MultiDesk.
;
; To build: build MultiDesk.sln for x64 in Visual Studio, then open this file in Inno Setup and press
; Compile. The version in the file name, in Add or remove programs, and in the setup executable's own
; properties is read off the executable that was built. Nothing here carries a copy of the number,
; which is set in MultiDesk\Properties\AssemblyInfo.cs.

#define MyAppName "MultiDesk"
#define MyAppPublisher "PlexPixel"
#define MyAppExe "MultiDesk.exe"

; Release is packaged when it is there and Debug otherwise, so whichever configuration was built last
; compiles without an edit here. Either path can be pointed elsewhere with ISCC /DReleaseExe=... for a
; build whose output lands somewhere else.
#ifndef ReleaseExe
  #define ReleaseExe "MultiDesk\bin\x64\Release\MultiDesk.exe"
#endif
#ifndef DebugExe
  #define DebugExe "MultiDesk\bin\x64\Debug\MultiDesk.exe"
#endif
#if FileExists(ReleaseExe)
  #define MyAppSource ReleaseExe
  #define MyAppConfig "Release"
#elif FileExists(DebugExe)
  #define MyAppSource DebugExe
  #define MyAppConfig "Debug"
#else
  #error Neither bin\x64\Release nor bin\x64\Debug holds MultiDesk.exe. Build MultiDesk.sln for x64 first.
#endif

; Four parts for the version resources Windows reads, three for everything a person reads.
#define VerMajor
#define VerMinor
#define VerRev
#define VerBuild
#expr GetVersionComponents(MyAppSource, VerMajor, VerMinor, VerRev, VerBuild)
#define MyAppVersion Str(VerMajor) + "." + Str(VerMinor) + "." + Str(VerRev)
#define MyAppVersionFull GetVersionNumbersString(MyAppSource)
#if MyAppVersion == "0.0.0"
  #error The executable carries no version number. Check AssemblyVersion in MultiDesk\Properties\AssemblyInfo.cs.
#endif
#pragma message "Packaging MultiDesk " + MyAppVersion + " (" + MyAppVersionFull + ") from the " + MyAppConfig + " build"

[Setup]
AppId={{C9F2A4B6-3D5E-4F70-9A1B-2C4E6F8A0B1D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={code:InstallDir}
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog commandline
UsePreviousPrivileges=no
; The startup entry and the settings folder belong to the user running setup in both modes.
UsedUserAreasWarning=no
OutputDir=..\Output
OutputBaseFilename={#MyAppName}Setup-{#MyAppVersion}-release
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; Setup continues only after the license is accepted.
LicenseFile=LICENSE
ArchitecturesInstallIn64BitMode=x64compatible
ArchitecturesAllowed=x64compatible
CloseApplications=yes
RestartApplications=no

; Inno leaves the setup executable's own File version blank unless it is set here, which is why the
; properties of every setup built before this line showed nothing.
VersionInfoVersion={#MyAppVersionFull}
VersionInfoProductVersion={#MyAppVersionFull}
VersionInfoProductName={#MyAppName}
VersionInfoCompany={#MyAppPublisher}
VersionInfoDescription={#MyAppName} {#MyAppVersion} setup

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#MyAppSource}"; DestDir: "{app}"; Flags: ignoreversion
; The license ships with the program.
Source: "LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
; A per-user install keeps this setup, and "Move administrator windows" runs it for all users.
Source: "{srcexe}"; DestDir: "{app}"; DestName: "MultiDeskSetup.exe"; Flags: external ignoreversion; Check: not IsAdminInstallMode

[InstallDelete]
Type: files; Name: "{localappdata}\{#MyAppName}\MultiDeskSetup.exe"; Check: IsAdminInstallMode
; The copy an earlier per-user setup installed, replaced by the one in Program Files.
Type: files; Name: "{localappdata}\{#MyAppName}\{#MyAppExe}"; Check: IsAdminInstallMode
Type: files; Name: "{localappdata}\{#MyAppName}\LICENSE.txt"; Check: IsAdminInstallMode
Type: files; Name: "{localappdata}\{#MyAppName}\unins000.*"; Check: IsAdminInstallMode
Type: dirifempty; Name: "{localappdata}\{#MyAppName}"; Check: IsAdminInstallMode

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Uninstall\{{C9F2A4B6-3D5E-4F70-9A1B-2C4E6F8A0B1D}_is1"; ValueType: none; Flags: deletekey; Check: IsAdminInstallMode
; Start with Windows.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "MultiDesk"; ValueData: """{app}\{#MyAppExe}"""; Flags: uninsdeletevalue

[Dirs]
Name: "{userappdata}\MultiDesk"

[Run]
Filename: "{app}\{#MyAppExe}"; Description: "Launch MultiDesk"; Flags: nowait postinstall skipifsilent
Filename: "{app}\{#MyAppExe}"; Flags: nowait runasoriginaluser; Check: LaunchRequested

[UninstallRun]
; Stop the app before files are removed so all managed windows are shown again cleanly.
Filename: "{cmd}"; Parameters: "/c taskkill /im {#MyAppExe} /f"; Flags: runhidden; RunOnceId: "StopMultiDesk"
Filename: "{sys}\schtasks.exe"; Parameters: "/delete /tn {#MyAppName} /f"; Flags: runhidden; RunOnceId: "RemoveTask"; Check: IsAdminInstallMode

[Code]
// The license page opens with nothing agreed to, on a first install and on an upgrade.
procedure InitializeWizard;
begin
  WizardForm.LicenseNotAcceptedRadio.Checked := True;
end;

// /LAUNCH=1 is passed by AdminStart.TurnOn, which runs setup silently.
function LaunchRequested: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:launch|0}') = '1');
end;

function InstallDir(Param: String): String;
begin
  if IsAdminInstallMode then
    Result := ExpandConstant('{commonpf64}\{#MyAppName}')
  else
    Result := ExpandConstant('{localappdata}\{#MyAppName}');
end;

// The running copy of an earlier per-user setup is closed the same way as one in the install folder.
procedure RegisterExtraCloseApplicationsResources;
begin
#if VER >= 0x07000000
  RegisterExtraCloseApplicationsResource(ExpandConstant('{localappdata}\{#MyAppName}\{#MyAppExe}'));
#else
  RegisterExtraCloseApplicationsResource(False, ExpandConstant('{localappdata}\{#MyAppName}\{#MyAppExe}'));
#endif
end;

// No trigger: MultiDesk's own start runs the task (AdminStart.cs). The Users group with the highest
// rights available gives an administrator an elevated MultiDesk and a standard user a normal one.
procedure CreateStartTask;
var
  Xml, FileName: String;
  Code: Integer;
begin
  Xml := '<?xml version="1.0"?><Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">' +
    '<RegistrationInfo><SecurityDescriptor>D:(A;;FA;;;BA)(A;;FA;;;SY)(A;;GRGX;;;BU)</SecurityDescriptor>' +
    '<Description>Starts MultiDesk with administrator rights.</Description></RegistrationInfo><Triggers />' +
    '<Principals><Principal id="Author"><GroupId>S-1-5-32-545</GroupId><RunLevel>HighestAvailable</RunLevel></Principal></Principals>' +
    '<Settings><MultipleInstancesPolicy>Parallel</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>' +
    '<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><ExecutionTimeLimit>PT0S</ExecutionTimeLimit><Priority>5</Priority></Settings>' +
    '<Actions Context="Author"><Exec><Command>"' + ExpandConstant('{app}\{#MyAppExe}') + '"</Command></Exec></Actions></Task>';
  FileName := ExpandConstant('{tmp}\MultiDeskTask.xml');
  SaveStringToFile(FileName, Xml, False);
  if not Exec(ExpandConstant('{sys}\schtasks.exe'), '/create /tn {#MyAppName} /xml "' + FileName + '" /f', '', SW_HIDE, ewWaitUntilTerminated, Code) or (Code <> 0) then
    SuppressibleMsgBox('The task that starts MultiDesk with administrator rights was not created. schtasks exit code: ' + IntToStr(Code), mbError, MB_OK, IDOK);
end;

// MultiDesk 1.0.1 has an uninstall entry of its own for the same folder. Its uninstaller runs before
// the new files are copied. It works from a temporary copy, and its entry disappears when it is done.
procedure RemoveFirstRelease;
var
  Key, Command: String;
  Code, Waited: Integer;
begin
  Key := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{6F2B9A41-3C7D-4E58-9B2A-1D0E5C8F7A10}_is1';
  if not RegQueryStringValue(HKLM64, Key, 'UninstallString', Command) then Exit;
  if not Exec(RemoveQuotes(Command), '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, Code) then Exit;
  Waited := 0;
  while RegKeyExists(HKLM64, Key) and (Waited < 20000) do
  begin
    Sleep(200);
    Waited := Waited + 200;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssInstall) and IsAdminInstallMode then RemoveFirstRelease;
  if (CurStep = ssPostInstall) and IsAdminInstallMode then CreateStartTask;
end;
