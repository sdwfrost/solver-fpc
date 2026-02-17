{*****************************************************************************}
{*                               SOLVER UTILITY                              *}
{*                                    txmx                                   *}
{*                      converts text files to MX format                     *}
{*                                                                           *}
{*  Original Author: WSC Gurney                                              *}
{*  Ported to Free Pascal: 2026                                              *}
{*****************************************************************************}
program txmx;

{$mode objfpc}{$H-}

uses TurboP, MxFiler;

type
  NArray = array[1..20] of string;

var
  NameArray: NArray;
  FileCount, FileNumber: Integer;

procedure WriteHeader;
begin
  WriteLn;
  WriteLn;
  WriteLn('*****************  txmx  Rev ' + Version + '  ********************');
  WriteLn;
end;

procedure WriteFooter;
begin
  WriteLn;
  WriteLn('*******************************************************');
  WriteLn;
end;

procedure DisplayUseage;
begin
  WriteLn('Useage  : txmx <name1> [<name2>  <name3> ... ]');
  WriteLn;
  WriteLn('Function: <name> {or name.mx} -------> <name>.mx');
end;

procedure ReadNextNumber(var NS: string; var T: Text);
const
  FirstChar = ['+', '-', '0'..'9'];
  GoodChar = ['+', '-', '0'..'9', '.', 'e', 'E'];
  NEChar = ['n', 'N', 'o', 'O', 'e', 'E', 't', 'T', 'r', 'R', 'y', 'Y'];
var
  ch: Char;
  NoEntryStr: string;
  Found, NoMoreChars, Finished, EndOfLine, PossNoEntry, NullEntry: Boolean;
begin
  ch := ' ';
  PossNoEntry := False;
  NoEntryStr := '';
  NullEntry := False;
  if not Eof(T) then
    repeat
      Read(T, ch);
      if PossNoEntry then
      begin
        if ch in NEChar then
        begin
          if ch in ['A'..'Z'] then
            ch := Chr(Ord(ch) + 32);
          NoEntryStr := NoEntryStr + ch;
        end
        else
        begin
          NoEntryStr := '';
          PossNoEntry := False;
        end;
        NullEntry := (NoEntryStr = 'noentry');
      end
      else if ch in ['n', 'N'] then
      begin
        PossNoEntry := True;
        NoEntryStr := 'n';
      end;
      if Eof(T) then
        NoMoreChars := True
      else
        NoMoreChars := Eoln(T);
      Found := (ch in FirstChar);
    until Found or NullEntry or NoMoreChars;
  if NoMoreChars then
  begin
    if ch in ['0'..'9'] then NS := ch else NS := '';
  end
  else if NullEntry then
    NS := 'NoEntry'
  else
  begin
    NS := ch;
    repeat
      Read(T, ch);
      if (ch in GoodChar) and (Length(NS) < 250) then
        NS := NS + ch;
      if Eof(T) then
        EndOfLine := True
      else
        EndOfLine := Eoln(T);
      Finished := not (ch in GoodChar);
    until Finished or EndOfLine;
    while (Length(NS) > 0) and (NS[Length(NS)] in ['e', 'E']) do
      System.Delete(NS, Length(NS), 1);
  end;
end;

procedure ConvertNextNumber(var N: Double; var T: Text);
var
  NumStr: string;
  Ep: Integer;
begin
  ReadNextNumber(NumStr, T);
  if (NumStr = 'NoEntry') or (Length(NumStr) = 0) then
    Ep := 1
  else
    DblVAL(NumStr, N, Ep);
  if Ep > 0 then N := NoEntry;
end;

procedure GetMxDimensions(var T: Text; var Fn: string; var Rows, Cols: Integer);
var
  ColsInCurRow: Integer;
  dummy: string;
  EndOfRow, NotSquare: Boolean;
  RS, CS: string;
