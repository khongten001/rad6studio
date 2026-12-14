{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdPanels;

{ D6 Studio - the panels of the IDE's own forms that hold other windows (the main window's tool row,
  dock site and centre, a page's design panel). The VCL gives a panel's window class CS_HREDRAW and
  CS_VREDRAW: every change of its size repainted all of it and everything inside it - a step of a
  splitter's drag repainted the code page and its bars whole. These panels repaint only what a new
  size uncovers, as D6 Studio's own controls do (SdUI's TSdControl).

  A form unit lists this unit last in its interface's uses clause: its .dfm's TPanel objects are then
  made as this class (the reader takes the class of the form's published field), while the .dfm and
  Delphi 7's designer see a standard TPanel. Units are not used through another unit, so the class
  goes no further than the units that list it. A panel whose painting follows its size (a caption
  in its middle) keeps ExtCtrls' TPanel: it is no panel of these forms. }

interface

uses
  Windows, SysUtils, Controls, ExtCtrls;

type
  TPanel = class(ExtCtrls.TPanel)
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  end;

implementation

{ a window class of its own: the panels of other forms keep the VCL's TPanel class with its styles }
procedure TPanel.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  StrCopy(Params.WinClassName, 'TSdPanel');
  with Params.WindowClass do style := style and not (CS_HREDRAW or CS_VREDRAW);
end;

end.
