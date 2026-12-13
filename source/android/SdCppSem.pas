unit SdCppSem;
{ C++ front end for Android programs, F3: name lookup, overload resolution, access control and the small fixed
  template set (Set<>, DynamicArray<>). Its results are written into the SdDroidIr nodes, so SdDroidGen needs
  no lookups. F1 scaffold. }

interface

type
  { the semantic analyser: scopes and the overload table; filled in F3 }
  TSdCppSem = class
  end;

implementation

end.
