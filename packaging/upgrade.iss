const
  UninstallRoot = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\';
  PreferenceKey = 'Software\{#ProductFamily}\Setup';
  FirstInstallDir = 'D:\Program Files\GLM Tray';

type
  TInstalled = record
    Id, Dir, Uninstaller, Date, CopyHash: String;
    Version: Int64;
  end;

var
  Installs: array of TInstalled;
  Preferred: Integer;
  Scanned, ControlExtracted, RestartPending, KeepLogin, HadRunning, FinishFailed: Boolean;
  ChosenId, RestartFrom, LastDirectory: String;

function OpenDirectory(Name: String; Access, Sharing, Security, Disposition,
  Flags, Template: LongWord): Integer;
  external 'CreateFileW@kernel32.dll stdcall';
function FinalPath(Handle: Integer; Buffer: String; Capacity, Flags: LongWord): LongWord;
  external 'GetFinalPathNameByHandleW@kernel32.dll stdcall';
function CloseDirectory(Handle: Integer): Boolean;
  external 'CloseHandle@kernel32.dll stdcall';
function NewTemporaryFile(Directory, Prefix: String; Unique: LongWord; Buffer: String): LongWord;
  external 'GetTempFileNameW@kernel32.dll stdcall';

function DirKey(Path: String): String;
var
  H: Integer;
  Buffer: String;
  Count: LongWord;
begin
  Result := RemoveBackslashUnlessRoot(ExpandFileName(Path));
  H := OpenDirectory(Result, 0, 7, 0, 3, $02000000, 0);
  if H <> -1 then begin
    try
      SetLength(Buffer, 32768);
      Count := FinalPath(H, Buffer, Length(Buffer), 0);
      if (Count > 0) and (Count < 32768) then begin
        SetLength(Buffer, Count);
        if Pos('\\?\UNC\', Buffer) = 1 then Buffer := '\\' + Copy(Buffer, 9, MaxInt)
        else if Pos('\\?\', Buffer) = 1 then Buffer := Copy(Buffer, 5, MaxInt);
        Result := RemoveBackslashUnlessRoot(Buffer);
      end;
    finally
      CloseDirectory(H);
    end;
  end;
  Result := Lowercase(Result);
end;

function SameDir(const Left, Right: String): Boolean;
begin
  Result := (Left <> '') and (Right <> '') and (DirKey(Left) = DirKey(Right));
end;

function ProgramAt(const Dir: String): String;
begin
  Result := AddBackslash(Dir) + 'GLMTray.exe';
end;

{ Copied releases have no uninstall record. Identify the actual shipped file without running it. }
function KnownCopy(const Dir: String; var Digest: String): Boolean;
begin
  Result := False;
  if (Dir = '') or not FileExists(ProgramAt(Dir)) then Exit;
  Digest := Lowercase(GetSHA256OfFile(ProgramAt(Dir)));
  Result :=
    (Digest = '886496dbff2eb4a9c7388f8d213be896dd8eb74e853ba990bd95e6467cc64382') or { 1.0.0 }
    (Digest = '2d420d4cc6b26f5dececef5528205151ec72ee8ede1d94fb618a14a92a8180da') or { 1.0.1 }
    (Digest = '1bc0293789bb082b152f9daed66fdb851a6f3ed9b6f4d53d6beb88c66891a2c1') or { 1.0.2 }
    (Digest = '1bab8f4110ecb5a7bbb374e227974d08ab4a3b45af17825a1a0c1ed369d93585') or { 1.0.3 }
    (Digest = '78954d640de5daf6940df04ec10ee797da7827121c5958422b437086a772f402') or { 1.0.4 }
    (Digest = '6826035004df865464a9b58be39d0893e4d39b0dbd87cda4deab60f8bf9440c9') or { 1.0.5 }
    (Digest = '444fc71288b2182ac4a08027a0255bc139d920755ef3a7e54372fac281a18411') or { 1.0.6 }
    (Digest = '438ff4ed3981c7dc503b6b21cef11c83f056c4ec3ca3369cfda89da0770e982e') or { 1.0.7 }
    (Digest = Lowercase('{#GetSHA256OfFile(PayloadDir + "\GLMTray.exe")}'));
end;

procedure AddCopy(const Dir, Digest: String);
var
  N: Integer;
begin
  N := GetArrayLength(Installs);
  SetArrayLength(Installs, N + 1);
  Installs[N].Dir := RemoveBackslashUnlessRoot(Dir);
  Installs[N].CopyHash := Digest;
  if Preferred < 0 then Preferred := N;
end;

function ReadInstall(const Key: String; var Item: TInstalled): Boolean;
var
  Display, VersionText, Publisher, Directory, RegisteredDir, Cmd, ExeName: String;
begin
  Result := False;
  if (Pos(Lowercase('{#ProductFamily}-'), Lowercase(Key)) <> 1) or
     (CompareText(Copy(Key, Length(Key) - 3, 4), '_is1') <> 0) then Exit;
  if not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'DisplayVersion', VersionText) or
     not StrToVersion(VersionText, Item.Version) or
     not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'DisplayName', Display) or
     (Display <> 'GLM Tray ' + VersionText) or
     not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'Publisher', Publisher) or
     (Publisher <> 'Qing Audio') then Exit;
  if not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'InstallLocation', Directory) or
     not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'Inno Setup: App Path', RegisteredDir) or
     (ExtractFileDrive(Directory) = '') or not SameDir(Directory, RegisteredDir) then Exit;
  if not RegQueryStringValue(HKCU64, UninstallRoot + Key, 'UninstallString', Cmd) then Exit;
  Cmd := RemoveQuotes(Trim(Cmd));
  ExeName := Lowercase(ExtractFileName(Cmd));
  if (Length(ExeName) <> 12) or (Copy(ExeName, 1, 5) <> 'unins') or
     (StrToIntDef(Copy(ExeName, 6, 3), -1) < 0) or (ExtractFileExt(ExeName) <> '.exe') or
     not SameDir(Directory, ExtractFileDir(Cmd)) then Exit;
  Item.Id := Copy(Key, 1, Length(Key) - 4);
  Item.Dir := RemoveBackslashUnlessRoot(Directory);
  Item.Uninstaller := Cmd;
  Item.Date := '';
  RegQueryStringValue(HKCU64, UninstallRoot + Key, 'InstallDate', Item.Date);
  Result := True;
