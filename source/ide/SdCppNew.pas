{**********************************************************}
{                                                          }
{     RAD Studio                                          }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdCppNew;

{ RAD Studio - the files of a new C++Builder application: the .bpr, the
  project's .cpp (WinMain), and one VCL form unit (.h, .cpp, .dfm); a console
  application and a DLL (their .bpr and main .cpp), and a data module unit.

  The templates are the ones C++Builder 6 writes for File | New | Application,
  with the project and unit names replaced. They are plain ASCII: bcc32 5.6
  reads the system code page unless the source has a BOM or a #pragma.

  The writers are the whole writers, so the IDE and the tests make the same
  files. }

interface

uses
  Classes;

{ writes <Dir><ProjName>.bpr, <ProjName>.cpp, <UnitName>.h, <UnitName>.cpp
  and <UnitName>.dfm (FormName is the form's name, "Form1") }
procedure WriteCppApplication(const Dir, ProjName, UnitName, FormName: string);

{ writes <Dir><UnitName>.h/.cpp/.dfm: a new form unit of an open project (the
  .bpr is added to by TSdProject.AddCppUnit). Phone: an Android project's form, at a
  phone's design size (as a Delphi Android project's form is) }
procedure WriteCppFormUnit(const Dir, UnitName, FormName, ClassName: string; Phone: Boolean = False);

{ writes <Dir><UnitName>.h/.cpp: a new unit without a form }
procedure WriteCppPlainUnit(const Dir, UnitName: string);
function CppPlainHeader(const UnitName: string): string;
function CppPlainSource(const UnitName: string): string;

{ writes <Dir><ProjName>.bpr and <ProjName>.cpp: a console application (no
  VCL), as C++Builder 6's Console Wizard makes it }
procedure WriteCppConsoleApplication(const Dir, ProjName: string);
{ writes <Dir><ProjName>.bpr and <ProjName>.cpp: a DLL, as C++Builder 6's DLL
  Wizard makes it }
procedure WriteCppDllApplication(const Dir, ProjName: string);

{ writes <Dir><ProjName>.bpr: a C++Builder project whose main source is <ProjName>.cpp - the C++ Android form
  program SdDroidForms writes - and whose form is <ProjName>.dfm, which an Android Target platform builds from;
  what New Items' C++ Android Application saves }
procedure WriteCppAndroidProject(const Dir, ProjName: string);

{ a C++ Android VCL project as C++Builder's layout: <Proj>.bpr (CppProjectBpr: main <Proj>.cpp + the form unit
  <UnitName>), <Proj>.cpp as int main() with the three Application lines (not WinMain - the Activity calls main()I),
  and the form unit <UnitName>.h/.cpp/.dfm. OpenNewProject(..., spAndroid) sets its Target platform. }
procedure WriteCppAndroidVclApplication(const Dir, ProjName, UnitName, FormName: string);
function CppAndroidMainSource(const ProjName, UnitName, FormName: string): string;

{ writes <Dir><UnitName>.h/.cpp/.dfm: a data module of an open project (the
  .bpr is added to by TSdProject.AddCppUnit) }
procedure WriteCppDataModuleUnit(const Dir, UnitName, ModuleName, ClassName: string);
function CppDataModuleHeader(const UnitName, ModuleName, ClassName: string): string;
function CppDataModuleSource(const UnitName, ModuleName, ClassName: string): string;
function CppDataModuleDfm(const ModuleName, ClassName: string): string;

(* the texts, for the tests and for later code generation *)
function CppProjectBpr(const ProjName, UnitName: string): string;
function CppMainSource(const ProjName, UnitName, FormName: string): string;
function CppUnitHeader(const UnitName, FormName, ClassName: string): string;
function CppUnitSource(const UnitName, FormName, ClassName: string): string;
{ the form's .dfm: Phone - an Android project's form, at a phone's design size and without AutoScroll, so the
  VCL stores its client size (ClientWidth / ClientHeight) and not the window's -, as NewFormDfm(, Phone) }
function CppFormDfm(const FormName, ClassName: string; Phone: Boolean = False): string;

{ the .bpr text with a unit in it: its .obj after OBJFILES, its .dfm after
  RESDEPEN (a unit with a form) and its <FILE> line in FILELIST (added once);
  RelFile is the file's name relative to the .bpr ('' - UnitName.cpp) }
function CppBprAddUnit(const Text, UnitName, FormName: string;
  const RelFile: string = ''): string;

{ the .bpr text without a unit: its .obj from OBJFILES, its .dfm from RESDEPEN
  and its <FILE> line }
function CppBprRemoveUnit(const Text, RelFile: string): string;

{ the .bpr text with a resource script: its .res after RESFILES and the ResTool
  <FILE> line (once) }
function CppBprAddRes(const Text, RelRes: string): string;
{ ... without it }
function CppBprRemoveRes(const Text, RelRes: string): string;

implementation

uses
  Windows, SysUtils, SdEncoding, SdFileNames;

function CppProjectBpr(const ProjName, UnitName: string): string;
begin
  Result :=
    '<?xml version=''1.0'' encoding=''utf-8'' ?>'#13#10 +
    '<!-- C++Builder XML Project - made by RAD Studio -->'#13#10 +
    '<PROJECT>'#13#10 +
    '  <MACROS>'#13#10 +
    '    <VERSION value="BCB.06.00"/>'#13#10 +
    '    <PROJECT value="' + ProjName + '.exe"/>'#13#10 +
    '    <OBJFILES value="' + ProjName + '.obj ' + UnitName + '.obj"/>'#13#10 +
    '    <RESFILES value="' + ProjName + '.res"/>'#13#10 +
    '    <IDLFILES value=""/>'#13#10 +
    '    <IDLGENFILES value=""/>'#13#10 +
    '    <DEFFILE value=""/>'#13#10 +
    '    <RESDEPEN value="$(RESFILES) ' + UnitName + '.dfm"/>'#13#10 +
    '    <LIBFILES value=""/>'#13#10 +
    '    <LIBRARIES value=""/>'#13#10 +
    '    <SPARELIBS value="vcl.lib rtl.lib"/>'#13#10 +
    '    <PACKAGES value="vcl.bpi rtl.bpi"/>'#13#10 +
    '    <PATHCPP value=".;"/>'#13#10 +
    '    <PATHPAS value=".;"/>'#13#10 +
    '    <PATHRC value=".;"/>'#13#10 +
    '    <PATHASM value=".;"/>'#13#10 +
    '    <DEBUGLIBPATH value="$(BCB)\lib\debug"/>'#13#10 +
    '    <RELEASELIBPATH value="$(BCB)\lib\release"/>'#13#10 +
    '    <LINKER value="ilink32"/>'#13#10 +
    '    <USERDEFINES value="_DEBUG"/>'#13#10 +
    '    <SYSDEFINES value="_RTLDLL;NO_STRICT;USEPACKAGES"/>'#13#10 +
    '    <MAINSOURCE value="' + ProjName + '.cpp"/>'#13#10 +
    '    <INCLUDEPATH value="$(BCB)\include;$(BCB)\include\vcl"/>'#13#10 +
    '    <LIBPATH value="$(BCB)\lib\obj;$(BCB)\lib\release"/>'#13#10 +
    '    <WARNINGS value="-w-par"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </MACROS>'#13#10 +
    '  <OPTIONS>'#13#10 +
    '    <IDLCFLAGS value="-src_suffix cpp -I$(BCB)\include -I$(BCB)\include\vcl -boa"/>'#13#10 +
    '    <CFLAG1 value="-Od -Hc -Vx -Ve -X- -r- -a8 -b- -k -y -v -vi- -c -tW -tWM"/>'#13#10 +
    '    <PFLAGS value="-$YD -$W -$O- -$A8 -v -JPHNE -M"/>'#13#10 +
    '    <RFLAGS value=""/>'#13#10 +
    '    <AFLAGS value="/mx /w2 /zd"/>'#13#10 +
    '    <LFLAGS value="-D&quot;&quot; -aa -Tpe -x -Gn -v"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </OPTIONS>'#13#10 +
    '  <LINKER>'#13#10 +
    '    <ALLOBJ value="c0w32.obj $(PACKAGES) Memmgr.Lib sysinit.obj $(OBJFILES)"/>'#13#10 +
    '    <ALLRES value="$(RESFILES)"/>'#13#10 +
    '    <ALLLIB value="$(LIBFILES) $(LIBRARIES) import32.lib cp32mti.lib"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </LINKER>'#13#10 +
    '  <FILELIST>'#13#10 +
    '      <FILE FILENAME="' + ProjName + '.cpp" FORMNAME="" UNITNAME="' + ProjName +
      '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
    '      <FILE FILENAME="' + UnitName + '.cpp" FORMNAME="Form1" UNITNAME="' + UnitName +
      '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
    '  </FILELIST>'#13#10 +
    '  <BUILDTOOLS>'#13#10 +
    '  </BUILDTOOLS>'#13#10 +
    '</PROJECT>'#13#10;
end;

{ the .bpr of a C++ Android form project: one source, <ProjName>.cpp (the C++ form program that news the form and
  shows it), whose form is <ProjName>.dfm - unlike CppProjectBpr, which has a main .cpp and a separate form unit }
function CppAndroidProjectBpr(const ProjName: string): string;
begin
  Result :=
    '<?xml version=''1.0'' encoding=''utf-8'' ?>'#13#10 +
    '<!-- C++Builder XML Project - made by RAD Studio -->'#13#10 +
    '<PROJECT>'#13#10 +
    '  <MACROS>'#13#10 +
    '    <VERSION value="BCB.06.00"/>'#13#10 +
    '    <PROJECT value="' + ProjName + '.exe"/>'#13#10 +
    '    <OBJFILES value="' + ProjName + '.obj"/>'#13#10 +
    '    <RESFILES value="' + ProjName + '.res"/>'#13#10 +
    '    <IDLFILES value=""/>'#13#10 +
    '    <IDLGENFILES value=""/>'#13#10 +
    '    <DEFFILE value=""/>'#13#10 +
    '    <RESDEPEN value="$(RESFILES) ' + ProjName + '.dfm"/>'#13#10 +
    '    <LIBFILES value=""/>'#13#10 +
    '    <LIBRARIES value=""/>'#13#10 +
    '    <SPARELIBS value="vcl.lib rtl.lib"/>'#13#10 +
    '    <PACKAGES value="vcl.bpi rtl.bpi"/>'#13#10 +
    '    <PATHCPP value=".;"/>'#13#10 +
    '    <PATHPAS value=".;"/>'#13#10 +
    '    <PATHRC value=".;"/>'#13#10 +
    '    <PATHASM value=".;"/>'#13#10 +
    '    <DEBUGLIBPATH value="$(BCB)\lib\debug"/>'#13#10 +
    '    <RELEASELIBPATH value="$(BCB)\lib\release"/>'#13#10 +
    '    <LINKER value="ilink32"/>'#13#10 +
    '    <USERDEFINES value="_DEBUG"/>'#13#10 +
    '    <SYSDEFINES value="_RTLDLL;NO_STRICT;USEPACKAGES"/>'#13#10 +
    '    <MAINSOURCE value="' + ProjName + '.cpp"/>'#13#10 +
    '    <INCLUDEPATH value="$(BCB)\include;$(BCB)\include\vcl"/>'#13#10 +
    '    <LIBPATH value="$(BCB)\lib\obj;$(BCB)\lib\release"/>'#13#10 +
    '    <WARNINGS value="-w-par"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </MACROS>'#13#10 +
    '  <OPTIONS>'#13#10 +
    '    <IDLCFLAGS value="-src_suffix cpp -I$(BCB)\include -I$(BCB)\include\vcl -boa"/>'#13#10 +
    '    <CFLAG1 value="-Od -Hc -Vx -Ve -X- -r- -a8 -b- -k -y -v -vi- -c -tW -tWM"/>'#13#10 +
    '    <PFLAGS value="-$YD -$W -$O- -$A8 -v -JPHNE -M"/>'#13#10 +
    '    <RFLAGS value=""/>'#13#10 +
    '    <AFLAGS value="/mx /w2 /zd"/>'#13#10 +
    '    <LFLAGS value="-D&quot;&quot; -aa -Tpe -x -Gn -v"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </OPTIONS>'#13#10 +
    '  <LINKER>'#13#10 +
    '    <ALLOBJ value="c0w32.obj $(PACKAGES) Memmgr.Lib sysinit.obj $(OBJFILES)"/>'#13#10 +
    '    <ALLRES value="$(RESFILES)"/>'#13#10 +
    '    <ALLLIB value="$(LIBFILES) $(LIBRARIES) import32.lib cp32mti.lib"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </LINKER>'#13#10 +
    '  <FILELIST>'#13#10 +
    '      <FILE FILENAME="' + ProjName + '.cpp" FORMNAME="Form1" UNITNAME="' + ProjName +
      '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
    '  </FILELIST>'#13#10 +
    '  <BUILDTOOLS>'#13#10 +
    '  </BUILDTOOLS>'#13#10 +
    '</PROJECT>'#13#10;
end;

function CppMainSource(const ProjName, UnitName, FormName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    ''#13#10 +
    'USERES("' + ProjName + '.res");'#13#10 +
    'USEFORM("' + UnitName + '.cpp", ' + FormName + ');'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'WINAPI WinMain(HINSTANCE, HINSTANCE, LPSTR, int)'#13#10 +
    '{'#13#10 +
    '  try'#13#10 +
    '  {'#13#10 +
    '    Application->Initialize();'#13#10 +
    '    Application->CreateForm(__classid(T' + FormName + '), &' + FormName + ');'#13#10 +
    '    Application->Run();'#13#10 +
    '  }'#13#10 +
    '  catch (Exception &exception)'#13#10 +
    '  {'#13#10 +
    '    Application->ShowException(&exception);'#13#10 +
    '  }'#13#10 +
    { C++Builder 6's template catches the rest too and shows it as an Exception - a program built
      from this template is otherwise 512 bytes smaller than the one C++Builder 6 builds }
    '  catch (...)'#13#10 +
    '  {'#13#10 +
    '    try'#13#10 +
    '    {'#13#10 +
    '      throw Exception("");'#13#10 +
    '    }'#13#10 +
    '    catch (Exception &exception)'#13#10 +
    '    {'#13#10 +
    '      Application->ShowException(&exception);'#13#10 +
    '    }'#13#10 +
    '  }'#13#10 +
    '  return 0;'#13#10 +
    '}'#13#10;
end;

function CppUnitHeader(const UnitName, FormName, ClassName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#ifndef ' + UnitName + 'H'#13#10 +
    '#define ' + UnitName + 'H'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#include <Classes.hpp>'#13#10 +
    '#include <Controls.hpp>'#13#10 +
    '#include <StdCtrls.hpp>'#13#10 +
    '#include <Forms.hpp>'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'class ' + ClassName + ' : public TForm'#13#10 +
    '{'#13#10 +
    '__published:'#9'// IDE-managed Components'#13#10 +
    'private:'#9'// User declarations'#13#10 +
    'public:'#9#9'// User declarations'#13#10 +
    '  __fastcall ' + ClassName + '(TComponent* Owner);'#13#10 +
    '};'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'extern PACKAGE ' + ClassName + ' *' + FormName + ';'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#endif'#13#10;
end;

function CppUnitSource(const UnitName, FormName, ClassName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    ''#13#10 +
    '#include "' + UnitName + '.h"'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#pragma package(smart_init)'#13#10 +
    '#pragma resource "*.dfm"'#13#10 +
    ClassName + ' *' + FormName + ';'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '__fastcall ' + ClassName + '::' + ClassName + '(TComponent* Owner)'#13#10 +
    '  : TForm(Owner)'#13#10 +
    '{'#13#10 +
    '}'#13#10 +
    '//---------------------------------------------------------------------------'#13#10;
end;

function CppPlainHeader(const UnitName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#ifndef ' + UnitName + 'H'#13#10 +
    '#define ' + UnitName + 'H'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#endif'#13#10;
end;

function CppPlainSource(const UnitName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    ''#13#10 +
    '#include "' + UnitName + '.h"'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#pragma package(smart_init)'#13#10 +
    '//---------------------------------------------------------------------------'#13#10;
end;

function CppFormDfm(const FormName, ClassName: string; Phone: Boolean): string;
var
  Head, Size, Top, FontName, Position: string;
begin
  { a phone's form as a Delphi Android project's is (SdProject.NewFormDfm, Phone): no AutoScroll, and the
    client size the designer was given - 360 x 640, a phone's -, which is also what the VCL then stores at
    every save instead of the window's }
  if Phone then
  begin
    Head := '  AutoScroll = False'#13#10;
    Size := '  ClientHeight = 640'#13#10 + '  ClientWidth = 360'#13#10;
    Top := '107';
    FontName := 'Tahoma';
    Position := '  Position = poScreenCenter'#13#10;
  end
  else
  begin
    Head := '  Width = 320'#13#10 + '  Height = 240'#13#10;
    Size := '';
    Top := '108';
    FontName := 'MS Sans Serif';
    Position := '';
  end;
  Result :=
    'object ' + FormName + ': ' + ClassName + #13#10 +
    '  Left = 192'#13#10 +
    '  Top = ' + Top + #13#10 +
    Head +
    '  Caption = ''' + FormName + ''''#13#10 +
    Size +
    '  Color = clBtnFace'#13#10 +
    '  Font.Charset = DEFAULT_CHARSET'#13#10 +
    '  Font.Color = clWindowText'#13#10 +
    '  Font.Height = -11'#13#10 +
    '  Font.Name = ''' + FontName + ''''#13#10 +
    '  Font.Style = []'#13#10 +
    '  OldCreateOrder = False'#13#10 +
    Position +
    '  PixelsPerInch = 96'#13#10 +
    '  TextHeight = 13'#13#10 +
    'end'#13#10;
end;

{ a console application: no VCL, no packages, c0x32.obj and the static RTL }
function CppConsoleBpr(const ProjName: string): string;
begin
  Result :=
    '<?xml version=''1.0'' encoding=''utf-8'' ?>'#13#10 +
    '<!-- C++Builder XML Project - made by RAD Studio -->'#13#10 +
    '<PROJECT>'#13#10 +
    '  <MACROS>'#13#10 +
    '    <VERSION value="BCB.06.00"/>'#13#10 +
    '    <PROJECT value="' + ProjName + '.exe"/>'#13#10 +
    '    <OBJFILES value="' + ProjName + '.obj"/>'#13#10 +
    '    <RESFILES value="' + ProjName + '.res"/>'#13#10 +
    '    <IDLFILES value=""/>'#13#10 +
    '    <IDLGENFILES value=""/>'#13#10 +
    '    <DEFFILE value=""/>'#13#10 +
    '    <RESDEPEN value="$(RESFILES)"/>'#13#10 +
    '    <LIBFILES value=""/>'#13#10 +
    '    <LIBRARIES value=""/>'#13#10 +
    '    <SPARELIBS value=""/>'#13#10 +
    '    <PACKAGES value=""/>'#13#10 +
    '    <PATHCPP value=".;"/>'#13#10 +
    '    <PATHPAS value=".;"/>'#13#10 +
    '    <PATHRC value=".;"/>'#13#10 +
    '    <PATHASM value=".;"/>'#13#10 +
    '    <DEBUGLIBPATH value="$(BCB)\lib\debug"/>'#13#10 +
    '    <RELEASELIBPATH value="$(BCB)\lib\release"/>'#13#10 +
    '    <LINKER value="ilink32"/>'#13#10 +
    '    <USERDEFINES value=""/>'#13#10 +
    '    <SYSDEFINES value="NO_STRICT;_NO_VCL"/>'#13#10 +
    '    <MAINSOURCE value="' + ProjName + '.cpp"/>'#13#10 +
    '    <INCLUDEPATH value="$(BCB)\include"/>'#13#10 +
    '    <LIBPATH value="$(BCB)\lib\obj;$(BCB)\lib\release"/>'#13#10 +
    '    <WARNINGS value=""/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </MACROS>'#13#10 +
    '  <OPTIONS>'#13#10 +
    '    <IDLCFLAGS value="-src_suffix cpp -I$(BCB)\include"/>'#13#10 +
    '    <CFLAG1 value="-Od -Hc -Vx -Ve -X- -r- -a8 -b- -k -y -v -vi- -c -tWC -tWM"/>'#13#10 +
    '    <PFLAGS value="-$YD -v -JPHNE -M"/>'#13#10 +
    '    <RFLAGS value=""/>'#13#10 +
    '    <AFLAGS value="/mx /w2 /zd"/>'#13#10 +
    '    <LFLAGS value="-D&quot;&quot; -ap -Tpe -x -Gn -v"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </OPTIONS>'#13#10 +
    '  <LINKER>'#13#10 +
    '    <ALLOBJ value="c0x32.obj $(OBJFILES)"/>'#13#10 +
    '    <ALLRES value="$(RESFILES)"/>'#13#10 +
    '    <ALLLIB value="$(LIBFILES) $(LIBRARIES) import32.lib cw32mt.lib"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </LINKER>'#13#10 +
    '  <FILELIST>'#13#10 +
    '      <FILE FILENAME="' + ProjName + '.cpp" FORMNAME="" UNITNAME="' + ProjName +
      '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
    '  </FILELIST>'#13#10 +
    '  <BUILDTOOLS>'#13#10 +
    '  </BUILDTOOLS>'#13#10 +
    '</PROJECT>'#13#10;
end;

function CppConsoleMain: string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#pragma hdrstop'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#pragma argsused'#13#10 +
    'int main(int argc, char* argv[])'#13#10 +
    '{'#13#10 +
    '  return 0;'#13#10 +
    '}'#13#10 +
    '//---------------------------------------------------------------------------'#13#10;
end;

{ a DLL: c0d32.obj, the VCL packages and the DLL target }
function CppDllBpr(const ProjName: string): string;
begin
  Result :=
    '<?xml version=''1.0'' encoding=''utf-8'' ?>'#13#10 +
    '<!-- C++Builder XML Project - made by RAD Studio -->'#13#10 +
    '<PROJECT>'#13#10 +
    '  <MACROS>'#13#10 +
    '    <VERSION value="BCB.06.00"/>'#13#10 +
    '    <PROJECT value="' + ProjName + '.dll"/>'#13#10 +
    '    <OBJFILES value="' + ProjName + '.obj"/>'#13#10 +
    '    <RESFILES value="' + ProjName + '.res"/>'#13#10 +
    '    <IDLFILES value=""/>'#13#10 +
    '    <IDLGENFILES value=""/>'#13#10 +
    '    <DEFFILE value=""/>'#13#10 +
    '    <RESDEPEN value="$(RESFILES)"/>'#13#10 +
    '    <LIBFILES value=""/>'#13#10 +
    '    <LIBRARIES value=""/>'#13#10 +
    '    <SPARELIBS value="vcl.lib rtl.lib"/>'#13#10 +
    '    <PACKAGES value="vcl.bpi rtl.bpi"/>'#13#10 +
    '    <PATHCPP value=".;"/>'#13#10 +
    '    <PATHPAS value=".;"/>'#13#10 +
    '    <PATHRC value=".;"/>'#13#10 +
    '    <PATHASM value=".;"/>'#13#10 +
    '    <DEBUGLIBPATH value="$(BCB)\lib\debug"/>'#13#10 +
    '    <RELEASELIBPATH value="$(BCB)\lib\release"/>'#13#10 +
    '    <LINKER value="ilink32"/>'#13#10 +
    '    <USERDEFINES value="_DEBUG"/>'#13#10 +
    '    <SYSDEFINES value="_RTLDLL;NO_STRICT;USEPACKAGES"/>'#13#10 +
    '    <MAINSOURCE value="' + ProjName + '.cpp"/>'#13#10 +
    '    <INCLUDEPATH value="$(BCB)\include;$(BCB)\include\vcl"/>'#13#10 +
    '    <LIBPATH value="$(BCB)\lib\obj;$(BCB)\lib\release"/>'#13#10 +
    '    <WARNINGS value="-w-par"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </MACROS>'#13#10 +
    '  <OPTIONS>'#13#10 +
    '    <IDLCFLAGS value="-src_suffix cpp -I$(BCB)\include -I$(BCB)\include\vcl -boa"/>'#13#10 +
    '    <CFLAG1 value="-WD -Od -Hc -Vx -Ve -X- -r- -a8 -b- -k -y -v -vi- -c -tWM"/>'#13#10 +
    '    <PFLAGS value="-$YD -$W -$O- -$A8 -v -JPHNE -M"/>'#13#10 +
    '    <RFLAGS value=""/>'#13#10 +
    '    <AFLAGS value="/mx /w2 /zd"/>'#13#10 +
    '    <LFLAGS value="-D&quot;&quot; -aa -Tpd -x -Gn -v"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </OPTIONS>'#13#10 +
    '  <LINKER>'#13#10 +
    '    <ALLOBJ value="c0d32.obj $(PACKAGES) Memmgr.Lib sysinit.obj $(OBJFILES)"/>'#13#10 +
    '    <ALLRES value="$(RESFILES)"/>'#13#10 +
    '    <ALLLIB value="$(LIBFILES) $(LIBRARIES) import32.lib cp32mti.lib"/>'#13#10 +
    '    <OTHERFILES value=""/>'#13#10 +
    '  </LINKER>'#13#10 +
    '  <FILELIST>'#13#10 +
    '      <FILE FILENAME="' + ProjName + '.cpp" FORMNAME="" UNITNAME="' + ProjName +
      '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
    '  </FILELIST>'#13#10 +
    '  <BUILDTOOLS>'#13#10 +
    '  </BUILDTOOLS>'#13#10 +
    '</PROJECT>'#13#10;
end;

function CppDllMain: string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#pragma argsused'#13#10 +
    'int WINAPI DllEntryPoint(HINSTANCE hinst, unsigned long reason, void* lpReserved)'#13#10 +
    '{'#13#10 +
    '  return 1;'#13#10 +
    '}'#13#10 +
    '//---------------------------------------------------------------------------'#13#10;
end;

function CppDataModuleHeader(const UnitName, ModuleName, ClassName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#ifndef ' + UnitName + 'H'#13#10 +
    '#define ' + UnitName + 'H'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#include <Classes.hpp>'#13#10 +
    '#include <Controls.hpp>'#13#10 +
    '#include <StdCtrls.hpp>'#13#10 +
    '#include <Forms.hpp>'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'class ' + ClassName + ' : public TDataModule'#13#10 +
    '{'#13#10 +
    '__published:'#9'// IDE-managed Components'#13#10 +
    'private:'#9'// User declarations'#13#10 +
    'public:'#9#9'// User declarations'#13#10 +
    '  __fastcall ' + ClassName + '(TComponent* Owner);'#13#10 +
    '};'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'extern PACKAGE ' + ClassName + ' *' + ModuleName + ';'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#endif'#13#10;
end;

function CppDataModuleSource(const UnitName, ModuleName, ClassName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    ''#13#10 +
    '#include "' + UnitName + '.h"'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '#pragma package(smart_init)'#13#10 +
    '#pragma resource "*.dfm"'#13#10 +
    ClassName + ' *' + ModuleName + ';'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    '__fastcall ' + ClassName + '::' + ClassName + '(TComponent* Owner)'#13#10 +
    '  : TDataModule(Owner)'#13#10 +
    '{'#13#10 +
    '}'#13#10 +
    '//---------------------------------------------------------------------------'#13#10;
end;

function CppDataModuleDfm(const ModuleName, ClassName: string): string;
begin
  Result :=
    'object ' + ModuleName + ': ' + ClassName + #13#10 +
    '  OldCreateOrder = False'#13#10 +
    '  Height = 150'#13#10 +
    '  Width = 250'#13#10 +
    'end'#13#10;
end;

procedure WriteText(const FileName, Text: string);
var
  Bytes: string;
  Lost: Boolean;
begin
  { bcc32 reads a source in the system code page: written so, as C++Builder's IDE writes its
    sources (the templates' text is D6 Studio's, UTF-8) }
  Bytes := FromWide(ToWide(Text, CP_UTF8), SystemEncoding.CodePage, Lost);
  WriteFileU(FileName, Bytes);
end;

procedure WriteCppApplication(const Dir, ProjName, UnitName, FormName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + ProjName + '.bpr', CppProjectBpr(ProjName, UnitName));
  WriteText(D + ProjName + '.cpp', CppMainSource(ProjName, UnitName, FormName));
  WriteText(D + UnitName + '.h', CppUnitHeader(UnitName, FormName, 'T' + FormName));
  WriteText(D + UnitName + '.cpp', CppUnitSource(UnitName, FormName, 'T' + FormName));
  WriteText(D + UnitName + '.dfm', CppFormDfm(FormName, 'T' + FormName));
end;

{ the project source of an Android VCL project: int main() with Application->Initialize/CreateForm/Run (the
  Activity calls main()I), and USEFORM naming the form unit - not C++Builder's WINAPI WinMain }
function CppAndroidMainSource(const ProjName, UnitName, FormName: string): string;
begin
  Result :=
    '//---------------------------------------------------------------------------'#13#10 +
    ''#13#10 +
    '#include <vcl.h>'#13#10 +
    '#pragma hdrstop'#13#10 +
    ''#13#10 +
    'USERES("' + ProjName + '.res");'#13#10 +
    'USEFORM("' + UnitName + '.cpp", ' + FormName + ');'#13#10 +
    '//---------------------------------------------------------------------------'#13#10 +
    'int main()'#13#10 +
    '{'#13#10 +
    '  Application->Initialize();'#13#10 +
    '  Application->CreateForm(__classid(T' + FormName + '), &' + FormName + ');'#13#10 +
    '  Application->Run();'#13#10 +
    '  return 0;'#13#10 +
    '}'#13#10;
end;

procedure WriteCppAndroidVclApplication(const Dir, ProjName, UnitName, FormName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + ProjName + '.bpr', CppProjectBpr(ProjName, UnitName));
  WriteText(D + ProjName + '.cpp', CppAndroidMainSource(ProjName, UnitName, FormName));
  WriteText(D + UnitName + '.h', CppUnitHeader(UnitName, FormName, 'T' + FormName));
  WriteText(D + UnitName + '.cpp', CppUnitSource(UnitName, FormName, 'T' + FormName));
  WriteText(D + UnitName + '.dfm', CppFormDfm(FormName, 'T' + FormName, True));
end;

{ writes <Dir><ProjName>.bpr: a C++Builder project whose main source is <ProjName>.cpp - the C++ Android form
  program SdDroidForms writes - and whose form is <ProjName>.dfm, which an Android Target platform builds from;
  what New Items' C++ Android Application saves }
procedure WriteCppAndroidProject(const Dir, ProjName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + ProjName + '.bpr', CppAndroidProjectBpr(ProjName));
end;

procedure WriteCppFormUnit(const Dir, UnitName, FormName, ClassName: string; Phone: Boolean);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + UnitName + '.h', CppUnitHeader(UnitName, FormName, ClassName));
  WriteText(D + UnitName + '.cpp', CppUnitSource(UnitName, FormName, ClassName));
  WriteText(D + UnitName + '.dfm', CppFormDfm(FormName, ClassName, Phone));
end;

procedure WriteCppPlainUnit(const Dir, UnitName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + UnitName + '.h', CppPlainHeader(UnitName));
  WriteText(D + UnitName + '.cpp', CppPlainSource(UnitName));
end;

procedure WriteCppConsoleApplication(const Dir, ProjName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + ProjName + '.bpr', CppConsoleBpr(ProjName));
  WriteText(D + ProjName + '.cpp', CppConsoleMain);
end;

procedure WriteCppDllApplication(const Dir, ProjName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + ProjName + '.bpr', CppDllBpr(ProjName));
  WriteText(D + ProjName + '.cpp', CppDllMain);
end;

procedure WriteCppDataModuleUnit(const Dir, UnitName, ModuleName, ClassName: string);
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  ForceDirectories(D);
  WriteText(D + UnitName + '.h', CppDataModuleHeader(UnitName, ModuleName, ClassName));
  WriteText(D + UnitName + '.cpp', CppDataModuleSource(UnitName, ModuleName, ClassName));
  WriteText(D + UnitName + '.dfm', CppDataModuleDfm(ModuleName, ClassName));
end;

{ the .bpr text with Item added to the macro Name's value (space-separated), once }
function CppMacroAppend(const Text: string; const Name, Item: string): string;
var
  A, B: Integer;
  Old: string;
begin
  Result := Text;
  A := Pos(UpperCase('<' + Name + ' value="'), UpperCase(Result));
  if A = 0 then Exit;
  Inc(A, Length(Name) + 9);
  B := A;
  while (B <= Length(Result)) and (Result[B] <> '"') do Inc(B);
  Old := Copy(Result, A, B - A);
  if Pos(LowerCase(Item), LowerCase(Old)) > 0 then Exit;
  if Old = '' then
    Result := Copy(Result, 1, A - 1) + Item + Copy(Result, B, MaxInt)
  else
    Result := Copy(Result, 1, B - 1) + ' ' + Item + Copy(Result, B, MaxInt);
end;

{ the .bpr text without Item in the macro Name's value }
function CppMacroDrop(const Text: string; const Name, Item: string): string;
var
  A, B: Integer;
  Value: string;
begin
  Result := Text;
  A := Pos(UpperCase('<' + Name + ' value="'), UpperCase(Result));
  if A = 0 then Exit;
  Inc(A, Length(Name) + 9);
  B := A;
  while (B <= Length(Result)) and (Result[B] <> '"') do Inc(B);
  Value := ' ' + Copy(Result, A, B - A) + ' ';
  if Pos(' ' + LowerCase(Item) + ' ', LowerCase(Value)) = 0 then Exit;
  Value := Trim(StringReplace(Value, ' ' + LowerCase(Item) + ' ', ' ', [rfReplaceAll, rfIgnoreCase]));
  Result := Copy(Result, 1, A - 1) + Value + Copy(Result, B, MaxInt);
end;

{ the .bpr text without the FILELIST <FILE> line of RelName }
function CppFileLineDrop(const Text, RelName: string): string;
var
  P, Q, R: Integer;
begin
  Result := Text;
  P := Pos(UpperCase('FILENAME="' + RelName + '"'), UpperCase(Result));
  if P = 0 then Exit;
  Q := P;
  while (Q > 1) and (Result[Q - 1] <> #10) do Dec(Q);
  R := P;
  while (R <= Length(Result)) and (Result[R] <> #10) and (Result[R] <> #13) do Inc(R);
  if (R <= Length(Result)) and (Result[R] = #13) then Inc(R);
  if (R <= Length(Result)) and (Result[R] = #10) then Inc(R);
  Delete(Result, Q, R - Q);
end;

function CppBprAddUnit(const Text, UnitName, FormName: string;
  const RelFile: string = ''): string;
var
  S, Entry, Rel: string;
  I: Integer;
begin
  S := Text;
  if RelFile = '' then Rel := UnitName + '.cpp' else Rel := RelFile;
  S := CppMacroAppend(S, 'OBJFILES', ChangeFileExt(Rel, '.obj'));
  if FormName <> '' then S := CppMacroAppend(S, 'RESDEPEN', ChangeFileExt(Rel, '.dfm'));
  Entry := '      <FILE FILENAME="' + Rel + '" FORMNAME="' + FormName +
    '" UNITNAME="' + UnitName + '" CONTAINERID="CCompiler" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10;
  I := Pos('</FILELIST>', UpperCase(S));
  if (I > 0) and (Pos(UpperCase('FILENAME="' + Rel + '"'), UpperCase(S)) = 0) then
    S := Copy(S, 1, I - 1) + Entry + Copy(S, I, MaxInt);
  Result := S;
end;

function CppBprRemoveUnit(const Text, RelFile: string): string;
begin
  Result := CppFileLineDrop(
    CppMacroDrop(CppMacroDrop(Text, 'OBJFILES', ChangeFileExt(RelFile, '.obj')),
      'RESDEPEN', ChangeFileExt(RelFile, '.dfm')),
    RelFile);
end;

{ a resource script of the project: its .res after RESFILES (ALLRES is
  $(RESFILES), so the linker takes it) and the ResTool <FILE> line }
function CppBprAddRes(const Text, RelRes: string): string;
var
  S: string;
  I: Integer;
begin
  S := CppMacroAppend(Text, 'RESFILES', RelRes);
  if Pos(UpperCase('FILENAME="' + RelRes + '"'), UpperCase(S)) = 0 then
  begin
    I := Pos('</FILELIST>', UpperCase(S));
    if I > 0 then
      S := Copy(S, 1, I - 1) + '      <FILE FILENAME="' + RelRes + '" FORMNAME="" UNITNAME="' +
        ExtractFileName(RelRes) + '" CONTAINERID="ResTool" DESIGNCLASS="" LOCALCOMMAND=""/>'#13#10 +
        Copy(S, I, MaxInt);
  end;
  Result := S;
end;

function CppBprRemoveRes(const Text, RelRes: string): string;
begin
  Result := CppFileLineDrop(CppMacroDrop(Text, 'RESFILES', RelRes), RelRes);
end;

end.