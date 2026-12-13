{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiLibraryTools;

{ The harness's tools for the code outside the project:
    list_packages:  the design packages the IDE has loaded (IOTAPackageServices) - each one's file and description
                    from the IDE's Known Packages -, the components each registers, and the packages turned off;
    find_component: a component class followed to its unit (the class the IDE has loaded, its RTTI), that unit's
                    source, its package, its palette page and its ancestors;
    find_unit:      a unit's file along the folders the compiler and the IDE look in (AiIde.UnitFolders: the
                    project's folder and search path, the library path, the browsing path), then Delphi's own
                    Source: its source, else its compiled unit; an Android program's (D6 Studio's) along its folders
                    and its runtime's alone.
  Standard ToolsAPI and RTTI only: the same in Delphi 6's IDE, D6 Studio and RAD Studio's. They read only, in the main
  thread. }

interface

{$I ..\kit\KitCompiler.inc}

uses
  AiCore;

{ the tools, added to List }
procedure AddLibraryTools(List: TAiToolList);
{ the files of the unit UnitName (an IDE string): Source its .pas, else '' and Compiled its .dcu when one is found;
  RAD Studio tries the project's unit scope names before a name without one. False when neither is found. Main
  thread }
function FindUnitFile(const UnitName: string; out Source, Compiled: string): Boolean;

implementation

uses
  Windows, SysUtils, Classes, TypInfo, Registry, Controls, ToolsAPI, AiJson, AiText, AiIde, AiCodeTools, AiStudioTools;