end;

procedure Discover;
var
  Keys: TArrayOfString;
  I, N, SavedIndex: Integer;
  CopyDir, Digest: String;
  Item: TInstalled;
begin
  if Scanned then Exit;
  Scanned := True;
  Preferred := -1;
  SavedIndex := -1;
  RegQueryStringValue(HKCU64, PreferenceKey, 'LastDirectory', LastDirectory);
  if ExtractFileDrive(LastDirectory) = '' then LastDirectory := '';
  if RegGetSubkeyNames(HKCU64, RemoveBackslashUnlessRoot(UninstallRoot), Keys) then
    for I := 0 to GetArrayLength(Keys) - 1 do
      if ReadInstall(Keys[I], Item) then begin
        N := GetArrayLength(Installs);
        SetArrayLength(Installs, N + 1);
        Installs[N] := Item;
        if Preferred < 0 then Preferred := N
        else if (Item.Date > Installs[Preferred].Date) or
          ((Item.Date = Installs[Preferred].Date) and (Item.Version > Installs[Preferred].Version)) then Preferred := N;
        if SameDir(LastDirectory, Item.Dir) then SavedIndex := N;
      end;
  if SavedIndex >= 0 then Preferred := SavedIndex;
  if (Preferred >= 0) or ExtractOnly then Exit;
  CopyDir := LastDirectory;
  if not KnownCopy(CopyDir, Digest) then begin
#ifdef TestCopyRoot
    CopyDir := '{#TestCopyRoot}\FormerD';
    if not KnownCopy(CopyDir, Digest) then CopyDir := '{#TestCopyRoot}\FormerC';
#else
    CopyDir := FirstInstallDir;
    if not KnownCopy(CopyDir, Digest) then CopyDir := ExpandConstant('{localappdata}\Programs\GLM Tray');
#endif
  end;
  if KnownCopy(CopyDir, Digest) then AddCopy(CopyDir, Digest);
