unit SdCppParse;
{ C++ front end for Android programs, F2: the parser for C++Builder 6's C++ dialect, producing a syntax tree
  that SdCppSem resolves and SdDroidCpp lowers to SdDroidIr. Declarations, statements and expressions of the
  supported subset only; what the Android compiler refuses is reported by SdDroidCppRules. F1 scaffold. }

interface

type
  { the parser state: token stream, current scope; filled in F2 }
  TSdCppParser = class
  end;

implementation

end.