{ Delphi 6's TStrings has no ValueFromIndex }
function LineValue(const S: string): string;
var
  P: Integer;
begin
  P := Pos('=', S);
  if P = 0 then Result := '' else Result := Copy(S, P + 1, MaxInt);
end;

const
  { the components a package's line names at most when no package is asked for }
  MaxNamedComponents = 8;
  { RAD Studio's unit scope names of a VCL project, when the project names none }
  DefaultNamespaces = 'System;Xml;Data;Datasnap;Web;Soap;Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;Winapi;' +
    'System.Win';

type
  TListPackagesTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function RunsInMainThread: Boolean; override;
    function Summarize(Input: TJson): string; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TFindComponentTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function RunsInMainThread: Boolean; override;
    function Summarize(Input: TJson): string; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TFindUnitTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function RunsInMainThread: Boolean; override;
    function Summarize(Input: TJson): string; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

procedure AddLibraryTools(List: TAiToolList);
begin
  List.Add(TListPackagesTool.Create);
  List.Add(TFindComponentTool.Create);
  List.Add(TFindUnitTool.Create);
end;

{ ---------------------------------------------------------------- helpers }

{ the values of the IDE's registry key SubKey as 'name=data' lines into L (none when it is missing) }
procedure ReadIdeValues(const SubKey: string; L: TStrings);
var
  R: TRegistry;
  Names: TStringList;
  I: Integer;
begin
  L.Clear;
  R := TRegistry.Create(KEY_READ);
  Names := TStringList.Create;
  try
    R.RootKey := HKEY_CURRENT_USER;
    if not R.OpenKeyReadOnly(KitIdeRegKey(SubKey, '')) then Exit;
    R.GetValueNames(Names);
    for I := 0 to Names.Count - 1 do
      if R.GetDataType(Names[I]) in [rdString, rdExpandString] then L.Add(Names[I] + '=' + R.ReadString(Names[I]));
  finally
    Names.Free;
    R.Free;
  end;
end;

{ the package Name (a package's name, as IOTAPackageServices gives it) in the IDE's Known Packages: its file, expanded,
  and its description; False when the key does not name it }
function KnownPackage(Known: TStrings; const Name: string; out FileName, Description: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to Known.Count - 1 do
    if SameText(ChangeFileExt(ExtractFileName(Known.Names[I]), ''), Name) then
    begin
      FileName := ExpandIdeMacros(Known.Names[I]);
      Description := LineValue(Known[I]);
      Result := True;
      Exit;
    end;
  FileName := '';
  Description := '';
  Result := False;
end;

{ the palette as the IDE keeps it (its Palette key: a page's components as 'Unit.TClass;...'): 'TClass=page' lines
  into L, and 'TClass=Unit' lines into Units for those it names a unit of }
procedure ReadPalettePages(L, Units: TStrings);
var
  Pages, Items: TStringList;
  I, K, P: Integer;
  Item, Cls: string;
begin
  L.Clear;
  Units.Clear;
  Pages := TStringList.Create;
  Items := TStringList.Create;
  try
    ReadIdeValues('Palette', Pages);
    for I := 0 to Pages.Count - 1 do
    begin
      Items.Clear;
      AiSplitList(LineValue(Pages[I]), Items);
      for K := 0 to Items.Count - 1 do
      begin
        Item := Items[K];
        { the class after its unit's name }
        P := Length(Item);
        while (P > 0) and (Item[P] <> '.') do Dec(P);
        Cls := Copy(Item, P + 1, MaxInt);
        if (Cls = '') or (L.IndexOfName(Cls) >= 0) then Continue;
        L.Add(Cls + '=' + Pages.Names[I]);
        if P > 1 then Units.Add(Cls + '=' + Copy(Item, 1, P - 1));
      end;
    end;
  finally
    Items.Free;
    Pages.Free;
  end;
end;

{ the package Name's line: its name, its description and its file, as Known Packages gives them; FileName its file }
function PackageLine(Known: TStrings; const Name: string; out FileName: string): string;
var
  Desc: string;
begin
  KnownPackage(Known, Name, FileName, Desc);
  Result := Name;
  if Desc <> '' then Result := Result + ' - ' + Desc;
  if FileName <> '' then Result := Result + ' (' + FileName + ')';
end;

function PackageServices(out PS: IOTAPackageServices): Boolean;
begin
  Result := (BorlandIDEServices <> nil) and Supports(BorlandIDEServices, IOTAPackageServices, PS);
end;

{ the unit of the class C, as its RTTI names it }
function ClassUnit(C: TClass): string;
begin
  {$IFDEF UNICODE}
  Result := C.UnitName;
  {$ELSE}
  Result := '';
  if C.ClassInfo <> nil then Result := GetTypeData(C.ClassInfo)^.UnitName;
  {$ENDIF}
end;

{ the registered class Name of the VCL's class group, Vcl, and of the group the IDE has active, Active (nil: none).
  The IDE's active group may be another framework's - CLX in Delphi 6, FireMonkey in RAD Studio -, where GetClass
  finds that framework's class of the name or none; the active group is given back afterwards (a group, never none:
  activating none would fail) }
procedure LookUpClass(const Name: string; out Vcl, Active: TPersistentClass);
var
  Old: TPersistentClass;
begin
  Active := GetClass(Name);
  Old := ActivateClassGroup(TControl);
  try
    Vcl := GetClass(Name);
  finally
    if Old = nil then Old := TPersistent;
    ActivateClassGroup(Old);
  end;
end;

{ the class of a component's name the model gave - as it is, else with a T before it -, the VCL's first; Other: the
  active group's class of that name when it is another (FireMonkey's TButton beside the VCL's); nil when the IDE has
  none }
function ComponentClass(const Name: string; out Other: TPersistentClass): TPersistentClass;
begin
  LookUpClass(Name, Result, Other);
  if (Result = nil) and (Other = nil) and (Name <> '') and not ((Name[1] = 'T') or (Name[1] = 't')) then
    LookUpClass('T' + Name, Result, Other);
  if Result = nil then
  begin
    Result := Other;
    Other := nil;
  end;
  if Other = Result then Other := nil;
end;

{ a component's line: its class, its unit (the class's, else the palette's) and its palette page (when the palette names
  it) }
function ComponentLine(const ClassName: string; Pages, Units: TStrings): string;
var
  C, Other: TPersistentClass;
  S: string;
begin
  Result := ClassName;
  C := ComponentClass(ClassName, Other);
  if C <> nil then S := ClassUnit(C) else S := Units.Values[ClassName];
  if Pages.IndexOfName(ClassName) >= 0 then
  begin
    if S <> '' then S := S + ', ';
    S := S + 'page ' + Pages.Values[ClassName];
  end;
  if S <> '' then Result := Result + ' (' + S + ')';
end;

{ the names a unit may have: Name, and in RAD Studio, for a name without a scope, the project's unit scope names
  before it }
procedure UnitNames(const Name: string; L: TStrings);
{$IFDEF UNICODE}
var
  Scopes: TStringList;
  S: string;
  I: Integer;
{$ENDIF}
begin
  L.Add(Name);
  {$IFDEF UNICODE}
  if Pos('.', Name) > 0 then Exit;
  S := '';
  if ActiveProject <> nil then
    S := RadOptionValue(ActiveProject, ProjectPlatform(ActiveProject), ProjectConfig(ActiveProject), 'DCC_Namespace');
  if (S = '') or (Pos('$(', S) > 0) then S := DefaultNamespaces;
  Scopes := TStringList.Create;
  try
    AiSplitList(S, Scopes);
    for I := 0 to Scopes.Count - 1 do L.Add(Scopes[I] + '.' + Name);
  finally
    Scopes.Free;
  end;
  {$ENDIF}
end;

function FindUnitFile(const UnitName: string; out Source, Compiled: string): Boolean;
var
  Names, Folders: TStringList;
  P: IOTAProject;
  I, K: Integer;
  F, D, Runtime: string;
begin
  Source := '';
  Compiled := '';
  Names := TStringList.Create;
  Folders := TStringList.Create;
  try
    UnitNames(UnitName, Names);
    { the project's own units, wherever their "in" clause puts them }
    P := ActiveProject;
    if P <> nil then
      for I := 0 to P.GetModuleCount - 1 do
      begin
        F := P.GetModule(I).FileName;
        if SameText(ExtractFileExt(F), '.pas') then
          for K := 0 to Names.Count - 1 do
            if SameText(ChangeFileExt(ExtractFileName(F), ''), Names[K]) and FileExists(F) then
            begin
              Source := F;
              Result := True;
              Exit;
            end;
      end;
    UnitFolders(P, True, Folders);
    for I := 0 to Folders.Count - 1 do
    begin
      D := IncludeTrailingPathDelimiter(Folders[I]);
      for K := 0 to Names.Count - 1 do
      begin
        if FileExists(D + Names[K] + '.pas') then
        begin
          Source := D + Names[K] + '.pas';
          Compiled := '';
          Result := True;
          Exit;
        end;
        if (Compiled = '') and FileExists(D + Names[K] + '.dcu') then Compiled := D + Names[K] + '.dcu';
      end;
    end;
    { Delphi's own sources, which the browsing path may not name all of - not for an Android program, nor D6 Studio's
      Android runtime, which Setup puts there }
    D := DelphiRootFolder + 'Source';
    Runtime := AndroidRuntimeFolder;
    if (Runtime <> '') and (P <> nil) and AndroidProjectFile(KitProjectFile(P), F) then D := '';
    if (D <> '') and DirectoryExists(D) then
      for K := 0 to Names.Count - 1 do
      begin
        Folders.Clear;
        FindFiles(D, Names[K] + '.pas', Folders);
        for I := 0 to Folders.Count - 1 do
          if (Runtime = '') or not SameText(ExtractFilePath(Folders[I]), IncludeTrailingPathDelimiter(Runtime)) then
          begin
            Source := Folders[I];
            Compiled := '';
            Break;
          end;
        if Source <> '' then Break;
      end;
    Result := (Source <> '') or (Compiled <> '');
  finally
    Folders.Free;
    Names.Free;
  end;
end;

{ the lines that say where a unit's files are (UTF-8) }
function UnitFileText(const UnitName: string): string;
var
  Source, Compiled: string;
begin
  if not FindUnitFile(UnitName, Source, Compiled) then
    Result := 'No file of the unit ' + IdeToUtf8(UnitName) + ' is on the project''s search path, the library path, ' +
      'the browsing path or in Delphi''s Source.'
  else if Source <> '' then Result := 'Source: ' + IdeToUtf8(Source)
  else Result := 'Compiled only: ' + IdeToUtf8(Compiled) + ' - its source is not on the project''s search path, ' +
    'the library path, the browsing path or in Delphi''s Source.';
end;

{ ---------------------------------------------------------------- list_packages }

function TListPackagesTool.Name: string;
begin
  Result := 'list_packages';
end;

function TListPackagesTool.Description: string;
begin
  Result := 'Lists the design packages installed in the IDE: each one''s name, description and file, and the ' +
    'components it registers; then the packages that are installed but turned off. Give "package" to list all ' +
    'components of the packages whose name, file or description contains it, with each component''s unit and ' +
    'palette page; give "filter" to keep only the packages whose name, description or components contain it. Then ' +
    'find_component follows a component to its unit and source.';
end;

procedure TListPackagesTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'package', 'string', 'List all components of the packages whose name, file or description ' +
    'contains this text.', False);
  SchemaProp(Schema, 'filter', 'string', 'Only the packages whose name, description or components contain this ' +
    'text (case ignored).', False);
end;

function TListPackagesTool.RunsInMainThread: Boolean;
begin
  Result := True;
end;

function TListPackagesTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('package');
  if Result = '' then Result := Input.Str('filter');
end;

procedure TListPackagesTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  PS: IOTAPackageServices;
  Known, Disabled, Pages, Units, Comps, Out: TStringList;
  I, K, Listed: Integer;
  Pkg, Filter, N, F, Line: string;
  Hit: Boolean;
begin
  if not PackageServices(PS) then
  begin
    Res.Fail('The IDE gives no list of its packages.');
    Exit;
  end;
  Pkg := LowerCase(ArgIde(Input, 'package'));
  Filter := LowerCase(ArgIde(Input, 'filter'));
  Known := TStringList.Create;
  Disabled := TStringList.Create;
  Pages := TStringList.Create;
  Units := TStringList.Create;
  Comps := TStringList.Create;
  Out := TStringList.Create;
  try
    ReadIdeValues('Known Packages', Known);
    ReadIdeValues('Disabled Packages', Disabled);
    { Delphi 6's IDE keeps its list under this name; D6 Studio's own is the one above }
    if Disabled.Count = 0 then ReadIdeValues('Disabled IDE Packages', Disabled);
    if Pkg <> '' then ReadPalettePages(Pages, Units);
    Listed := 0;
    for I := 0 to PS.PackageCount - 1 do
    begin
      N := PS.PackageNames[I];
      Line := PackageLine(Known, N, F);
      if (Pkg <> '') and (Pos(Pkg, LowerCase(Line)) = 0) then Continue;
      Comps.Clear;
      for K := 0 to PS.ComponentCount[I] - 1 do Comps.Add(PS.ComponentNames[I, K]);
      if Filter <> '' then
      begin
        Hit := Pos(Filter, LowerCase(Line)) > 0;
        for K := 0 to Comps.Count - 1 do
          if Pos(Filter, LowerCase(Comps[K])) > 0 then Hit := True;
        if not Hit then Continue;
      end;
      Out.Add(Line);
      if Pkg <> '' then
        for K := 0 to Comps.Count - 1 do Out.Add('  ' + ComponentLine(Comps[K], Pages, Units))
      else if Comps.Count > 0 then
      begin
        Line := '';
        for K := 0 to Comps.Count - 1 do
          if K < MaxNamedComponents then
          begin
            if Line <> '' then Line := Line + ', ';
            Line := Line + Comps[K];
          end;
        if Comps.Count > MaxNamedComponents then Line := Line + Format(' and %d more', [Comps.Count - MaxNamedComponents]);
        Out.Add(Format('  %d component(s): %s', [Comps.Count, Line]));
      end;
      Inc(Listed);
    end;
    if (Pkg = '') and (Filter = '') and (Disabled.Count > 0) then
    begin
      Out.Add('');
      Out.Add('Installed but turned off (not loaded):');
      for I := 0 to Disabled.Count - 1 do
        Out.Add('  ' + ExpandIdeMacros(Disabled.Names[I]) + ' - ' + LineValue(Disabled[I]));
    end;
    if Listed = 0 then Out.Insert(0, 'No loaded package matches.');
    Res.Ok(IdeToUtf8(Out.Text), Format('%d package(s)', [Listed]));
  finally
    Out.Free;
    Comps.Free;
    Units.Free;
    Pages.Free;
    Disabled.Free;
    Known.Free;
  end;
end;

{ ---------------------------------------------------------------- find_component }

function TFindComponentTool.Name: string;
begin
  Result := 'find_component';
end;

function TFindComponentTool.Description: string;
begin
  Result := 'Follows a component class registered in the IDE (TButton, TClientDataSet, a third-party one) to its ' +
    'unit and that unit''s source file - or its compiled unit when there is no source -, its design package, its ' +
    'palette page and its ancestors with their units. Then read the source with read_file, and find_unit finds the ' +
    'units it uses.';
end;

procedure TFindComponentTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'class', 'string', 'The component''s class name, e.g. TDBGrid.', True);
end;

function TFindComponentTool.RunsInMainThread: Boolean;
begin
  Result := True;
end;

function TFindComponentTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('class');
end;

procedure TFindComponentTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  PS: IOTAPackageServices;
  C, Other: TPersistentClass;
  P: TClass;
  Want, CName, UName, F, Line: string;
  Known, Pages, Units, Out: TStringList;
  I, K: Integer;
begin
  Want := Trim(ArgIde(Input, 'class'));
  if Want = '' then
  begin
    Res.Fail('Give the component''s class name.');
    Exit;
  end;
  C := ComponentClass(Want, Other);
  if C <> nil then CName := C.ClassName else CName := Want;
  Known := TStringList.Create;
  Pages := TStringList.Create;
  Units := TStringList.Create;
  Out := TStringList.Create;
  try
    ReadPalettePages(Pages, Units);
    Out.Add('Class: ' + CName);
    { the package that registers it }
    Line := '';
    if PackageServices(PS) then
    begin
      ReadIdeValues('Known Packages', Known);
      for I := 0 to PS.PackageCount - 1 do
        for K := 0 to PS.ComponentCount[I] - 1 do
          if (Line = '') and SameText(PS.ComponentNames[I, K], CName) then
            Line := PackageLine(Known, PS.PackageNames[I], F);
    end;
    if (C = nil) and (Line = '') then
    begin
      Res.Fail('No component class ' + IdeToUtf8(Want) + ' is registered in the IDE. list_packages lists the ' +
        'installed packages and their components; find_unit finds a unit by its name.');
      Exit;
    end;
    if C <> nil then UName := ClassUnit(C) else UName := Units.Values[CName];
    if UName <> '' then
    begin
      Out.Add('Unit: ' + UName);
      Out.Add(Utf8ToIde(UnitFileText(UName)));
    end;
    if Line <> '' then Out.Add('Package: ' + Line)
    else Out.Add('Package: none of the loaded design packages registers it (a class the IDE registers itself)');
    if Pages.IndexOfName(CName) >= 0 then Out.Add('Palette page: ' + Pages.Values[CName]);
    if C <> nil then
    begin
      Line := '';
      P := C.ClassParent;
      while P <> nil do
      begin
        if Line <> '' then Line := Line + ' < ';
        Line := Line + P.ClassName + ' (' + ClassUnit(P) + ')';
        if (P = TComponent) or (P = TPersistent) then Break;
        P := P.ClassParent;
      end;
      if Line <> '' then Out.Add('Ancestors: ' + Line);
      if Other <> nil then
        Out.Add('Another framework''s class of this name: ' + Other.ClassName + ' (' + ClassUnit(Other) + ')');
    end
    else if UName <> '' then Out.Add('The IDE gives no class of this name: its ancestors are in the unit''s source.')
    else Out.Add('The IDE gives no class of this name: its unit is not known (the package may be turned off).');
    Res.Ok(IdeToUtf8(Out.Text), IdeToUtf8(CName + ' in ' + UName));
  finally
    Out.Free;
    Units.Free;
    Pages.Free;
    Known.Free;
  end;
end;

{ ---------------------------------------------------------------- find_unit }

function TFindUnitTool.Name: string;
begin
  Result := 'find_unit';
end;

function TFindUnitTool.Description: string;
begin
  Result := 'Finds a unit''s file by the unit''s name, where the compiler and the IDE look: the project''s units, ' +
    'its folder and search path, the library path, the browsing path, then Delphi''s own Source. Returns the ' +
    'source (.pas) to read with read_file, or the compiled unit (.dcu) when no source is there. Use it for a name ' +
    'in a uses clause, a component''s unit or Delphi''s own units (in RAD Studio a name without its unit scope, ' +
    'e.g. Forms, is tried with the project''s scopes).';
end;

procedure TFindUnitTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'unit', 'string', 'The unit''s name, e.g. DBGrids or Vcl.DBGrids.', True);
end;

function TFindUnitTool.RunsInMainThread: Boolean;
begin
  Result := True;
end;

function TFindUnitTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('unit');
end;

procedure TFindUnitTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  U, Source, Compiled: string;
begin
  U := Trim(ArgIde(Input, 'unit'));
  { a file name given for a unit's name }
  if SameText(ExtractFileExt(U), '.pas') or SameText(ExtractFileExt(U), '.dcu') then U := ChangeFileExt(ExtractFileName(U), '');
  if U = '' then
  begin
    Res.Fail('Give the unit''s name.');
    Exit;
  end;
  if not FindUnitFile(U, Source, Compiled) then
  begin
    Res.Fail(UnitFileText(U));
    Exit;
  end;
  if Source <> '' then Res.Ok(UnitFileText(U), IdeToUtf8(ExtractFileName(Source)))
  else Res.Ok(UnitFileText(U), IdeToUtf8(ExtractFileName(Compiled)) + ', no source');
end;

end.
