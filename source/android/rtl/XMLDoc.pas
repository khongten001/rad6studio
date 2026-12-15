{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit XMLDoc;

{ Delphi 7's TXMLDocument and its nodes on Android, without a DOM vendor: a document holds its nodes itself, reads its
  text with a parser of its own and writes it as Delphi 7's default vendor, MSXML, does - the whitespace between the
  elements of a text read is not kept as nodes (poPreserveWhiteSpace keeps it) but written again as a line break and
  tabs; attributes in double quotes, an element without children as <name/>; the prolog's encoding kept. Delphi 7's
  behaviour around it is kept: the nodes asked for by name made (doNodeAutoCreate), Null for a missing attribute
  (doAttrNull), the line breaks and indents doNodeAutoIndent inserts, the prolog's version, encoding and standalone,
  FormatXMLData, LoadXMLDocument, LoadXMLData, NewXMLDocument. Files are read as UTF-8 (a byte-order mark taken off)
  or ISO-8859-1 / windows-1252 when their prolog says so, and written the same way. }

interface

uses
  SysUtils, Classes, Variants, xmldom, XMLIntf;

type
  TXMLDocument = class;
  TXMLNode = class;

  TNodeChange = (ncUpdateValue, ncInsertChild, ncRemoveChild, ncAddAttribute, ncRemoveAttribute);
  TNodeChangeEvent = procedure(const Node: IXMLNode; ChangeType: TNodeChange) of object;

  { the object behind a node's interface }
  IXMLNodeAccess = interface
    ['{395950C4-7E5D-11D4-83DA-00C04F60B2DD}']
    function GetNodeObject: TXMLNode;
  end;

  { a node's children or attributes }
  TXMLNodeList = class(TInterfacedObject, IXMLNodeList)
  private
    FOwner: TXMLNode;
    FList: TList;               // TXMLNode
    FAttrs: Boolean;
    FUpdateCount: Integer;
    function Item(I: Integer): TXMLNode;
    function InternalInsert(Index: Integer; Node: TXMLNode): Integer;
    procedure InsertFormatting(Depth, Index: Integer; Break: Boolean);
  public
    constructor Create(AOwner: TXMLNode; Attrs: Boolean);
    destructor Destroy; override;
    function GetCount: Integer;
    function GetNode(const IndexOrName: OleVariant): IXMLNode;
    function GetUpdateCount: Integer;
    function Add(const Node: IXMLNode): Integer;
    procedure BeginUpdate;
    procedure Clear;
    function Delete(const Index: Integer): Integer; overload;
    function Delete(const Name: DOMString): Integer; overload;
    function Delete(const Name, NamespaceURI: DOMString): Integer; overload;
    procedure EndUpdate;
    function First: IXMLNode;
    function FindNode(NodeName: DOMString): IXMLNode; overload;
    function FindNode(NodeName, NamespaceURI: DOMString): IXMLNode; overload;
    function FindSibling(const Node: IXMLNode; Delta: Integer): IXMLNode;
    function Get(Index: Integer): IXMLNode;
    function IndexOf(const Node: IXMLNode): Integer; overload;
    function IndexOf(const Name: DOMString): Integer; overload;
    function IndexOf(const Name, NamespaceURI: DOMString): Integer; overload;
    procedure Insert(Index: Integer; const Node: IXMLNode);
    function Last: IXMLNode;
    function Remove(const Node: IXMLNode): Integer;
    function ReplaceNode(const OldNode, NewNode: IXMLNode): IXMLNode;
    property Count: Integer read GetCount;
    property Nodes[const IndexOrName: OleVariant]: IXMLNode read GetNode; default;
  end;

  TXMLNode = class(TInterfacedObject, IXMLNode, IXMLNodeAccess)
  private
    FNodeType: TNodeType;
    FName: string;
    FValue: string;
    FNamespace: string;
    FNamespaceSet: Boolean;     // FNamespace given when the node was made, else found by its prefix
    FParent: TXMLNode;
    FElement: TXMLNode;         // an attribute's element
    FDocument: TXMLDocument;
    FChildren: TXMLNodeList;
    FAttributes: TXMLNodeList;
    FReadOnly: Boolean;
    { MSXML's whitespace of a text read: a line break and indent after the start tag, after this node }
    FWsFirst, FWsAfter: Boolean;
    function Children: TXMLNodeList;
    function Attrs: TXMLNodeList;
    procedure CheckTextNode;
    procedure CheckElement;
    procedure DoNodeChange(ChangeType: TNodeChange; BeforeOperation: Boolean);
    function FindAttr(const Name: string): TXMLNode;
    function InternalAddChild(const NodeName, NamespaceURI: DOMString; Index: Integer): IXMLNode;
    function GetPrefixedName(const Name, NamespaceURI: DOMString): DOMString;
    function Duplicate(Deep: Boolean; Parent: TXMLNode): TXMLNode;
  public
    constructor Create(ANodeType: TNodeType; const AName, AValue: string; ADocument: TXMLDocument);
    destructor Destroy; override;
    function GetNodeObject: TXMLNode;
    function GetAttribute(const AttrName: DOMString): OleVariant;
    function GetAttributeNodes: IXMLNodeList;
    function GetChildNodes: IXMLNodeList;
    function GetChildValue(const IndexOrName: OleVariant): OleVariant;
    function GetCollection: IXMLNodeCollection;
    function GetDOMNode: IDOMNode;
    function GetHasChildNodes: Boolean;
    function GetIsTextElement: Boolean;
    function GetLocalName: DOMString;
    function GetNamespaceURI: DOMString;
    function GetNodeName: DOMString;
    function GetNodeType: TNodeType;
    function GetNodeValue: OleVariant;
    function GetOwnerDocument: IXMLDocument;
    function GetParentNode: IXMLNode;
    function GetPrefix: DOMString;
    function GetReadOnly: Boolean;
    function GetText: DOMString;
    function GetXML: DOMString;
    procedure SetAttribute(const AttrName: DOMString; const Value: OleVariant);
    procedure SetChildValue(const IndexOrName: OleVariant; const Value: OleVariant);
    procedure SetNodeValue(const Value: OleVariant);
    procedure SetReadOnly(const Value: Boolean);
    procedure SetText(const Value: DOMString);
    function AddChild(const TagName: DOMString; Index: Integer = -1): IXMLNode; overload;
    function AddChild(const TagName, NamespaceURI: DOMString; GenPrefix: Boolean = False;
      Index: Integer = -1): IXMLNode; overload;
    function CloneNode(Deep: Boolean): IXMLNode;
    procedure DeclareNamespace(const Prefix, URI: DOMString);
    function FindNamespaceURI(const TagOrPrefix: DOMString): DOMString;
    function FindNamespaceDecl(const NamespaceURI: DOMString): IXMLNode;
    function GetAttributeNS(const AttrName, NamespaceURI: DOMString): OleVariant;
    function HasAttribute(const Name: DOMString): Boolean; overload;
    function HasAttribute(const Name, NamespaceURI: DOMString): Boolean; overload;
    function NextSibling: IXMLNode;
    procedure Normalize;
    function PreviousSibling: IXMLNode;
    procedure Resync;
    procedure SetAttributeNS(const AttrName, NamespaceURI: DOMString; const Value: OleVariant);
    { how deep the node lies: 0 the document, 1 its children ... }
    function NestingLevel: Integer;
    property ParentNode: IXMLNode read GetParentNode;
    property NodeType: TNodeType read GetNodeType;
  end;

  TXMLDocument = class(TComponent, IXMLDocument)
  private
    FDocNode: TXMLNode;         // the document's node: nil while it is not active
    FFileName: string;
    FXMLStrings: TStringList;
    FXMLData: string;
    FHasData: Boolean;
    FSrcStream: TStream;
    FFromStrings: Boolean;      // the document was read from XML (Refresh reads it again)
    FStringsRead: Boolean;      // XML holds the document's text as it is
    FOptions: TXMLDocOptions;
    FParseOptions: TParseOptions;
    FNodeIndentStr: string;
    FModified: Integer;
    FPrefixID: Integer;
    FStreamedActive: Boolean;
    FVendor: string;
    FBeforeOpen, FAfterOpen, FBeforeClose, FAfterClose: TNotifyEvent;
    FBeforeNodeChange, FAfterNodeChange: TNodeChangeEvent;
    FOnAsyncLoad: TAsyncEventHandler;
    procedure LoadData;
    procedure ReleaseDoc;
    procedure CheckActive;
    procedure SetXMLStrings(const Value: string);
    procedure XMLStringsChange(Sender: TObject);
    function PrologNode: TXMLNode;
    function PrologValue(const Item: string): string;
    procedure SetPrologValue(const Item, Value: string);
    function Encoded(const Text: string): TBytes;
  protected
    procedure Loaded; override;
    procedure DoNodeChange(const Node: IXMLNode; ChangeType: TNodeChange; BeforeOperation: Boolean);
  public
    constructor Create(AOwner: TComponent); overload; override;
    constructor Create(const AFileName: DOMString); overload;
    destructor Destroy; override;
    function GetActive: Boolean;
    function GetAsyncLoadState: Integer;
    function GetChildNodes: IXMLNodeList;
    function GetDocumentElement: IXMLNode;
    function GetDocumentNode: IXMLNode;
    function GetDOMDocument: IDOMDocument;
    function GetEncoding: DOMString;
    function GetFileName: DOMString;
    function GetModified: Boolean;
    function GetNodeIndentStr: DOMString;
    function GetOptions: TXMLDocOptions;
    function GetParseOptions: TParseOptions;
    function GetSchemaRef: DOMString;
    function GetStandAlone: DOMString;
    function GetVersion: DOMString;
    function GetXML: TStrings;
    procedure SetActive(const Value: Boolean);
    procedure SetDocumentElement(const Value: IXMLNode);
    procedure SetDOMDocument(const Value: IDOMDocument);
    procedure SetEncoding(const Value: DOMString);
    procedure SetFileName(const Value: DOMString);
    procedure SetNodeIndentStr(const Value: DOMString);
    procedure SetOptions(const Value: TXMLDocOptions);
    procedure SetParseOptions(const Value: TParseOptions);
    procedure SetStandAlone(const Value: DOMString);
    procedure SetVersion(const Value: DOMString);
    procedure SetXML(const Value: TStrings);
    function AddChild(const TagName: DOMString): IXMLNode; overload;
    function AddChild(const TagName, NamespaceURI: DOMString): IXMLNode; overload;
    function CreateElement(const TagOrData, NamespaceURI: DOMString): IXMLNode;
    function CreateNode(const NameOrData: DOMString; NodeType: TNodeType = ntElement;
      const AddlData: DOMString = ''): IXMLNode;
    function GeneratePrefix(const Node: IXMLNode): DOMString;
    function IsEmptyDoc: Boolean;
    procedure LoadFromFile(const AFileName: DOMString);
    procedure LoadFromStream(const Stream: TStream; EncodingType: TXMLEncodingType = xetUnknown);
    procedure LoadFromXML(const XML: DOMString);
    procedure Refresh;
    procedure Resync;
    procedure SaveToFile(const AFileName: DOMString);
    procedure SaveToStream(const Stream: TStream);
    procedure SaveToXML(var XML: DOMString);
    procedure SetOnAsyncLoad(const Value: TAsyncEventHandler);
    property ChildNodes: IXMLNodeList read GetChildNodes;
    property DocumentElement: IXMLNode read GetDocumentElement write SetDocumentElement;
    property DOMDocument: IDOMDocument read GetDOMDocument write SetDOMDocument;
    property Encoding: DOMString read GetEncoding write SetEncoding;
    property Modified: Boolean read GetModified;
    property Node: IXMLNode read GetDocumentNode;
    property SchemaRef: DOMString read GetSchemaRef;
    property StandAlone: DOMString read GetStandAlone write SetStandAlone;
    property Version: DOMString read GetVersion write SetVersion;
  published
    property Active: Boolean read GetActive write SetActive default False;
    property FileName: DOMString read GetFileName write SetFileName;
    { the vendor's name a form's text holds: no vendor on Android }
    property DOMVendorDesc: string read FVendor write FVendor;
    property NodeIndentStr: DOMString read GetNodeIndentStr write SetNodeIndentStr;
    property Options: TXMLDocOptions read GetOptions write SetOptions;
    property ParseOptions: TParseOptions read GetParseOptions write SetParseOptions default [];
    property XML: TStrings read GetXML write SetXML;
    property BeforeOpen: TNotifyEvent read FBeforeOpen write FBeforeOpen;
    property AfterOpen: TNotifyEvent read FAfterOpen write FAfterOpen;
    property BeforeClose: TNotifyEvent read FBeforeClose write FBeforeClose;
    property AfterClose: TNotifyEvent read FAfterClose write FAfterClose;
    property BeforeNodeChange: TNodeChangeEvent read FBeforeNodeChange write FBeforeNodeChange;
    property AfterNodeChange: TNodeChangeEvent read FAfterNodeChange write FAfterNodeChange;
    property OnAsyncLoad: TAsyncEventHandler read FOnAsyncLoad write SetOnAsyncLoad;
  end;

const
  DefaultNodeIndent = '  ';

function LoadXMLDocument(const FileName: DOMString): IXMLDocument;
function LoadXMLData(const XMLData: DOMString): IXMLDocument;
function NewXMLDocument(Version: DOMString = '1.0'): IXMLDocument;
{ XMLData indented as doNodeAutoIndent indents a document built node by node }
function FormatXMLData(const XMLData: DOMString): DOMString;

implementation

const
  SNotActive = 'No active document';
  SNodeNotFound = 'Node "%s" not found';
  SNoAttributes = 'Attributes are not supported on this node type';
  SInvalidNodeType = 'Invalid node type';
  SNotSingleTextNode = 'Element does not contain a single text node';
  SNodeReadOnly = 'Node is readonly';
  SNoRefresh = 'Refresh is only supported if the FileName or XML properties are set';
  SMissingFileName = 'FileName cannot be blank';
  SXMLNS = 'xmlns';
  SXMLNamespaceURI = 'http://www.w3.org/2000/xmlns/';
  CRLF = #13#10;

procedure XMLDocError(const Msg: string);
begin
  raise EXMLDocError.Create(Msg);
end;

function NodeObject(const Node: IXMLNode): TXMLNode;
begin
  if Node = nil then Result := nil else Result := (Node as IXMLNodeAccess).GetNodeObject;
end;

function IsPrefixed(const Name: string): Boolean;
begin
  Result := Pos(':', Name) > 0;
end;

function ExtractPrefix(const Name: string): string;
begin
  Result := System.Copy(Name, 1, Pos(':', Name) - 1);
end;

function ExtractLocalName(const Name: string): string;
begin
  Result := System.Copy(Name, Pos(':', Name) + 1, MaxInt);
end;

function MakeNodeName(const Prefix, LocalName: string): string;
begin
  if Prefix <> '' then Result := Prefix + ':' + LocalName else Result := LocalName;
end;

{ ---------------------------------------------------------------- writing }

function Escaped(const S: string; Attr: Boolean): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': if Attr then Result := Result + '&quot;' else Result := Result + '"';
    else
      Result := Result + S[I];
    end;
end;

function Tabs(N: Integer): string;
begin
  Result := StringOfChar(#9, N);
end;

{ Node's text as MSXML writes it, Depth its depth under the node written; Prolog: the xml declaration's encoding kept }
function NodeText(Node: TXMLNode; Depth: Integer; Prolog: Boolean): string;
var
  I, J: Integer;
  C: TXMLNode;
  V: string;
begin
  case Node.FNodeType of
    ntElement:
      begin
        Result := '<' + Node.FName;
        if Node.FAttributes <> nil then
          for I := 0 to Node.FAttributes.FList.Count - 1 do
          begin
            C := Node.FAttributes.Item(I);
            Result := Result + ' ' + C.FName + '="' + Escaped(C.FValue, True) + '"';
          end;
        if (Node.FChildren = nil) or (Node.FChildren.FList.Count = 0) then
        begin
          Result := Result + '/>';
          Exit;
        end;
        Result := Result + '>';
        if Node.FWsFirst then Result := Result + CRLF + Tabs(Depth + 1);
        for I := 0 to Node.FChildren.FList.Count - 1 do
        begin
          C := Node.FChildren.Item(I);
          Result := Result + NodeText(C, Depth + 1, Prolog);
          if C.FWsAfter then
            if I < Node.FChildren.FList.Count - 1 then Result := Result + CRLF + Tabs(Depth + 1)
            else Result := Result + CRLF + Tabs(Depth);
        end;
        Result := Result + '</' + Node.FName + '>';
      end;
    ntAttribute: Result := Escaped(Node.FValue, True);
    ntText: Result := Escaped(Node.FValue, False);
    ntCData: Result := '<![CDATA[' + Node.FValue + ']]>';
    ntComment: Result := '<!--' + Node.FValue + '-->';
    ntEntityRef: Result := '&' + Node.FName + ';';
    ntProcessingInstr:
      begin
        V := Node.FValue;
        { a DOMString's prolog has no encoding: the text is UTF-16 }
        if not Prolog and (Node.FName = 'xml') then
        begin
          I := Pos('encoding', V);
          if I > 0 then
          begin
            J := I + 8;
            while (J <= Length(V)) and (V[J] <> '"') and (V[J] <> '''') do Inc(J);
            Inc(J);
            while (J <= Length(V)) and (V[J] <> '"') and (V[J] <> '''') do Inc(J);
            V := TrimRight(System.Copy(V, 1, I - 1)) + System.Copy(V, J + 1, MaxInt);
          end;
        end;
        if V <> '' then Result := '<?' + Node.FName + ' ' + V + '?>' else Result := '<?' + Node.FName + '?>';
      end;
    ntDocType: Result := '<!DOCTYPE ' + Node.FValue + '>';
    ntDocument, ntDocFragment:
      begin
        Result := '';
        if Node.FChildren <> nil then
          for I := 0 to Node.FChildren.FList.Count - 1 do
            Result := Result + NodeText(Node.FChildren.Item(I), 0, Prolog) + CRLF;
      end;
  else
    Result := '';
  end;
end;

{ Item="value" in the prolog's text ('' none) }
function PrologItem(const Prolog, Item: string): string;
var
  I: Integer;
  Q: Char;
begin
  Result := '';
  I := Pos(Item + '=', Prolog);
  if I = 0 then Exit;
  I := I + Length(Item) + 1;
  if I > Length(Prolog) then Exit;
  Q := Prolog[I];
  Inc(I);
  while (I <= Length(Prolog)) and (Prolog[I] <> Q) do
  begin
    Result := Result + Prolog[I];
    Inc(I);
  end;
end;

{ a file's bytes as text: UTF-16 by its byte-order mark, the encoding its prolog names (Java's charsets), else UTF-8 }
function DecodedXML(const B: TBytes): string;
var
  N, I: Integer;
  Head, E: string;
begin
  N := Length(B);
  if (N >= 2) and (B[0] = $FF) and (B[1] = $FE) then
  begin
    Result := JString.Create(B, 2, N - 2, 'UTF-16LE').toString;
    Exit;
  end;
  if (N >= 2) and (B[0] = $FE) and (B[1] = $FF) then
  begin
    Result := JString.Create(B, 2, N - 2, 'UTF-16BE').toString;
    Exit;
  end;
  Head := '';
  I := 0;
  while (I < N) and (I < 200) and (B[I] <> Ord('>')) do
  begin
    Head := Head + Chr(B[I]);
    Inc(I);
  end;
  E := UpperCase(PrologItem(Head, 'encoding'));
  Result := '';
  if (E <> '') and (E <> 'UTF-8') and (E <> 'UTF8') then
    try
      Result := JString.Create(B, 0, N, E).toString;
      Exit;
    except
      Result := '';
    end;
  Result := Utf8Text(B, N);
end;

{ ---------------------------------------------------------------- reading }

type
  TXMLReader = class
  private
    S: string;
    P, Len: Integer;
    Doc: TXMLDocument;
    Preserve: Boolean;
    procedure Fail(const Reason: string);
    function At(const Text: string): Boolean;
    function IsNameChar(C: Char): Boolean;
    function ReadName: string;
    procedure SkipSpace;
    function Entity: string;
    function UntilText(const Stop, What: string): string;
    procedure ReadElement(Parent: TXMLNode);
    procedure ReadMarkup(Parent: TXMLNode);
  public
    procedure Read(const Text: string; Into: TXMLNode);
  end;

procedure TXMLReader.Fail(const Reason: string);
var
  Line, LineStart, I, LineEnd: Integer;
  Src: string;
begin
  Line := 1;
  LineStart := 1;
  for I := 1 to P - 1 do
    if (I <= Len) and (S[I] = #10) then
    begin
      Inc(Line);
      LineStart := I + 1;
    end;
  LineEnd := LineStart;
  while (LineEnd <= Len) and (S[LineEnd] <> #13) and (S[LineEnd] <> #10) do Inc(LineEnd);
  Src := System.Copy(S, LineStart, LineEnd - LineStart);
  raise EDOMParseError.CreateParse(Reason, Src, Line, P - LineStart + 1, P,
    Format('%s%s%s: %d%s%s', [Reason, SLineBreak, 'Line', Line, SLineBreak, System.Copy(Src, 1, 40)]));
end;

function TXMLReader.At(const Text: string): Boolean;
begin
  Result := System.Copy(S, P, Length(Text)) = Text;
end;

function TXMLReader.IsNameChar(C: Char): Boolean;
begin
  Result := (C in ['A'..'Z', 'a'..'z', '0'..'9', '_', ':', '-', '.']) or (Ord(C) >= 128);
end;

function TXMLReader.ReadName: string;
var
  Start: Integer;
begin
  Start := P;
  while (P <= Len) and IsNameChar(S[P]) do Inc(P);
  Result := System.Copy(S, Start, P - Start);
  if (Result = '') or (Result[1] in ['0'..'9', '-', '.']) then Fail('A name was started with an invalid character.');
end;

procedure TXMLReader.SkipSpace;
begin
  while (P <= Len) and (S[P] in [' ', #9, #10, #13]) do Inc(P);
end;

{ &...; at P: the character it stands for }
function TXMLReader.Entity: string;
var
  Start, Code: Integer;
  Name: string;
begin
  Inc(P);
  Start := P;
  while (P <= Len) and (S[P] <> ';') and (P - Start < 12) do Inc(P);
  if (P > Len) or (S[P] <> ';') then Fail('Whitespace is not allowed at this location.');
  Name := System.Copy(S, Start, P - Start);
  Inc(P);
  if Name = 'lt' then Result := '<'
  else if Name = 'gt' then Result := '>'
  else if Name = 'amp' then Result := '&'
  else if Name = 'quot' then Result := '"'
  else if Name = 'apos' then Result := ''''
  else if (Name <> '') and (Name[1] = '#') then
  begin
    if (Length(Name) > 1) and (Name[2] in ['x', 'X']) then Code := StrToIntDef('$' + System.Copy(Name, 3, MaxInt), -1)
    else Code := StrToIntDef(System.Copy(Name, 2, MaxInt), -1);
    if (Code < 0) or (Code > $FFFF) then Fail('An invalid character was found in text content.');
    Result := Chr(Code);
  end
  else
    Fail(Format('Reference to undefined entity ''%s''.', [Name]));
end;

{ the text up to Stop, Stop taken too; What: what it is, for an error }
function TXMLReader.UntilText(const Stop, What: string): string;
var
  Start: Integer;
begin
  Start := P;
  while (P <= Len) and not At(Stop) do Inc(P);
  if P > Len then Fail(Format('The %s was not closed.', [What]));
  Result := System.Copy(S, Start, P - Start);
  Inc(P, Length(Stop));
end;

{ <!--, <![CDATA[, <?, <!DOCTYPE at P: their node into Parent }
procedure TXMLReader.ReadMarkup(Parent: TXMLNode);
var
  Node: TXMLNode;
  Name, Data: string;
  Depth, Start: Integer;
begin
  if At('<!--') then
  begin
    Inc(P, 4);
    Node := TXMLNode.Create(ntComment, '', UntilText('-->', 'comment'), Doc);
  end
  else if At('<![CDATA[') then
  begin
    if Parent.FNodeType = ntDocument then Fail('Invalid at the top level of the document.');
    Inc(P, 9);
    Node := TXMLNode.Create(ntCData, '', UntilText(']]>', 'CDATA section'), Doc);
  end
  else if At('<?') then
  begin
    Inc(P, 2);
    Name := ReadName;
    Data := UntilText('?>', 'processing instruction');
    Node := TXMLNode.Create(ntProcessingInstr, Name, Trim(Data), Doc);
  end
  else
  begin
    { <!DOCTYPE ...>, an internal subset in brackets kept as it is }
    Inc(P, 9);
    SkipSpace;
    Start := P;
    Depth := 0;
    while (P <= Len) and not ((S[P] = '>') and (Depth = 0)) do
    begin
      if S[P] = '[' then Inc(Depth) else if S[P] = ']' then Dec(Depth);
      Inc(P);
    end;
    if P > Len then Fail('The DOCTYPE declaration was not closed.');
    Node := TXMLNode.Create(ntDocType, '', System.Copy(S, Start, P - Start), Doc);
    Inc(P);
  end;
  Node.FParent := Parent;
  Parent.Children.FList.Add(Node);
end;

procedure TXMLReader.ReadElement(Parent: TXMLNode);
var
  Node, Attr, Last: TXMLNode;
  Name, Value, Text, EndName: string;
  Quote: Char;
  Space: Boolean;
begin
  Inc(P);
  Node := TXMLNode.Create(ntElement, ReadName, '', Doc);
  Node.FParent := Parent;
  Parent.Children.FList.Add(Node);
  { the attributes }
  repeat
    Space := (P <= Len) and (S[P] in [' ', #9, #10, #13]);
    SkipSpace;
    if P > Len then Fail('Unexpected end of input.');
    if At('/>') then
    begin
      Inc(P, 2);
      Exit;
    end;
    if S[P] = '>' then Break;
    if not Space then Fail('Required white space was missing.');
    Name := ReadName;
    SkipSpace;
    if (P > Len) or (S[P] <> '=') then Fail('Missing equals sign between attribute and attribute value.');
    Inc(P);
    SkipSpace;
    if (P > Len) or not (S[P] in ['"', '''']) then Fail('A string literal was expected, but no opening quote character was found.');
    Quote := S[P];
    Inc(P);
    Value := '';
    while (P <= Len) and (S[P] <> Quote) do
      if S[P] = '&' then Value := Value + Entity
      else if S[P] = '<' then Fail('The character ''<'' cannot be used in an attribute value.')
      else
      begin
        if S[P] in [#9, #10, #13] then
        begin
          { a line break of two characters is one space }
          if (S[P] = #13) and (P < Len) and (S[P + 1] = #10) then Inc(P);
          Value := Value + ' ';
        end
        else
          Value := Value + S[P];
        Inc(P);
      end;
    if P > Len then Fail('Unexpected end of input.');
    Inc(P);
    if Node.FindAttr(Name) <> nil then Fail('Duplicate attribute.');
    Attr := TXMLNode.Create(ntAttribute, Name, Value, Doc);
    Attr.FElement := Node;
    Node.Attrs.FList.Add(Attr);
  until False;
  Inc(P);
  { the content }
  repeat
    if P > Len then Fail(Format('The following tags were not closed: %s.', [Node.FName]));
    if At('</') then
    begin
      Inc(P, 2);
      EndName := ReadName;
      SkipSpace;
      if (EndName <> Node.FName) or (P > Len) or (S[P] <> '>') then
        Fail(Format('End tag ''%s'' does not match the start tag ''%s''.', [EndName, Node.FName]));
      Inc(P);
      Exit;
    end;
    if At('<!') or At('<?') then ReadMarkup(Node)
    else if S[P] = '<' then ReadElement(Node)
    else
    begin
      Text := '';
      while (P <= Len) and (S[P] <> '<') do
        if S[P] = '&' then Text := Text + Entity
        else if S[P] = #13 then
        begin
          { a line break is a line feed in the text, as XML reads it }
          Text := Text + #10;
          Inc(P);
          if (P <= Len) and (S[P] = #10) then Inc(P);
        end
        else
        begin
          Text := Text + S[P];
          Inc(P);
        end;
      if (Trim(Text) = '') and not Preserve then
      begin
        { MSXML keeps it as a line break and indent where it was }
        if Node.FChildren = nil then Node.FWsFirst := True
        else if Node.FChildren.FList.Count = 0 then Node.FWsFirst := True
        else
        begin
          Last := Node.FChildren.Item(Node.FChildren.FList.Count - 1);
          Last.FWsAfter := True;
        end;
      end
      else
      begin
        Attr := TXMLNode.Create(ntText, '', Text, Doc);
        Attr.FParent := Node;
        Node.Children.FList.Add(Attr);
      end;
    end;
  until False;
end;

procedure TXMLReader.Read(const Text: string; Into: TXMLNode);
var
  Root: Boolean;
begin
  S := Text;
  Len := Length(S);
  P := 1;
  if (Len > 0) and (S[1] = #$FEFF) then P := 2;
  Root := False;
  SkipSpace;
  if P > Len then Fail('XML document must have a top level element.');
  while P <= Len do
  begin
    if At('<!') and not At('<!--') and not At('<!DOCTYPE') then Fail('Invalid at the top level of the document.');
    if At('<!') or At('<?') then ReadMarkup(Into)
    else if S[P] = '<' then
    begin
      if Root then Fail('Only one top level element is allowed in an XML document.');
      ReadElement(Into);
      Root := True;
    end
    else
      Fail('Invalid at the top level of the document.');
    SkipSpace;
  end;
  if not Root then Fail('XML document must have a top level element.');
end;

{ ---------------------------------------------------------------- TXMLNodeList }

constructor TXMLNodeList.Create(AOwner: TXMLNode; Attrs: Boolean);
begin
  inherited Create;
  FOwner := AOwner;
  FAttrs := Attrs;
  FList := TList.Create;
end;

destructor TXMLNodeList.Destroy;
begin
  FList.Free;
  inherited Destroy;
end;

function TXMLNodeList.Item(I: Integer): TXMLNode;
begin
  Result := TXMLNode(FList[I]);
end;

function TXMLNodeList.GetCount: Integer;
begin
  Result := FList.Count;
end;

function TXMLNodeList.GetUpdateCount: Integer;
begin
  Result := FUpdateCount;
end;

procedure TXMLNodeList.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TXMLNodeList.EndUpdate;
begin
  Dec(FUpdateCount);
end;

function TXMLNodeList.Get(Index: Integer): IXMLNode;
begin
  Result := Item(Index);
end;

function TXMLNodeList.First: IXMLNode;
begin
  if FList.Count > 0 then Result := Item(0) else Result := nil;
end;

function TXMLNodeList.Last: IXMLNode;
begin
  if FList.Count > 0 then Result := Item(FList.Count - 1) else Result := nil;
end;

function TXMLNodeList.IndexOf(const Node: IXMLNode): Integer;
begin
  Result := FList.IndexOf(NodeObject(Node));
end;

function TXMLNodeList.IndexOf(const Name: DOMString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to FList.Count - 1 do
    if Item(I).FName = Name then
    begin
      Result := I;
      Exit;
    end;
end;

function TXMLNodeList.IndexOf(const Name, NamespaceURI: DOMString): Integer;
var
  I: Integer;
  N: TXMLNode;
begin
  Result := -1;
  for I := 0 to FList.Count - 1 do
  begin
    N := Item(I);
    if ((N.FName = Name) or (N.GetLocalName = Name)) and (N.GetNamespaceURI = NamespaceURI) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

function TXMLNodeList.FindNode(NodeName: DOMString): IXMLNode;
var
  I: Integer;
begin
  I := IndexOf(NodeName);
  if I >= 0 then Result := Item(I) else Result := nil;
end;

function TXMLNodeList.FindNode(NodeName, NamespaceURI: DOMString): IXMLNode;
var
  I: Integer;
begin
  I := IndexOf(NodeName, NamespaceURI);
  if I >= 0 then Result := Item(I) else Result := nil;
end;

function TXMLNodeList.FindSibling(const Node: IXMLNode; Delta: Integer): IXMLNode;
var
  I: Integer;
begin
  I := FList.IndexOf(NodeObject(Node)) + Delta;
  if (I >= 0) and (I < FList.Count) and (FList.IndexOf(NodeObject(Node)) >= 0) then Result := Item(I)
  else Result := nil;
end;

function TXMLNodeList.GetNode(const IndexOrName: OleVariant): IXMLNode;
var
  Name: string;
begin
  if VarIsOrdinal(IndexOrName) then
  begin
    Result := Item(IndexOrName);
    Exit;
  end;
  Name := VarToStr(IndexOrName);
  Result := FindNode(Name);
  if (Result = nil) and (FOwner.FDocument <> nil) and (doNodeAutoCreate in FOwner.FDocument.FOptions) then
    if FAttrs then
    begin
      Result := FOwner.FDocument.CreateNode(Name, ntAttribute);
      Add(Result);
    end
    else
      Result := FOwner.AddChild(Name);
  if Result = nil then XMLDocError(Format(SNodeNotFound, [Name]));
end;

function TXMLNodeList.InternalInsert(Index: Integer; Node: TXMLNode): Integer;
var
  Change: TNodeChange;
begin
  if FAttrs then Change := ncAddAttribute else Change := ncInsertChild;
  FOwner.DoNodeChange(Change, True);
  if FAttrs then
  begin
    if FOwner.FNodeType <> ntElement then XMLDocError(SNoAttributes);
    Node.FElement := FOwner;
  end
  else
  begin
    if Node.FParent <> nil then Node.FParent.Children.FList.Remove(Node);
    Node.FParent := FOwner;
  end;
  if (Index >= 0) and (Index < FList.Count) then
  begin
    FList.Insert(Index, Node);
    Result := Index;
  end
  else
    Result := FList.Add(Node);
  FOwner.DoNodeChange(Change, False);
end;

{ the text of a line break and indent, as doNodeAutoIndent puts it between the nodes }
procedure TXMLNodeList.InsertFormatting(Depth, Index: Integer; Break: Boolean);
var
  I: Integer;
  Text: string;
begin
  Text := '';
  for I := 1 to Depth do Text := Text + FOwner.FDocument.FNodeIndentStr;
  if Break then Text := SLineBreak + Text;
  InternalInsert(Index, TXMLNode.Create(ntText, '', Text, FOwner.FDocument));
end;

procedure TXMLNodeList.Insert(Index: Integer; const Node: IXMLNode);
var
  N: TXMLNode;
  NewIndex, Trail: Integer;
begin
  N := NodeObject(Node);
  if not FAttrs and (FOwner.FParent <> nil) and (FOwner.FDocument <> nil) and
    (doNodeAutoIndent in FOwner.FDocument.FOptions) and not (N.FNodeType in [ntText, ntAttribute]) then
  begin
    if FList.Count = 0 then InsertFormatting(FOwner.FParent.NestingLevel, -1, True);
    if Index = -1 then InsertFormatting(1, -1, False);
    NewIndex := InternalInsert(Index, N);
    if Index = -1 then Trail := FOwner.FParent.NestingLevel else Trail := FOwner.NestingLevel;
    InsertFormatting(Trail, NewIndex + 1, True);
  end
  else
    InternalInsert(Index, N);
end;

function TXMLNodeList.Add(const Node: IXMLNode): Integer;
begin
  Insert(-1, Node);
  Result := FList.Count - 1;
end;

function TXMLNodeList.Remove(const Node: IXMLNode): Integer;
var
  N: TXMLNode;
  Change: TNodeChange;
begin
  N := NodeObject(Node);
  if FAttrs then Change := ncRemoveAttribute else Change := ncRemoveChild;
  FOwner.DoNodeChange(Change, True);
  Result := FList.IndexOf(N);
  if Result >= 0 then
  begin
    FList.Delete(Result);
    if FAttrs then N.FElement := nil else N.FParent := nil;
  end;
  FOwner.DoNodeChange(Change, False);
end;

function TXMLNodeList.Delete(const Index: Integer): Integer;
begin
  Result := Remove(Get(Index));
end;

function TXMLNodeList.Delete(const Name: DOMString): Integer;
var
  Node: IXMLNode;
begin
  Node := FindNode(Name);
  if Node <> nil then Result := Remove(Node) else Result := -1;
end;

function TXMLNodeList.Delete(const Name, NamespaceURI: DOMString): Integer;
var
  Node: IXMLNode;
begin
  Node := FindNode(Name, NamespaceURI);
  if Node <> nil then Result := Remove(Node) else Result := -1;
end;

function TXMLNodeList.ReplaceNode(const OldNode, NewNode: IXMLNode): IXMLNode;
var
  Index: Integer;
begin
  Index := Remove(OldNode);
  Insert(Index, NewNode);
  Result := OldNode;
end;

procedure TXMLNodeList.Clear;
begin
  while FList.Count > 0 do Remove(Get(0));
end;

{ ---------------------------------------------------------------- TXMLNode }

constructor TXMLNode.Create(ANodeType: TNodeType; const AName, AValue: string; ADocument: TXMLDocument);
begin
  inherited Create;
  FNodeType := ANodeType;
  FName := AName;
  FValue := AValue;
  FDocument := ADocument;
end;

destructor TXMLNode.Destroy;
begin
  FChildren.Free;
  FAttributes.Free;
  inherited Destroy;
end;

function TXMLNode.GetNodeObject: TXMLNode;
begin
  Result := Self;
end;

function TXMLNode.Children: TXMLNodeList;
begin
  if FChildren = nil then FChildren := TXMLNodeList.Create(Self, False);
  Result := FChildren;
end;

function TXMLNode.Attrs: TXMLNodeList;
begin
  if FAttributes = nil then FAttributes := TXMLNodeList.Create(Self, True);
  Result := FAttributes;
end;

function TXMLNode.NestingLevel: Integer;
var
  N: TXMLNode;
begin
  Result := 0;
  N := FParent;
  while N <> nil do
  begin
    Inc(Result);
    N := N.FParent;
  end;
end;

procedure TXMLNode.DoNodeChange(ChangeType: TNodeChange; BeforeOperation: Boolean);
begin
  if FDocument <> nil then FDocument.DoNodeChange(Self, ChangeType, BeforeOperation);
  if BeforeOperation and FReadOnly then XMLDocError(SNodeReadOnly);
end;

procedure TXMLNode.CheckElement;
begin
  if FNodeType <> ntElement then XMLDocError(SNoAttributes);
end;

function TXMLNode.FindAttr(const Name: string): TXMLNode;
var
  I: Integer;
begin
  Result := nil;
  if FAttributes = nil then Exit;
  for I := 0 to FAttributes.FList.Count - 1 do
    if FAttributes.Item(I).FName = Name then
    begin
      Result := FAttributes.Item(I);
      Exit;
    end;
end;

function TXMLNode.GetAttributeNodes: IXMLNodeList;
begin
  Result := Attrs;
end;

function TXMLNode.GetChildNodes: IXMLNodeList;
begin
  Result := Children;
end;

function TXMLNode.HasAttribute(const Name: DOMString): Boolean;
begin
  Result := FindAttr(Name) <> nil;
end;

function TXMLNode.HasAttribute(const Name, NamespaceURI: DOMString): Boolean;
var
  I: Integer;
  A: TXMLNode;
begin
  Result := False;
  if FAttributes = nil then Exit;
  for I := 0 to FAttributes.FList.Count - 1 do
  begin
    A := FAttributes.Item(I);
    if (A.GetLocalName = Name) and (A.GetNamespaceURI = NamespaceURI) then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

function TXMLNode.GetAttribute(const AttrName: DOMString): OleVariant;
var
  A: TXMLNode;
begin
  A := FindAttr(AttrName);
  if A <> nil then Result := A.FValue
  else if (FDocument = nil) or (doAttrNull in FDocument.FOptions) then Result := Null
  else Result := '';
end;

function TXMLNode.GetAttributeNS(const AttrName, NamespaceURI: DOMString): OleVariant;
var
  I: Integer;
  A: TXMLNode;
begin
  if FAttributes <> nil then
    for I := 0 to FAttributes.FList.Count - 1 do
    begin
      A := FAttributes.Item(I);
      if (A.GetLocalName = AttrName) and (A.GetNamespaceURI = NamespaceURI) then
      begin
        Result := A.FValue;
        Exit;
      end;
    end;
  if (FDocument = nil) or (doAttrNull in FDocument.FOptions) then Result := Null else Result := '';
end;

procedure TXMLNode.SetAttribute(const AttrName: DOMString; const Value: OleVariant);
var
  A: TXMLNode;
  Change: TNodeChange;
begin
  CheckElement;
  if VarIsNull(Value) then Change := ncRemoveAttribute else Change := ncAddAttribute;
  DoNodeChange(Change, True);
  A := FindAttr(AttrName);
  if Change = ncRemoveAttribute then
  begin
    if A <> nil then
    begin
      Attrs.FList.Remove(A);
      A.FElement := nil;
    end;
  end
  else if A <> nil then
    A.FValue := VarToStr(Value)
  else
  begin
    A := TXMLNode.Create(ntAttribute, AttrName, VarToStr(Value), FDocument);
    A.FElement := Self;
    Attrs.FList.Add(A);
  end;
  DoNodeChange(Change, False);
end;

procedure TXMLNode.SetAttributeNS(const AttrName, NamespaceURI: DOMString; const Value: OleVariant);
var
  Name: string;
  A: TXMLNode;
begin
  Name := GetPrefixedName(AttrName, NamespaceURI);
  SetAttribute(Name, Value);
  A := FindAttr(Name);
  if A <> nil then
  begin
    A.FNamespace := NamespaceURI;
    A.FNamespaceSet := True;
  end;
end;

procedure TXMLNode.CheckTextNode;
var
  T: TXMLNode;
begin
  if (FChildren = nil) or (FChildren.FList.Count = 0) then
  begin
    T := TXMLNode.Create(ntText, '', '', FDocument);
    T.FParent := Self;
    Children.FList.Add(T);
  end
  else if (FChildren.FList.Count > 1) or not (FChildren.Item(0).FNodeType in [ntText, ntCData]) then
    XMLDocError(SNotSingleTextNode);
end;

function TXMLNode.GetText: DOMString;
begin
  if FNodeType = ntElement then
  begin
    CheckTextNode;
    Result := FChildren.Item(0).FValue;
  end
  else
    Result := FValue;
end;

procedure TXMLNode.SetText(const Value: DOMString);
begin
  DoNodeChange(ncUpdateValue, True);
  if FNodeType = ntElement then
  begin
    CheckTextNode;
    FChildren.Item(0).FValue := Value;
  end
  else
    FValue := Value;
  DoNodeChange(ncUpdateValue, False);
end;

function TXMLNode.GetNodeValue: OleVariant;
var
  S: string;
begin
  S := GetText;
  if S = '' then Result := Null else Result := S;
end;

procedure TXMLNode.SetNodeValue(const Value: OleVariant);
begin
  if VarIsNull(Value) then SetText('') else SetText(VarToStr(Value));
end;

function TXMLNode.GetChildValue(const IndexOrName: OleVariant): OleVariant;
var
  Node: IXMLNode;
begin
  if VarIsOrdinal(IndexOrName) then Node := Children.Get(IndexOrName)
  else Node := Children.FindNode(VarToStr(IndexOrName));
  if Node <> nil then Result := Node.NodeValue else Result := Null;
end;

procedure TXMLNode.SetChildValue(const IndexOrName: OleVariant; const Value: OleVariant);
begin
  Children.GetNode(IndexOrName).NodeValue := Value;
end;

function TXMLNode.GetXML: DOMString;
begin
  Result := NodeText(Self, 0, False);
end;

function TXMLNode.GetCollection: IXMLNodeCollection;
begin
  Result := nil;
end;

function TXMLNode.GetDOMNode: IDOMNode;
begin
  Result := nil;
end;

function TXMLNode.GetHasChildNodes: Boolean;
begin
  Result := (FChildren <> nil) and (FChildren.FList.Count > 0);
end;

function TXMLNode.GetIsTextElement: Boolean;
begin
  Result := (FNodeType = ntElement) and (FChildren <> nil) and (FChildren.FList.Count = 1) and
    (FChildren.Item(0).FNodeType = ntText);
end;

function TXMLNode.GetNodeName: DOMString;
begin
  case FNodeType of
    ntText: Result := '#text';
    ntCData: Result := '#cdata-section';
    ntComment: Result := '#comment';
    ntDocument: Result := '#document';
    ntDocFragment: Result := '#document-fragment';
    ntDocType:
      begin
        Result := FValue;
        if Pos(' ', Result) > 0 then Result := System.Copy(Result, 1, Pos(' ', Result) - 1);
      end;
  else
    Result := FName;
  end;
end;

function TXMLNode.GetPrefix: DOMString;
begin
  if (FNodeType in [ntElement, ntAttribute]) and IsPrefixed(FName) then Result := ExtractPrefix(FName) else Result := '';
end;

function TXMLNode.GetLocalName: DOMString;
begin
  if FNodeType in [ntElement, ntAttribute] then Result := ExtractLocalName(FName) else Result := GetNodeName;
end;

function TXMLNode.GetNamespaceURI: DOMString;
var
  Owner: TXMLNode;
begin
  if FNamespaceSet then
  begin
    Result := FNamespace;
    Exit;
  end;
  Result := '';
  if FNodeType = ntElement then
    Result := FindNamespaceURI(GetPrefix)
  else if FNodeType = ntAttribute then
  begin
    if (FName = SXMLNS) or (GetPrefix = SXMLNS) then Result := SXMLNamespaceURI
    else if IsPrefixed(FName) then
    begin
      Owner := FElement;
      if Owner <> nil then Result := Owner.FindNamespaceURI(GetPrefix);
    end;
  end;
end;

function TXMLNode.GetNodeType: TNodeType;
begin
  Result := FNodeType;
end;

function TXMLNode.GetOwnerDocument: IXMLDocument;
begin
  Result := FDocument;
end;

function TXMLNode.GetParentNode: IXMLNode;
begin
  Result := FParent;
end;

function TXMLNode.GetReadOnly: Boolean;
begin
  Result := FReadOnly;
end;

procedure TXMLNode.SetReadOnly(const Value: Boolean);
begin
  FReadOnly := Value;
end;

function TXMLNode.FindNamespaceURI(const TagOrPrefix: DOMString): DOMString;
var
  Node, A: TXMLNode;
  Prefix: string;
  I: Integer;
begin
  Result := '';
  if IsPrefixed(TagOrPrefix) then Prefix := ExtractPrefix(TagOrPrefix) else Prefix := TagOrPrefix;
  Node := Self;
  while (Result = '') and (Node <> nil) do
  begin
    if Node.FAttributes <> nil then
      for I := 0 to Node.FAttributes.FList.Count - 1 do
      begin
        A := Node.FAttributes.Item(I);
        if ((Prefix = '') and (A.FName = SXMLNS)) or ((Prefix <> '') and (A.FName = SXMLNS + ':' + Prefix)) then
        begin
          Result := A.FValue;
          Break;
        end;
      end;
    Node := Node.FParent;
  end;
end;

function TXMLNode.FindNamespaceDecl(const NamespaceURI: DOMString): IXMLNode;
var
  Node, A: TXMLNode;
  I: Integer;
begin
  Result := nil;
  Node := Self;
  while Node <> nil do
  begin
    if Node.FAttributes <> nil then
      for I := 0 to Node.FAttributes.FList.Count - 1 do
      begin
        A := Node.FAttributes.Item(I);
        if (A.FValue = NamespaceURI) and ((A.FName = SXMLNS) or (A.GetPrefix = SXMLNS)) then
        begin
          Result := A;
          Exit;
        end;
      end;
    Node := Node.FParent;
  end;
end;

procedure TXMLNode.DeclareNamespace(const Prefix, URI: DOMString);
begin
  if Prefix <> '' then SetAttribute(SXMLNS + ':' + Prefix, URI) else SetAttribute(SXMLNS, URI);
end;

function TXMLNode.GetPrefixedName(const Name, NamespaceURI: DOMString): DOMString;
var
  Decl: IXMLNode;
begin
  Result := Name;
  if (FDocument <> nil) and (doAutoPrefix in FDocument.FOptions) and not IsPrefixed(Name) then
  begin
    Decl := FindNamespaceDecl(NamespaceURI);
    if (Decl <> nil) and (Decl.NodeName <> SXMLNS) then Result := MakeNodeName(Decl.LocalName, Name);
  end;
end;

function TXMLNode.InternalAddChild(const NodeName, NamespaceURI: DOMString; Index: Integer): IXMLNode;
var
  N: TXMLNode;
begin
  N := TXMLNode.Create(ntElement, NodeName, '', FDocument);
  N.FNamespace := NamespaceURI;
  N.FNamespaceSet := True;
  Result := N;
  Children.Insert(Index, Result);
end;

function TXMLNode.AddChild(const TagName: DOMString; Index: Integer): IXMLNode;
begin
  if IsPrefixed(TagName) then
    Result := InternalAddChild(TagName, FindNamespaceURI(TagName), Index)
  else
    Result := InternalAddChild(MakeNodeName(GetPrefix, TagName), GetNamespaceURI, Index);
end;

function TXMLNode.AddChild(const TagName, NamespaceURI: DOMString; GenPrefix: Boolean; Index: Integer): IXMLNode;
var
  Decl: IXMLNode;
  NodeName, Prefix: string;
begin
  NodeName := TagName;
  Prefix := '';
  Decl := FindNamespaceDecl(NamespaceURI);
  if Decl <> nil then
    NodeName := GetPrefixedName(TagName, NamespaceURI)
  else if not IsPrefixed(TagName) then
  begin
    if GenPrefix then
    begin
      Prefix := FDocument.GeneratePrefix(Self);
      NodeName := MakeNodeName(Prefix, NodeName);
    end;
  end
  else
    Prefix := ExtractPrefix(TagName);
  Result := InternalAddChild(NodeName, NamespaceURI, Index);
  if (Decl = nil) and (FDocument <> nil) and (NamespaceURI <> '') and (doNamespaceDecl in FDocument.FOptions) then
    Result.DeclareNamespace(Prefix, NamespaceURI);
end;

{ the node again, its attributes - and with Deep its children - copied; Parent: the copy's }
function TXMLNode.Duplicate(Deep: Boolean; Parent: TXMLNode): TXMLNode;
var
  I: Integer;
  A, C: TXMLNode;
begin
  Result := TXMLNode.Create(FNodeType, FName, FValue, FDocument);
  Result.FNamespace := FNamespace;
  Result.FNamespaceSet := FNamespaceSet;
  Result.FParent := Parent;
  if FAttributes <> nil then
    for I := 0 to FAttributes.FList.Count - 1 do
    begin
      A := FAttributes.Item(I).Duplicate(False, nil);
      A.FElement := Result;
      Result.Attrs.FList.Add(A);
    end;
  if Deep and (FChildren <> nil) then
    for I := 0 to FChildren.FList.Count - 1 do
    begin
      C := FChildren.Item(I).Duplicate(True, Result);
      C.FWsAfter := FChildren.Item(I).FWsAfter;
      Result.Children.FList.Add(C);
    end;
  if Deep then Result.FWsFirst := FWsFirst;
end;

function TXMLNode.CloneNode(Deep: Boolean): IXMLNode;
begin
  Result := Duplicate(Deep, nil);
end;

function TXMLNode.NextSibling: IXMLNode;
begin
  if FParent <> nil then Result := FParent.Children.FindSibling(Self, 1) else Result := nil;
end;

function TXMLNode.PreviousSibling: IXMLNode;
begin
  if FParent <> nil then Result := FParent.Children.FindSibling(Self, -1) else Result := nil;
end;

{ adjacent texts joined, empty ones taken out - as the DOM's normalize, below the node too }
procedure TXMLNode.Normalize;
var
  I: Integer;
  C: TXMLNode;
begin
  if FChildren = nil then Exit;
  I := 0;
  while I < FChildren.FList.Count do
  begin
    C := FChildren.Item(I);
    if C.FNodeType = ntText then
    begin
      while (I + 1 < FChildren.FList.Count) and (FChildren.Item(I + 1).FNodeType = ntText) do
      begin
        C.FValue := C.FValue + FChildren.Item(I + 1).FValue;
        FChildren.FList.Delete(I + 1);
      end;
      if C.FValue = '' then
      begin
        FChildren.FList.Delete(I);
        Continue;
      end;
    end
    else
      C.Normalize;
    Inc(I);
  end;
end;

procedure TXMLNode.Resync;
begin
end;

{ ---------------------------------------------------------------- TXMLDocument }

constructor TXMLDocument.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FOptions := [doNodeAutoCreate, doAttrNull, doAutoPrefix, doNamespaceDecl];
  FNodeIndentStr := DefaultNodeIndent;
  FVendor := 'MSXML';
  FXMLStrings := TStringList.Create;
  FXMLStrings.OnChange := XMLStringsChange;
end;

constructor TXMLDocument.Create(const AFileName: DOMString);
begin
  Create(TComponent(nil));
  FFileName := AFileName;
  if FFileName <> '' then SetActive(True);
end;

destructor TXMLDocument.Destroy;
begin
  ReleaseDoc;
  FXMLStrings.Free;
  inherited Destroy;
end;

procedure TXMLDocument.Loaded;
begin
  inherited Loaded;
  if FStreamedActive then SetActive(True);
end;

procedure TXMLDocument.DoNodeChange(const Node: IXMLNode; ChangeType: TNodeChange; BeforeOperation: Boolean);
begin
  Inc(FModified);
  if BeforeOperation then
  begin
    if Assigned(FBeforeNodeChange) then FBeforeNodeChange(Node, ChangeType);
  end
  else if Assigned(FAfterNodeChange) then
    FAfterNodeChange(Node, ChangeType);
end;

function TXMLDocument.GetActive: Boolean;
begin
  Result := FDocNode <> nil;
end;

procedure TXMLDocument.SetActive(const Value: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FStreamedActive := Value;
    Exit;
  end;
  if Value = GetActive then Exit;
  if Value then
  begin
    if Assigned(FBeforeOpen) then FBeforeOpen(Self);
    FDocNode := TXMLNode.Create(ntDocument, '', '', Self);
    try
      LoadData;
    except
      ReleaseDoc;
      raise;
    end;
    if Assigned(FAfterOpen) then FAfterOpen(Self);
  end
  else
  begin
    if Assigned(FBeforeClose) then FBeforeClose(Self);
    if (doAutoSave in FOptions) and Modified and not FFromStrings and (FFileName <> '') then SaveToFile(FFileName);
    ReleaseDoc;
    if Assigned(FAfterClose) then FAfterClose(Self);
  end;
end;

{ the document's text: XML's lines, else what LoadFromXML or LoadFromStream gave, else the file }
procedure TXMLDocument.LoadData;
var
  Reader: TXMLReader;
  Text: string;
  B: TBytes;
  Has: Boolean;
begin
  FFromStrings := False;
  Has := True;
  if FXMLStrings.Count > 0 then
  begin
    Text := FXMLStrings.Text;
    FFromStrings := True;
  end
  else if FHasData then
  begin
    Text := FXMLData;
    FXMLData := '';
    FHasData := False;
  end
  else if FSrcStream <> nil then
  begin
    FSrcStream.Position := 0;
    SetLength(B, FSrcStream.Size);
    if Length(B) > 0 then FSrcStream.ReadBuffer(B[0], Length(B));
    FSrcStream := nil;
    Text := DecodedXML(B);
  end
  else if FFileName <> '' then
    Text := DecodedXML(ReadFileBytes(FFileName))
  else
    Has := False;
  if Has then
  begin
    Reader := TXMLReader.Create;
    try
      Reader.Doc := Self;
      Reader.Preserve := poPreserveWhiteSpace in FParseOptions;
      Reader.Read(Text, FDocNode);
    finally
      Reader.Free;
    end;
  end;
  FModified := 0;
  FStringsRead := FFromStrings;
end;

procedure TXMLDocument.ReleaseDoc;
begin
  FDocNode := nil;
  FPrefixID := 0;
  FModified := 0;
  if not FFromStrings then SetXMLStrings('');
end;

procedure TXMLDocument.CheckActive;
begin
  if FDocNode = nil then XMLDocError(SNotActive);
end;

procedure TXMLDocument.SetXMLStrings(const Value: string);
begin
  FXMLStrings.OnChange := nil;
  try
    FXMLStrings.Text := Value;
  finally
    FXMLStrings.OnChange := XMLStringsChange;
  end;
end;

procedure TXMLDocument.XMLStringsChange(Sender: TObject);
begin
  if not (csLoading in ComponentState) and Active then
  begin
    FFromStrings := True;
    FDocNode := nil;
  end;
  FFileName := '';
end;

function TXMLDocument.GetXML: TStrings;
var
  S: DOMString;
begin
  if Active and not (FStringsRead and (FModified = 0)) then
  begin
    SaveToXML(S);
    SetXMLStrings(S);
    FStringsRead := FModified = 0;
  end;
  Result := FXMLStrings;
end;

procedure TXMLDocument.SetXML(const Value: TStrings);
begin
  FXMLStrings.Assign(Value);
end;

procedure TXMLDocument.Refresh;
begin
  CheckActive;
  if not FFromStrings and (FFileName = '') then XMLDocError(SNoRefresh);
  FDocNode := TXMLNode.Create(ntDocument, '', '', Self);
  LoadData;
end;

procedure TXMLDocument.Resync;
begin
  CheckActive;
end;

procedure TXMLDocument.LoadFromFile(const AFileName: DOMString);
begin
  SetActive(False);
  if AFileName <> '' then FFileName := AFileName;
  if FFileName = '' then XMLDocError(SMissingFileName);
  FHasData := False;
  SetXMLStrings('');
  SetActive(True);
end;

procedure TXMLDocument.LoadFromStream(const Stream: TStream; EncodingType: TXMLEncodingType);
begin
  SetActive(False);
  SetXMLStrings('');
  FHasData := False;
  FSrcStream := Stream;
  SetActive(True);
end;

procedure TXMLDocument.LoadFromXML(const XML: DOMString);
begin
  SetActive(False);
  SetXMLStrings('');
  FXMLData := XML;
  FHasData := True;
  SetActive(True);
end;

{ the text in the encoding the prolog names (Java's charsets: a character it lacks is '?'), else UTF-8 }
function TXMLDocument.Encoded(const Text: string): TBytes;
var
  E: string;
begin
  E := UpperCase(PrologValue('encoding'));
  if (E <> '') and (E <> 'UTF-8') and (E <> 'UTF8') then
    try
      Result := JString(Text).getBytes(E);
      Exit;
    except
      SetLength(Result, 0);
    end;
  Result := StrToUtf8(Text);
end;

procedure TXMLDocument.SaveToStream(const Stream: TStream);
var
  B: TBytes;
begin
  CheckActive;
  B := Encoded(NodeText(FDocNode, 0, True));
  if Length(B) > 0 then Stream.WriteBuffer(B[0], Length(B));
end;

procedure TXMLDocument.SaveToFile(const AFileName: DOMString);
var
  B: TBytes;
begin
  CheckActive;
  B := Encoded(NodeText(FDocNode, 0, True));
  if AFileName = '' then WriteFileBytes(FFileName, B, Length(B)) else WriteFileBytes(AFileName, B, Length(B));
  FModified := 0;
end;

procedure TXMLDocument.SaveToXML(var XML: DOMString);
begin
  if IsEmptyDoc then XML := '' else XML := NodeText(FDocNode, 0, True);
end;

function TXMLDocument.GetAsyncLoadState: Integer;
begin
  Result := 4;
end;

function TXMLDocument.GetDOMDocument: IDOMDocument;
begin
  Result := nil;
end;

procedure TXMLDocument.SetDOMDocument(const Value: IDOMDocument);
begin
end;

function TXMLDocument.GetDocumentNode: IXMLNode;
begin
  CheckActive;
  Result := FDocNode;
end;

function TXMLDocument.GetChildNodes: IXMLNodeList;
begin
  Result := GetDocumentNode.ChildNodes;
end;

function TXMLDocument.GetDocumentElement: IXMLNode;
var
  I: Integer;
begin
  CheckActive;
  Result := nil;
  if FDocNode.FChildren <> nil then
    for I := FDocNode.FChildren.FList.Count - 1 downto 0 do
      if FDocNode.FChildren.Item(I).FNodeType = ntElement then
      begin
        Result := FDocNode.FChildren.Item(I);
        Exit;
      end;
end;

procedure TXMLDocument.SetDocumentElement(const Value: IXMLNode);
var
  Old: IXMLNode;
begin
  CheckActive;
  Old := GetDocumentElement;
  if Old <> nil then FDocNode.Children.ReplaceNode(Old, Value) else FDocNode.Children.Add(Value);
end;

function TXMLDocument.IsEmptyDoc: Boolean;
begin
  Result := (FDocNode = nil) or not FDocNode.GetHasChildNodes;
end;

function TXMLDocument.AddChild(const TagName: DOMString): IXMLNode;
begin
  Result := GetDocumentNode.AddChild(TagName);
end;

function TXMLDocument.AddChild(const TagName, NamespaceURI: DOMString): IXMLNode;
begin
  Result := GetDocumentNode.AddChild(TagName, NamespaceURI);
end;

function TXMLDocument.CreateElement(const TagOrData, NamespaceURI: DOMString): IXMLNode;
begin
  Result := CreateNode(TagOrData, ntElement, NamespaceURI);
end;

function TXMLDocument.CreateNode(const NameOrData: DOMString; NodeType: TNodeType; const AddlData: DOMString): IXMLNode;
var
  N: TXMLNode;
begin
  case NodeType of
    ntElement:
      begin
        N := TXMLNode.Create(ntElement, NameOrData, '', Self);
        if AddlData <> '' then
        begin
          N.FNamespace := AddlData;
          N.FNamespaceSet := True;
        end;
      end;
    ntAttribute: N := TXMLNode.Create(ntAttribute, NameOrData, AddlData, Self);
    ntText, ntCData, ntComment: N := TXMLNode.Create(NodeType, '', NameOrData, Self);
    ntProcessingInstr: N := TXMLNode.Create(ntProcessingInstr, NameOrData, AddlData, Self);
    ntEntityRef: N := TXMLNode.Create(ntEntityRef, NameOrData, '', Self);
    ntDocFragment: N := TXMLNode.Create(ntDocFragment, '', '', Self);
  else
    N := nil;
    XMLDocError(SInvalidNodeType);
  end;
  Result := N;
end;

function TXMLDocument.GeneratePrefix(const Node: IXMLNode): DOMString;
begin
  repeat
    Inc(FPrefixID);
    Result := 'NS' + IntToStr(FPrefixID);
  until Node.FindNamespaceURI(Result) = '';
end;

function TXMLDocument.GetEncoding: DOMString;
begin
  Result := PrologValue('encoding');
end;

procedure TXMLDocument.SetEncoding(const Value: DOMString);
begin
  SetPrologValue('encoding', Value);
end;

function TXMLDocument.GetVersion: DOMString;
begin
  Result := PrologValue('version');
end;

procedure TXMLDocument.SetVersion(const Value: DOMString);
begin
  SetPrologValue('version', Value);
end;

function TXMLDocument.GetStandAlone: DOMString;
begin
  Result := PrologValue('standalone');
end;

procedure TXMLDocument.SetStandAlone(const Value: DOMString);
begin
  SetPrologValue('standalone', Value);
end;

function TXMLDocument.PrologNode: TXMLNode;
var
  N: TXMLNode;
begin
  CheckActive;
  Result := nil;
  if (FDocNode.FChildren <> nil) and (FDocNode.FChildren.FList.Count > 0) then
  begin
    N := FDocNode.FChildren.Item(0);
    if (N.FNodeType = ntProcessingInstr) and (N.FName = 'xml') then Result := N;
  end;
end;

function TXMLDocument.PrologValue(const Item: string): string;
var
  N: TXMLNode;
begin
  N := PrologNode;
  if N <> nil then Result := PrologItem(N.FValue, Item) else Result := '';
end;

procedure TXMLDocument.SetPrologValue(const Item, Value: string);
var
  N, New: TXMLNode;
  V, E, S, Text: string;
begin
  N := PrologNode;
  if N <> nil then
  begin
    V := PrologItem(N.FValue, 'version');
    if V = '' then V := '1.0';
    E := PrologItem(N.FValue, 'encoding');
    S := PrologItem(N.FValue, 'standalone');
  end
  else
  begin
    V := '1.0';
    E := '';
    S := '';
  end;
  if Item = 'version' then V := Value
  else if Item = 'encoding' then E := Value
  else S := Value;
  Text := '';
  if V <> '' then Text := 'version="' + V + '"';
  if E <> '' then
  begin
    if Text <> '' then Text := Text + ' ';
    Text := Text + 'encoding="' + E + '"';
  end;
  if S <> '' then
  begin
    if Text <> '' then Text := Text + ' ';
    Text := Text + 'standalone="' + S + '"';
  end;
  New := TXMLNode.Create(ntProcessingInstr, 'xml', Text, Self);
  if N <> nil then FDocNode.Children.ReplaceNode(N, New) else FDocNode.Children.Insert(0, New);
end;

function TXMLDocument.GetFileName: DOMString;
begin
  Result := FFileName;
end;

procedure TXMLDocument.SetFileName(const Value: DOMString);
begin
  if Value = FFileName then Exit;
  if Active and not FFromStrings then SetActive(False) else SetXMLStrings('');
  FFileName := Value;
end;

function TXMLDocument.GetModified: Boolean;
begin
  Result := FModified <> 0;
end;

function TXMLDocument.GetNodeIndentStr: DOMString;
begin
  Result := FNodeIndentStr;
end;

procedure TXMLDocument.SetNodeIndentStr(const Value: DOMString);
begin
  FNodeIndentStr := Value;
end;

function TXMLDocument.GetOptions: TXMLDocOptions;
begin
  Result := FOptions;
end;

procedure TXMLDocument.SetOptions(const Value: TXMLDocOptions);
begin
  FOptions := Value;
end;

function TXMLDocument.GetParseOptions: TParseOptions;
begin
  Result := FParseOptions;
end;

procedure TXMLDocument.SetParseOptions(const Value: TParseOptions);
begin
  FParseOptions := Value;
end;

procedure TXMLDocument.SetOnAsyncLoad(const Value: TAsyncEventHandler);
begin
  FOnAsyncLoad := Value;
end;

{ the noNamespaceSchemaLocation or schemaLocation of the document element ('' none) }
function TXMLDocument.GetSchemaRef: DOMString;
var
  Root: IXMLNode;
  I: Integer;
  A: IXMLNode;
begin
  Result := '';
  Root := GetDocumentElement;
  if Root = nil then Exit;
  for I := 0 to Root.AttributeNodes.Count - 1 do
  begin
    A := Root.AttributeNodes[I];
    if (A.LocalName = 'noNamespaceSchemaLocation') or (A.LocalName = 'schemaLocation') then
    begin
      Result := A.Text;
      if Pos(' ', Result) > 0 then Result := System.Copy(Result, Pos(' ', Result) + 1, MaxInt);
      Exit;
    end;
  end;
end;

{ ---------------------------------------------------------------- the routines }

function LoadXMLDocument(const FileName: DOMString): IXMLDocument;
begin
  Result := TXMLDocument.Create(FileName);
end;

function LoadXMLData(const XMLData: DOMString): IXMLDocument;
begin
  Result := TXMLDocument.Create(TComponent(nil));
  Result.LoadFromXML(XMLData);
end;

function NewXMLDocument(Version: DOMString): IXMLDocument;
begin
  Result := TXMLDocument.Create(TComponent(nil));
  Result.Active := True;
  if Version <> '' then Result.Version := Version;
end;

function FormatXMLData(const XMLData: DOMString): DOMString;
var
  Src, Dest: IXMLDocument;

  procedure CopyChildren(SrcNode, DestNode: IXMLNode);
  var
    I: Integer;
    S, D: IXMLNode;
  begin
    for I := 0 to SrcNode.ChildNodes.Count - 1 do
    begin
      S := SrcNode.ChildNodes[I];
      D := NodeObject(S).Duplicate(False, nil);
      NodeObject(D).FDocument := NodeObject(DestNode).FDocument;
      DestNode.ChildNodes.Add(D);
      if S.HasChildNodes then CopyChildren(S, D);
    end;
  end;

begin
  Src := LoadXMLData(XMLData);
  Dest := NewXMLDocument('');
  if Src.Version <> '' then Dest.Version := Src.Version;
  if Src.StandAlone <> '' then Dest.StandAlone := Src.StandAlone;
  if Src.Encoding <> '' then Dest.Encoding := Src.Encoding;
  if (Src.ChildNodes.Count > 1) and (Src.Node.ChildNodes[0].NodeName = 'xml') then Src.ChildNodes.Delete(0);
  Dest.Options := Dest.Options + [doNodeAutoIndent];
  CopyChildren(Src.Node, Dest.Node);
  Result := NodeText(NodeObject(Dest.Node), 0, False);
end;

end.
