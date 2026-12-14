{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdStack;

{ D6 Studio - Indy 9's stack for Android programs: GStack's local addresses and lookups on AndroidNet, EIdSocketError
  with WinSock's code }

interface

uses
  SysUtils, Classes, IdException, AndroidNet;

type
  EIdSocketError = class(EIdException)
  private
    FLastError: Integer;
  public
    { the error AErr with WinSock's text ('' AMsg: Indy's message of it) }
    constructor CreateError(const AErr: Integer; const AMsg: string);
    property LastError: Integer read FLastError;
  end;

  TIdStack = class
  private
    FLocalAddresses: TStringList;
    function GetLocalAddress: string;
    function GetLocalAddresses: TStrings;
    function GetLocalName: string;
  public
    constructor Create;
    destructor Destroy; override;
    { AHost's address, looked up; EIdSocketError when it has none }
    function ResolveHost(const AHost: string): string;
    function WSGetHostByName(const AHostName: string): string;
    { a number between the host's and the network's byte order }
    function WSHToNs(AHostShort: Word): Word;
    function WSNToHs(ANetShort: Word): Word;
    function WSHToNl(AHostLong: LongWord): LongWord;
    function WSNToHL(ANetLong: LongWord): LongWord;
    procedure RaiseSocketError(const AErr: Integer);
    property LocalAddress: string read GetLocalAddress;
    property LocalAddresses: TStrings read GetLocalAddresses;
    property LocalName: string read GetLocalName;
  end;

var
  GStack: TIdStack;

{ Indy's message of a WinSock error }
function IdSocketErrorText(Code: Integer): string;

implementation

function IdSocketErrorText(Code: Integer): string;
begin
  Result := Format('Socket Error # %d'#13#10'%s', [Code, NetErrorText(Code)]);
end;

constructor EIdSocketError.CreateError(const AErr: Integer; const AMsg: string);
begin
  if AMsg = '' then inherited Create(IdSocketErrorText(AErr)) else inherited Create(AMsg);
  FLastError := AErr;
end;

constructor TIdStack.Create;
begin
  inherited Create;
  FLocalAddresses := TStringList.Create;
end;

destructor TIdStack.Destroy;
begin
  FLocalAddresses.Free;
  inherited Destroy;
end;

function TIdStack.GetLocalAddress: string;
begin
  Result := NetLocalAddress;
end;

function TIdStack.GetLocalAddresses: TStrings;
begin
  NetLocalAddresses(FLocalAddresses);
  Result := FLocalAddresses;
end;

function TIdStack.GetLocalName: string;
begin
  Result := 'localhost';
end;

function TIdStack.ResolveHost(const AHost: string): string;
begin
  Result := NetResolve(AHost);
  if Result = '' then RaiseSocketError(WSAHOST_NOT_FOUND);
end;

function TIdStack.WSGetHostByName(const AHostName: string): string;
begin
  Result := ResolveHost(AHostName);
end;

function TIdStack.WSHToNs(AHostShort: Word): Word;
begin
  Result := ((AHostShort and $FF) shl 8) or ((AHostShort shr 8) and $FF);
end;

function TIdStack.WSNToHs(ANetShort: Word): Word;
begin
  Result := WSHToNs(ANetShort);
end;

function TIdStack.WSHToNl(AHostLong: LongWord): LongWord;
begin
  Result := ((AHostLong and $FF) shl 24) or (((AHostLong shr 8) and $FF) shl 16) or
    (((AHostLong shr 16) and $FF) shl 8) or ((AHostLong shr 24) and $FF);
end;

function TIdStack.WSNToHL(ANetLong: LongWord): LongWord;
begin
  Result := WSHToNl(ANetLong);
end;

procedure TIdStack.RaiseSocketError(const AErr: Integer);
begin
  raise EIdSocketError.CreateError(AErr, '');
end;

initialization
  GStack := TIdStack.Create;
end.
