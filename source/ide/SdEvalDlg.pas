{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdEvalDlg;

{ D6 Studio - Run | Evaluate/Modify: evaluates an expression in the stopped program and
  assigns a new value to it. }

interface

uses
  SysUtils, Classes, Forms, StdCtrls, ExtCtrls, ActnList, SdDbgEval, SdDbgEngine;

type
  { Expr's value with calls and visualizers, as Evaluate shows it; Value given to Expr }
  TEvalFunc = function(const Expr: string; out V: TDbgVar; out Err: string): Boolean of object;
  TModifyFunc = function(const Expr, Value: string; out Err: string): Boolean of object;

  TEvalDlg = class(TForm)
    lblExpr: TLabel;
    lblResult: TLabel;
    lblNewValue: TLabel;
    edExpr: TEdit;
    mmResult: TMemo;
    edNewValue: TEdit;
    Actions: TActionList;
    aEvaluate: TAction;
    aModify: TAction;
    pnlFooter: TPanel;
    lnFooter: TShape;
    btnEvaluate: TButton;
    btnModify: TButton;
    btnClose: TButton;
    btnHelp: TButton;
    procedure FormCreate(Sender: TObject);
    procedure aEvaluateExecute(Sender: TObject);
    procedure aModifyExecute(Sender: TObject);
    procedure ExprUpdate(Sender: TObject);
  private
    FEvaluate: TEvalFunc;
    FModify: TModifyFunc;
    FOnModified: TNotifyEvent;
    FOnVisualize: TDbgVarsEvent;
  public
    { OnModified: a value of the program was changed (the debugger views show old values);
      OnVisualize: the IDE's part of the visualizers, on the result }
    class procedure Execute(AOwner: TComponent; Evaluate: TEvalFunc; Modify: TModifyFunc; const InitialExpr: string;
      OnModified: TNotifyEvent; OnVisualize: TDbgVarsEvent);
  end;

var
  EvalDlg: TEvalDlg;

implementation

uses
  SdUI;

{$R *.dfm}

procedure TEvalDlg.FormCreate(Sender: TObject);
begin
  UIPrepareForm(Self);
end;

{ both commands need an expression }
procedure TEvalDlg.ExprUpdate(Sender: TObject);
begin
  TAction(Sender).Enabled := Trim(edExpr.Text) <> '';
end;

procedure TEvalDlg.aEvaluateExecute(Sender: TObject);
var
  V: TDbgVar;
  Err: string;
begin
  if Trim(edExpr.Text) = '' then Exit;
  if FEvaluate(edExpr.Text, V, Err) then
  begin
    CallVarsEvent(FOnVisualize, V);
    mmResult.Text := V.Value;
  end
  else
    mmResult.Text := Err;
  edExpr.SelectAll;
end;

procedure TEvalDlg.aModifyExecute(Sender: TObject);
var
  Err: string;
begin
  if Trim(edExpr.Text) = '' then Exit;
  { with calls, as Evaluate: the expression is the one evaluated }
  if FModify(edExpr.Text, edNewValue.Text, Err) then
  begin
    aEvaluate.Execute;
    if Assigned(FOnModified) then FOnModified(Self);
  end
  else
    mmResult.Text := Err;
end;

class procedure TEvalDlg.Execute(AOwner: TComponent; Evaluate: TEvalFunc; Modify: TModifyFunc; const InitialExpr: string;
  OnModified: TNotifyEvent; OnVisualize: TDbgVarsEvent);
var
  D: TEvalDlg;
begin
  D := TEvalDlg.Create(AOwner);
  try
    D.FEvaluate := Evaluate;
    D.FModify := Modify;
    D.FOnModified := OnModified;
    D.FOnVisualize := OnVisualize;
    D.edExpr.Text := InitialExpr;
    if InitialExpr <> '' then D.aEvaluate.Execute;
    D.ShowModal;
  finally
    D.Free;
  end;
end;

end.