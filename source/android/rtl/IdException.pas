{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdException;

{ D6 Studio - Indy 9's exceptions for Android programs }

interface

uses
  SysUtils;

type
  EIdException = class(Exception);
  TClassIdException = class of EIdException;
  { an exception Indy's servers expect - the peer closing the connection among them }
  EIdSilentException = class(EIdException);
  EIdConnClosedGracefully = class(EIdSilentException);
  EIdClosedSocket = class(EIdException);
  EIdReadTimeout = class(EIdException);
  EIdAlreadyConnected = class(EIdException);
  EIdCouldNotBindSocket = class(EIdException);

  { a protocol's error reply: its code and text }
  EIdProtocolReplyError = class(EIdException)
  protected
    FReplyErrorCode: Integer;
  public
    constructor CreateError(const AErrCode: Integer; const AReplyMessage: string);
    property ReplyErrorCode: Integer read FReplyErrorCode;
  end;

implementation

constructor EIdProtocolReplyError.CreateError(const AErrCode: Integer; const AReplyMessage: string);
begin
  inherited Create(AReplyMessage);
  FReplyErrorCode := AErrCode;
end;

end.
