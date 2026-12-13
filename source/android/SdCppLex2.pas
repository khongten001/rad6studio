unit SdCppLex2;
{ C++ front end for Android programs, F2: the tokenizer for the C++Builder 6 dialect the Android compiler
  accepts. It reads the text cpp32 restored (SdCppPrep2), keeps comments and string/char literals, and feeds
  SdCppParse. F1 scaffold: the unit exists, compiles and is ready to grow; the scanner itself comes in F2. }

interface

type
  { the scanner: its cursor and lookahead ring are filled in F2 }
  TSdCppScanner = class
  end;

implementation

end.