end;

function DefaultInstallDirectory(Param: String): String;
begin
  if ExtractOnly then begin
    Result := ExpandConstant('{localappdata}\Programs\GLMTray\Portable');
    Exit;
  end;
  Discover;
  if Preferred >= 0 then Result := Installs[Preferred].Dir
  else if LastDirectory <> '' then Result := LastDirectory
  else Result := FirstInstallDir;
  Log('GLM Tray default installation folder: ' + Result);
end;

function SelectedAppId(Param: String): String;
begin
  Result := ChosenId;
end;

function RunAndWait(const FileName, Arguments: String): Integer;
var
  Code: Integer;
begin
  if not Exec(FileName, Arguments, '', SW_HIDE, ewWaitUntilTerminated, Code) then
    RaiseException(Format('Could not run %s (%d).', [FileName, Code]));
  Result := Code;
end;

function Control(const Command, Dir: String): Integer;
begin
  Result := RunAndWait(ExpandConstant('{tmp}\GLMTray.exe'), Command + ' "' + ProgramAt(Dir) + '"');
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  I, State, SameCount: Integer;
  Destination, Digest: String;
  TargetVersion: Int64;
begin
  Result := '';
  { The user can go back and select a different directory after a failed attempt. }
  SetArrayLength(Installs, 0);
  Scanned := False;
  LastDirectory := '';
  Discover;
  Destination := WizardDirValue;
#ifdef TestCopyRoot
  if ExpandConstant('{param:PROBEFOLDER|0}') = '1' then begin
    Log('GLM Tray selected installation folder: ' + Destination);
    Result := 'QA stopped before installation.';
    Exit;
  end;
