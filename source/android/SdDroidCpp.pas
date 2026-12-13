unit SdDroidCpp;
{ C++ front end for Android programs, F3: the driver. It runs SdCppPrep2, SdCppLex2, SdCppParse and SdCppSem over
  a translation unit and lowers the resolved tree to SdDroidIr for SdDroidGen. It reports progress and errors
  through callbacks the IDE and cb6build share, as SdDroidComp does for the Pascal front end. F1 scaffold. }

interface

type
  { the C++ compilation of one project: its settings and its result; filled in F3 }
  TSdDroidCpp = class
  end;

implementation

end.
