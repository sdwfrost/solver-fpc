{*****************************************************************************}
{*                               SOLVER UTILITY                              *}
{*                                    mxtx                                   *}
{*                      converts MX files to text format                     *}
{*                                                                           *}
{*  Original Author: WSC Gurney                                              *}
{*  Ported to Free Pascal: 2026                                              *}
{*****************************************************************************}
program mxtx;

{$mode objfpc}{$H-}

uses TurboP, MxFiler;

type
  NArray = array[1..20] of string;

var
  NameArray: NArray;
  FileCount, FileNumber: Integer;
  SigFig: Integer;

procedure WriteHeader;
begin
  WriteLn;
  WriteLn;
  WriteLn('****************** mxtx  Rev ' + Version + ' *********************');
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
  WriteLn('Useage  : mxtx [-p <num>] <name1> [<name2>  <name3> ... ]');
  WriteLn;
  WriteLn('Function: <name>.mx -------> <name>.tx');
  WriteLn('Sig Figs: 6 by default, <num> if -p used');
end;

procedure Convert(var Fid: MxFilid; var OutF: Text;
  RowsInFile, ColsInFile, SF: Integer);
var
  OutStr, Pad: string;
  ElVal: Double;
  Row, Col: Integer;
begin
  Pad := ' ';
  for Row := 1 to RowsInFile do
  begin
    for Col := 1 to ColsInFile do
    begin
      ReadElement(Fid, Row, Col, ElVal);
      if ElVal = NoEntry then
        OutStr := 'NoEntry'
      else
        RealToString(ElVal, SF, OutStr);
      while Length(OutStr) < (SF + 8) do
        OutStr := OutStr + Pad;
      Write(OutF, OutStr);
    end;
    WriteLn(OutF);
  end;
end;

procedure ParseCommandLine(var S: Integer; var Cnt: Integer; var Names: NArray);
var
  an, TS, Ep: Integer;
  temp: string;
  Sel: Char;
begin
  an := 1;
  Cnt := 0;
  S := 6;
  Ep := 0;
  TS := 0;
  while an <= ParamCount do
  begin
    temp := ParamStr(an);
    TurboP.Trim(temp);
    if (Length(temp) > 0) and (temp[1] = '-') then
    begin
      if Length(temp) = 1 then
        Sel := '?'
      else
        Sel := temp[2];
      System.Delete(temp, 1, 2);
      case Sel of
        'p':
          if Length(temp) = 0 then
          begin
            if an < ParamCount then
            begin
              temp := ParamStr(an + 1);
              TurboP.Trim(temp);
              IntVAL(temp, TS, Ep);
              if Ep = 0 then
              begin
                S := TS;
                an := an + 1;
              end;
            end;
          end
          else
          begin
            IntVAL(temp, TS, Ep);
            if Ep = 0 then S := TS;
          end;
      end;
    end
    else
    begin
      Cnt := Cnt + 1;
      Names[Cnt] := temp;
    end;
    an := an + 1;
  end;
end;

procedure MakeTextFile(Fn, Sf: Integer; Names: NArray);
var
  iname, oname: string;
  Fid: MxFilid;
  OutF: Text;
  RowsInFile, ColsInFile: LongInt;
  tp: Integer;
begin
  iname := Names[Fn];
  oname := iname;
  tp := Pos('.mx', oname);
  if tp > 0 then System.Delete(oname, tp, 3);
  oname := oname + '.tx';
  OpenMX(Fid, iname, RowsInFile, ColsInFile);
  if MxResult <> 0 then
    WriteLn('Unable to open ', iname)
  else if (RowsInFile = 0) or (ColsInFile = 0) then
  begin
    WriteLn(iname, ' empty: no conversion');
    CloseMX(Fid);
  end
  else
  begin
    {$I-}
    Assign(OutF, oname);
    Rewrite(OutF);
    {$I+}
    if IOResult <> 0 then
    begin
      WriteLn('cant create ', oname);
      CloseMX(Fid);
    end
    else
    begin
      WriteLn(iname, ' -------> ', oname);
      Convert(Fid, OutF, RowsInFile, ColsInFile, Sf);
      CloseMX(Fid);
      Close(OutF);
    end;
  end;
end;

{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

begin
  WriteHeader;
  if ParamCount < 1 then
    DisplayUseage
  else
  begin
    ParseCommandLine(SigFig, FileCount, NameArray);
    for FileNumber := 1 to FileCount do
      MakeTextFile(FileNumber, SigFig, NameArray);
  end;
  WriteFooter;
end.