#endif
  SameCount := 0;
  StrToVersion('{#ProductVersion}', TargetVersion);
  ChosenId := '{#ProductFamily}-x64-' + Copy(GetSHA256OfUnicodeString(DirKey(Destination)), 1, 24);
  for I := 0 to GetArrayLength(Installs) - 1 do begin
    if SameDir(Installs[I].Dir, Destination) then begin
      if ExtractOnly then begin Result := 'Choose a separate folder for portable extraction.'; Exit; end;
      SameCount := SameCount + 1;
      if Installs[I].Id <> '' then ChosenId := Installs[I].Id;
    end;
    if not ExtractOnly and (Installs[I].Version > TargetVersion) then begin
      Result := 'A newer GLM Tray version is already installed.'; Exit;
    end;
    if not ExtractOnly and (Installs[I].Id <> '') and not SameDir(Installs[I].Dir, Destination) and
       (not FileExists(Installs[I].Uninstaller) or not FileExists(ChangeFileExt(Installs[I].Uninstaller, '.dat'))) then begin
      Result := 'Repair the previous installation in its original folder before moving it: ' + Installs[I].Dir; Exit;
    end;
  end;
  if SameCount > 1 then begin
    Result := 'Several old uninstallers share this folder. Choose a new folder to consolidate these copies.'; Exit;
  end;
  if (SameCount = 0) and FileExists(ProgramAt(Destination)) then begin
    if not KnownCopy(Destination, Digest) then begin
      Result := 'The existing GLMTray.exe does not match a released GLM Tray helper. Choose a different folder.'; Exit;
    end;
    if not ExtractOnly then AddCopy(Destination, Digest);
  end;
  if ExtractOnly then Exit;
  if not ControlExtracted then begin ExtractTemporaryFile('GLMTray.exe'); ControlExtracted := True; end;
  for I := 0 to GetArrayLength(Installs) - 1 do begin
    if Installs[I].Id = '' then begin
      if not KnownCopy(Installs[I].Dir, Digest) or (Digest <> Installs[I].CopyHash) then begin
        Result := 'The copied helper changed during setup. Close Setup and retry.'; Exit;
      end;
      { Never append an unregistered copy's old uninstall log to this installation. }
      if SameDir(Installs[I].Dir, Destination) then
        ChosenId := ChosenId + '-adopt-' + GetDateTimeString('yyyymmddhhnnsszzz', '-', ':');
    end;
    State := Control('--setup-state', Installs[I].Dir);
    if (State < 0) or (State > 3) then begin Result := 'Could not inspect ' + Installs[I].Dir; Exit; end;
    if (State and 2) <> 0 then KeepLogin := True;
    if (State and 1) <> 0 then begin
      RestartFrom := ProgramAt(Installs[I].Dir);
      if Control('--setup-stop', Installs[I].Dir) <> 0 then begin
        Result := 'Please exit the tray helper in ' + Installs[I].Dir + ' and retry.'; Exit;
      end;
      HadRunning := True;
      RestartPending := True;
    end;
  end;
end;

procedure CopyPreferences(const OldDir, NewDir: String);
var
  OldIni, NewIni, Staged, Configured, AbsPath: String;
begin
  OldIni := AddBackslash(OldDir) + 'GLMTray.ini';
  NewIni := AddBackslash(NewDir) + 'GLMTray.ini';
  if not FileExists(OldIni) or FileExists(NewIni) then Exit;
  SetLength(Staged, 32768);
  if NewTemporaryFile(NewDir, 'glm', 0, Staged) = 0 then RaiseException('Could not stage GLMTray.ini.');
  SetLength(Staged, Pos(#0, Staged) - 1);
  try
    if not CopyFile(OldIni, Staged, False) then RaiseException('Could not copy GLMTray.ini.');
    Configured := GetIniString('GLMTray', 'GLMPath', '', OldIni);
    if (Configured <> '') and (ExtractFileDrive(Configured) = '') then begin
      AbsPath := ExpandFileName(AddBackslash(OldDir) + Configured);
      if not SetIniString('GLMTray', 'GLMPath', AbsPath, Staged) or
         (GetIniString('GLMTray', 'GLMPath', '', Staged) <> AbsPath) then
        RaiseException('Could not preserve the relative GLM path in GLMTray.ini.');
    end;
    if not RenameFile(Staged, NewIni) and not FileExists(NewIni) then
      RaiseException('Could not save the migrated GLMTray.ini.');
  finally
    if FileExists(Staged) then DeleteFile(Staged);
  end;
end;

procedure UpdateLink(const Shell: Variant; const LinkName, OldDir, NewDir: String);
var
  Link: Variant;
  Target, Icon, IconFile, IconSuffix, Working: String;
  P: Integer;
begin
  try
    Link := Shell.CreateShortcut(LinkName);
    Target := Link.TargetPath;
  except
    Exit; { A shell/advertised shortcut may have no file-system target. }
  end;
  if (CompareText(ExtractFileName(Target), 'GLMTray.exe') <> 0) or
     not SameDir(ExtractFileDir(Target), OldDir) then Exit;
  Working := Link.WorkingDirectory;
  Icon := Link.IconLocation;
  P := Length(Icon);
  while (P > 0) and (Icon[P] <> ',') do P := P - 1;
  if P > 0 then begin IconFile := Copy(Icon, 1, P - 1); IconSuffix := Copy(Icon, P, MaxInt); end
  else begin IconFile := Icon; IconSuffix := ''; end;
  if CompareText(RemoveQuotes(Trim(IconFile)), Target) = 0 then Link.IconLocation := ProgramAt(NewDir) + IconSuffix;
  if SameDir(Working, OldDir) then Link.WorkingDirectory := NewDir;
  Link.TargetPath := ProgramAt(NewDir);
  Link.Save;
  Link := Shell.CreateShortcut(LinkName);
  Target := Link.TargetPath;
  if CompareText(Target, ProgramAt(NewDir)) <> 0 then RaiseException('Could not update shortcut: ' + LinkName);
end;

procedure UpdateLinksIn(const Shell: Variant; const Dir, OldDir, NewDir: String; Depth: Integer);
var
  F: TFindRec;
  Child: String;
begin
  if not FindFirst(AddBackslash(Dir) + '*', F) then Exit;
  try
    repeat
      if (F.Name <> '.') and (F.Name <> '..') then begin
        Child := AddBackslash(Dir) + F.Name;
        if (F.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then begin
          if (Depth > 0) and ((F.Attributes and $400) = 0) then UpdateLinksIn(Shell, Child, OldDir, NewDir, Depth - 1);
        end else if CompareText(ExtractFileExt(F.Name), '.lnk') = 0 then UpdateLink(Shell, Child, OldDir, NewDir);
      end;
    until not FindNext(F);
  finally
    FindClose(F);
  end;
end;

procedure FinishUpgrade;
var
  I, ExitCode: Integer;
  Destination, InstalledExe: String;
  Shell: Variant;
  Current: TInstalled;
begin
  Destination := ExpandConstant('{app}');
  InstalledExe := ProgramAt(Destination);
  if GetSHA256OfFile(InstalledExe) <> GetSHA256OfFile(ExpandConstant('{tmp}\GLMTray.exe')) then
    RaiseException('Installed executable failed verification.');
  if Preferred >= 0 then
    if not SameDir(Installs[Preferred].Dir, Destination) then CopyPreferences(Installs[Preferred].Dir, Destination);
  if KeepLogin then
    if RunAndWait(InstalledExe, '--enable-startup') <> 0 then RaiseException('Could not migrate the sign-in task.');
  for I := 0 to GetArrayLength(Installs) - 1 do
    if not SameDir(Installs[I].Dir, Destination) then begin
      if VarIsEmpty(Shell) then Shell := CreateOleObject('WScript.Shell');
      UpdateLinksIn(Shell, ExpandConstant('{userdesktop}'), Installs[I].Dir, Destination, 1);
      UpdateLinksIn(Shell, ExpandConstant('{userprograms}'), Installs[I].Dir, Destination, 32);
    end;
  { Only retire the old installation after verifying its replacement and rebinding its entry points. }
  for I := 0 to GetArrayLength(Installs) - 1 do
    if not SameDir(Installs[I].Dir, Destination) then begin
      if Installs[I].Id = '' then begin
        { A loose copy owns only the verified executable, never its neighbours. }
        if Lowercase(GetSHA256OfFile(ProgramAt(Installs[I].Dir))) <> Installs[I].CopyHash then
          RaiseException('The copied helper changed. Its original file was kept.');
        if not DeleteFile(ProgramAt(Installs[I].Dir)) then
          RaiseException('Could not retire the previous copied helper: ' + Installs[I].Dir);
      end else begin
        if not ReadInstall(Installs[I].Id + '_is1', Current) or
         (CompareText(Current.Uninstaller, Installs[I].Uninstaller) <> 0) then
          RaiseException('The previous registration changed during installation. Run Setup again.');
        ExitCode := RunAndWait(Current.Uninstaller, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART');
        if (ExitCode <> 0) or RegKeyExists(HKCU64, UninstallRoot + Current.Id + '_is1') then
          RaiseException('Could not completely uninstall the previous copy in ' + Current.Dir);
      end;
    end;
  if not RegWriteStringValue(HKCU64, PreferenceKey, 'LastDirectory', Destination) then
    RaiseException('Could not save the chosen installation folder.');
  if RestartPending then begin
    RestartFrom := InstalledExe;
    if not Exec(InstalledExe, '--autostart', Destination, SW_HIDE, ewNoWait, ExitCode) then
      RaiseException('Could not restart the installed tray helper.');
    RestartPending := False;
  end;
end;

procedure CurStepChanged(Step: TSetupStep);
var
  Detail: String;
begin
  if (Step <> ssPostInstall) or ExtractOnly then Exit;
  try
    FinishUpgrade;
  except
    FinishFailed := True;
    Detail := GetExceptionMessage;
    Log('Migration incomplete: ' + Detail);
    SuppressibleMsgBox('GLM Tray installation needs attention:' + #13#10 + Detail, mbError, MB_OK, IDOK);
  end;
end;

function GetCustomSetupExitCode: Integer;
begin
  if FinishFailed then Result := 40 else Result := 0;
end;

function OfferStart: Boolean;
begin
  Result := not ExtractOnly and not HadRunning and not FinishFailed;
end;

procedure DeinitializeSetup;
var
  Code: Integer;
begin
  if RestartPending and FileExists(RestartFrom) then
    Exec(RestartFrom, '--autostart', ExtractFileDir(RestartFrom), SW_HIDE, ewNoWait, Code);
end;