begin
  Rows := 0;
  Cols := 0;
  NotSquare := False;
  Write(Fn, ': ');
  repeat
    ColsInCurRow := 0;
    repeat
      ReadNextNumber(dummy, T);
      if (Length(dummy) > 0) then
        ColsInCurRow := ColsInCurRow + 1;
      if Eof(T) then
        EndOfRow := True
      else
        EndOfRow := Eoln(T);
    until EndOfRow;
    if ColsInCurRow > 0 then Rows := Rows + 1;
    if ColsInCurRow > Cols then
    begin
      Cols := ColsInCurRow;
      if Rows > 1 then NotSquare := True;
    end;
    if ColsInCurRow < Cols then
      if not (Eof(T) and (ColsInCurRow = 0)) then
        NotSquare := True;
  until Eof(T);
  IntegerToString(Rows, RS);
  IntegerToString(Cols, CS);
  Write(RS, ' rows of ', CS, ' cols.');
  if NotSquare then
    WriteLn(' (NB: MISSING VALUES)')
  else
    WriteLn;
  Reset(T);
end;

procedure ParseCommandLine(var Cnt: Integer; var Names: NArray);
var
  an: Integer;
  temp: string;
begin
  an := 1;
  Cnt := 0;
  while an <= ParamCount do
  begin
    temp := ParamStr(an);
    TurboP.Trim(temp);
    if (Length(temp) > 0) and (temp[1] = '-') then
    begin
      { skip flags }
    end
    else
    begin
      Cnt := Cnt + 1;
      Names[Cnt] := temp;
    end;
    an := an + 1;
  end;
end;

procedure OpenTextFile(var T: Text; var Name: string; var Opened: Boolean);
var
  fname: string;
  Openable: Boolean;
begin
  fname := Name;
  Opened := False;
  if Length(fname) > 0 then
  begin
    Openable := TurboP.FileExists(fname);
    if not Openable then
      if Pos('.tx', fname) = 0 then
      begin
        fname := fname + '.tx';
        Openable := TurboP.FileExists(fname);
      end;
    if Openable then
      if Pos('.mx', fname) = 0 then
      begin
        Name := fname;
        {$I-}
        Assign(T, Name);
        Reset(T);
        {$I+}
        Opened := (IOResult = 0);
      end
      else
        WriteLn('txmx : Cannot process Mx file')
    else
    begin
      WriteLn('Failed to find ', Name);
      if Pos('.tx', Name) = 0 then
        WriteLn('            or ', fname);
    end;
  end;
end;

procedure MakeMxFile(var T: Text; var N: string; RowsInFile, Cols: Integer);
var
  M: MxFilid;
  OutName: string;
  Row, CurCol, tp: Integer;
  CurVal: Double;
  EndOfRow: Boolean;
begin
  OutName := N;
  tp := Pos('.tx', OutName);
  if tp > 0 then System.Delete(OutName, tp, 3);
  OutName := OutName + '.mx';
  NewMX(M, OutName, Cols);
  if MxResult > 0 then
    WriteLn('Cant open ', OutName)
  else
  begin
    WriteLn('Conversion ---> ', OutName);
    Row := 0;
    while not Eof(T) do
    begin
      Row := Row + 1;
      CurCol := 0;
      EndOfRow := False;
      while not EndOfRow do
      begin
        CurCol := CurCol + 1;
        ConvertNextNumber(CurVal, T);
        if (Row <= RowsInFile) and (CurCol <= Cols) then
          WriteElement(M, Row, CurCol, CurVal);
        EndOfRow := Eof(T);
        if not EndOfRow then EndOfRow := Eoln(T);
      end;
    end;
    CloseMX(M);
  end;
  Close(T);
end;

procedure ConvertFile(var N: string);
var
  T: Text;
  FileOpen: Boolean;
  Rows, Cols: Integer;
begin
  OpenTextFile(T, N, FileOpen);
  if FileOpen then
  begin
    GetMxDimensions(T, N, Rows, Cols);
    if (Cols = 0) then
      WriteLn('No Conversion')
    else
      MakeMxFile(T, N, Rows, Cols);
  end;
  WriteLn;
end;

{****************************************************************************}
{*                                MAIN PROGRAM                              *}
{****************************************************************************}

begin
  WriteHeader;
  if ParamCount < 1 then
    DisplayUseage
  else
  begin
    ParseCommandLine(FileCount, NameArray);
    for FileNumber := 1 to FileCount do
      ConvertFile(NameArray[FileNumber]);
  end;
  WriteFooter;
end.
