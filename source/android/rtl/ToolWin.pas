{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit ToolWin;

{ D6 Studio's ToolWin for Android programs: Delphi 7's TToolWindow, the base of TToolBar, with its edges - where a
  line is drawn (EdgeBorders); EdgeInner and EdgeOuter are kept, as a touch screen draws no raised or lowered edges. }

interface

uses
  Classes, Controls;

type
  TEdgeBorder = (ebLeft, ebTop, ebRight, ebBottom);
  TEdgeBorders = set of TEdgeBorder;
  TEdgeStyle = (esNone, esRaised, esLowered);

  TToolWindow = class(TWinControl)
  private
    FEdgeBorders: TEdgeBorders;
    FEdgeInner, FEdgeOuter: TEdgeStyle;
  public
    constructor Create(AOwner: TComponent); override;
    property EdgeBorders: TEdgeBorders read FEdgeBorders write FEdgeBorders;
    property EdgeInner: TEdgeStyle read FEdgeInner write FEdgeInner;
    property EdgeOuter: TEdgeStyle read FEdgeOuter write FEdgeOuter;
  end;

implementation

constructor TToolWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEdgeBorders := [ebTop];
  FEdgeInner := esRaised;
  FEdgeOuter := esLowered;
end;

end.