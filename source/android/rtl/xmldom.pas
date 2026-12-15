{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit xmldom;

{ Android's part of Delphi 7's xmldom: the names XMLIntf and XMLDoc use - DOMString, the error of a text that is no XML,
  the DOM's node and document. On Android the documents of XMLDoc hold their nodes themselves: there is no DOM vendor,
  and IDOMNode / IDOMDocument have nothing of their own (an XML node's DOMNode is nil). }

interface

uses
  SysUtils;

type
  DOMString = WideString;

  IDOMNode = interface
    ['{613A6538-A9DC-11D4-8B91-00C04F60B2DD}']
  end;

  IDOMDocument = interface(IDOMNode)
    ['{613A6545-A9DC-11D4-8B91-00C04F60B2DD}']
  end;

  { a text read as XML that is not: where (Line, LinePos, FilePos) and why (Reason) }
  EDOMParseError = class(Exception)
  private
    FErrorCode: Integer;
    FReason, FSrcText, FURL: DOMString;
    FLine, FLinePos, FFilePos: Integer;
  public
    constructor CreateParse(const AReason, ASrcText: DOMString; ALine, ALinePos, AFilePos: Integer; const Msg: string);
    property ErrorCode: Integer read FErrorCode;
    property URL: DOMString read FURL;
    property Reason: DOMString read FReason;
    property SrcText: DOMString read FSrcText;
    property Line: Integer read FLine;
    property LinePos: Integer read FLinePos;
    property FilePos: Integer read FFilePos;
  end;

  TAsyncEventHandler = procedure(Sender: TObject; AsyncLoadState: Integer) of object;

implementation

constructor EDOMParseError.CreateParse(const AReason, ASrcText: DOMString; ALine, ALinePos, AFilePos: Integer;
  const Msg: string);
begin
  inherited Create(Msg);
  FErrorCode := -1072896659;
  FReason := AReason;
  FSrcText := ASrcText;
  FLine := ALine;
  FLinePos := ALinePos;
  FFilePos := AFilePos;
end;

end.
