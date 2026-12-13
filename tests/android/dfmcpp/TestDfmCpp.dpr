program TestDfmCpp;
{$APPTYPE CONSOLE}
{ F6.2 device-free check: DfmLoaderTextCpp turns a form's .dfm text into a C++ _DfmLoad method. It must name the method
  for the root's class, set the root's properties, make each component with new <Class>(this), name it, parent it and
  set its properties, and keep the C++ string quoting. Prints "DFM->CPP OK" on success. }
uses
  SysUtils, Classes, SdDroidForms;

const
  Dfm =
    'object Form1: TForm1'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Width = 320'#13#10 +
    '  Height = 240'#13#10 +
    '  Caption = ''Hello'''#13#10 +
    '  OnCreate = FormCreate'#13#10 +
    '  object Button1: TButton'#13#10 +
    '    Left = 8'#13#10 +
    '    Top = 8'#13#10 +
    '    Width = 100'#13#10 +
    '    Height = 25'#13#10 +
    '    Caption = ''OK'''#13#10 +
    '    OnClick = Button1Click'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

var
  FormClass, Err: string;
  Code: string;
  Assets: TStringList;
  I, Fails: Integer;

  procedure Want(const Sub: string);
  begin
    if Pos(Sub, Code) = 0 then
    begin
      Writeln('  MISSING: ', Sub);
      Inc(Fails);
    end;
  end;

begin
  Assets := TStringList.Create;
  try
    Fails := 0;
    Code := DfmLoaderTextCpp(Dfm, Assets, FormClass, Err);
    Writeln('FormClass=', FormClass, '  Err=', Err);
    Writeln('---- generated C++ ----');
    Writeln(Code);
    Writeln('-----------------------');
    if Err <> '' then begin Writeln('ERROR: ', Err); Halt(1); end;
    Want('void TForm1::_DfmLoad()');
    Want('Caption = "Hello";');
    Want('OnCreate = FormCreate;');
    Want('Button1 = new TButton(this);');
    Want('Button1.Name = "Button1";');
    Want('Button1.Parent = this;');
    Want('Button1.Caption = "OK";');
    Want('Button1.OnClick = Button1Click;');
    Want('ClientWidth =');
    Want('ClientHeight =');
    if Fails = 0 then Writeln('DFM->CPP OK') else begin Writeln('DFM->CPP BAD (', Fails, ')'); Halt(1); end;
  finally
    Assets.Free;
  end;
end.
