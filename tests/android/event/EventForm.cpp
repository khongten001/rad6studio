// EventForm.cpp - a C++ Android form whose Button1 has an OnClick handler (the form's .dfm names Button1Click).
// Written the way a user edits it: the class and main() as the IDE made them, the handler out of class after main().
// The build regenerates the form part from the .dfm (Button1, its OnClick wired) and keeps this handler.
class TForm1 : public TForm {
public:
  TForm1(TComponent *Owner) { }
  void _DfmLoad() { }
};
int main() {
  TForm1 *f = new TForm1((TComponent *)0);
  f->Show();
  return 0;
}

void __fastcall TForm1::Button1Click(TObject *Sender)
{
  ShowMessage("OK event");
}
