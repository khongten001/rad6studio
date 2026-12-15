{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit OleCtrls;

{ D6 Studio - the base of Delphi 7's ActiveX controls, whose unit Delphi 7 adds to a form's uses clause with one of them
  (TWebBrowser): no ActiveX on Android, TOleControl a control of the runtime's }

interface

uses
  Controls;

type
  TOleControl = class(TWinControl)
  end;

implementation

end.