{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit DatabaseMain;

{ A contact list on a database: Delphi 6's ADO components on Android's SQLite - the file contacts.db in the program's
  own folder, its tables made the first time -, a grid and a navigator over the contacts, data-aware edits of the one
  chosen, a lookup combo box of the groups, a search by a filter, and the contacts exported as XML - a TXMLDocument
  indenting them, saved as contacts.xml beside the database. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, DB, ADODB,
  DBCtrls, Grids, DBGrids, xmldom, XMLIntf, msxmldom, XMLDoc;

type
  TDatabaseForm = class(TForm)
    LabelTitle: TLabel;
    DBNavigator1: TDBNavigator;
    DBGrid1: TDBGrid;
    LabelName: TLabel;
    DBEditName: TDBEdit;
    LabelPhone: TLabel;
    DBEditPhone: TDBEdit;
    LabelEmail: TLabel;
    DBEditEmail: TDBEdit;
    LabelGroup: TLabel;
    DBLookupGroup: TDBLookupComboBox;
    DBCheckFavourite: TDBCheckBox;
    LabelSearch: TLabel;
    EditSearch: TEdit;
    LabelCount: TLabel;
    ADOConnection1: TADOConnection;
    Contacts: TADOTable;
    Groups: TADOTable;
    ContactsSource: TDataSource;
    GroupsSource: TDataSource;
    ButtonExport: TButton;
    MemoXml: TMemo;
    XMLDocument1: TXMLDocument;
    procedure FormCreate(Sender: TObject);
    procedure EditSearchChange(Sender: TObject);
    procedure ContactsAfterScroll(DataSet: TDataSet);
    procedure ButtonExportClick(Sender: TObject);
  private
    procedure ShowCount;
  end;

var
  DatabaseForm: TDatabaseForm;

implementation

{$R *.dfm}

{ the tables, made and filled with a few contacts the first time the program runs }
procedure TDatabaseForm.FormCreate(Sender: TObject);
begin
  ADOConnection1.Execute('CREATE TABLE IF NOT EXISTS groups (id INTEGER PRIMARY KEY, name VARCHAR(30))');
  ADOConnection1.Execute('CREATE TABLE IF NOT EXISTS contacts (id INTEGER PRIMARY KEY, name VARCHAR(40) NOT NULL, ' +
    'phone VARCHAR(20), email VARCHAR(60), favourite BOOLEAN, group_id INTEGER)');
  Groups.Open;
  if Groups.IsEmpty then
  begin
    Groups.AppendRecord([1, 'Family']);
    Groups.AppendRecord([2, 'Friends']);
    Groups.AppendRecord([3, 'Work']);
  end;
  Contacts.Open;
  if Contacts.IsEmpty then
  begin
    Contacts.AppendRecord([nil, 'Ann Lee', '555-0101', 'ann@example.com', True, 2]);
    Contacts.AppendRecord([nil, 'Bob Stone', '555-0102', 'bob@example.com', False, 3]);
    Contacts.AppendRecord([nil, 'Cleo Park', '555-0103', '', False, 1]);
    Contacts.First;
  end;
  ShowCount;
end;

{ the contacts whose name has the text typed: a filter of the dataset }
procedure TDatabaseForm.EditSearchChange(Sender: TObject);
begin
  if EditSearch.Text = '' then Contacts.Filtered := False
  else
  begin
    Contacts.Filter := 'name = ''' + StringReplace(EditSearch.Text, '''', '''''', [rfReplaceAll]) + '*''';
    Contacts.FilterOptions := [foCaseInsensitive];
    Contacts.Filtered := True;
  end;
  ShowCount;
end;

procedure TDatabaseForm.ContactsAfterScroll(DataSet: TDataSet);
begin
  ShowCount;
end;

procedure TDatabaseForm.ShowCount;
begin
  if Contacts.Active then
    LabelCount.Caption := Format('%d of %d', [Contacts.RecNo, Contacts.RecordCount]);
end;

{ the contacts as an XML document: an element each, its fields as elements, shown and saved as contacts.xml }
procedure TDatabaseForm.ButtonExportClick(Sender: TObject);
var
  Root, Node: IXMLNode;
  Mark: TBookmark;
  Count: Integer;
begin
  XMLDocument1.Active := False;
  XMLDocument1.XML.Clear;
  XMLDocument1.Active := True;
  XMLDocument1.Encoding := 'UTF-8';
  Root := XMLDocument1.AddChild('contacts');
  Count := 0;
  Mark := Contacts.GetBookmark;
  Contacts.DisableControls;
  try
    Contacts.First;
    while not Contacts.Eof do
    begin
      Node := Root.AddChild('contact');
      Node.Attributes['id'] := Contacts.FieldByName('id').AsInteger;
      if Contacts.FieldByName('favourite').AsBoolean then Node.Attributes['favourite'] := 'yes';
      Node.AddChild('name').Text := Contacts.FieldByName('name').AsString;
      Node.AddChild('phone').Text := Contacts.FieldByName('phone').AsString;
      if Contacts.FieldByName('email').AsString <> '' then
        Node.AddChild('email').Text := Contacts.FieldByName('email').AsString;
      Inc(Count);
      Contacts.Next;
    end;
    Contacts.GotoBookmark(Mark);
  finally
    Contacts.FreeBookmark(Mark);
    Contacts.EnableControls;
  end;
  Root.Attributes['count'] := Count;
  XMLDocument1.SaveToFile('contacts.xml');
  MemoXml.Lines.Assign(XMLDocument1.XML);
end;

end.
