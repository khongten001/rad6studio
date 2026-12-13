unit SdCppPrep2;
{ C++ front end for Android programs, F2: preprocessing. Phase 1 reuses C++Builder 6's cpp32 (SdCppPrep already
  runs it and maps a line back to its file), so the front end reads restored text; Phase 2 makes this unit a
  built-in preprocessor and drops the external process. F1 scaffold: the unit exists and compiles. }

interface

type
  { a restored translation unit, line for line; filled in F2 }
  TSdCppUnit = class
  end;

implementation

end.
