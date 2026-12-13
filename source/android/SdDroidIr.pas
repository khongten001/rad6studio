unit SdDroidIr;
{ The intermediate representation that both front ends lower to. The Pascal front end (SdPasCheck's tree)
  and the C++ front end (SdCppParse + SdCppSem) build one of these; SdDroidGen turns it into Dalvik and
  SdApk packs and signs the .apk. A node carries only resolved semantics - names, overloads and types are
  already decided by the front end - so the code generator needs no lookups.

  F1 scaffold: the node kinds and the base node, listed in D6Studio.dpr so the unit compiles in the IDE.
  The typed fields the passes fill (symbol, type, children, literal values) are added with SdDroidGen in F3. }

interface

type
  { what a node is. The statement kinds and the expression kinds are kept in two runs so a walker can tell
    them apart without a second tag. }
  TSdIrKind = (
    { statements }
    ikBlock, ikVarDecl, ikAssign, ikCall, ikIf, ikWhile, ikRepeat, ikFor, ikCase,
    ikTry, ikRaise, ikGoto, ikLabel,
    { expressions }
    ikIdent, ikField, ikIndex, ikDeref, ikAddr, ikConst, ikStr, ikBin, ikUn, ikCast,
    ikNew, ikDelete, ikSet, ikArrayConst);

  TSdIrNode = class
  public
    Kind: TSdIrKind;
    { the source position, for a message in the IDE's Messages view }
    FileName: string;
    Line, Col: Integer;
  end;

implementation

end.
