{*****************************************************************************}
{*                               SOLVER UTILITY                              *}
{*                                   mx2csv                                  *}
{*                   converts MX files to CSV or TSV format                  *}
{*                                                                           *}
{*  Original Author: WSC Gurney (mxtx)                                      *}
{*  CSV/TSV variant: 2026                                                    *}
{*****************************************************************************}
program mx2csv;

{$mode objfpc}{$H-}

uses SysUtils, TurboP, MxFiler;

type
  NArray = array[1..20] of string;

var
  NameArray: NArray;
  FileCount, FileNumber: Integer;
  SigFig: Integer;
  UseTab: Boolean;
  IncludeHeader: Boolean;
  OutputName: string;

procedure WriteHeader;
begin
  WriteLn;
  WriteLn('****************** mx2csv  Rev ' + Version + ' *********************');
  WriteLn;
end;

procedure WriteFooter;
begin
  WriteLn;
  WriteLn('*******************************************************');
  WriteLn;
end;

procedure DisplayUsage;
begin
  WriteLn('Usage  : mx2csv [options] <name1> [<name2> ... ]');
  WriteLn;
  WriteLn('Options:');
  WriteLn('  -d tab   Use tab delimiter (default: comma)');
  WriteLn('  -p <num> Significant figures (default: 6)');
  WriteLn('  -h       Include header row (Col1,Col2,...,ColN)');
  WriteLn('  -o <file> Output file (default: <name>.csv or <name>.tsv)');
  WriteLn;
  WriteLn('Function: <name>.mx -------> <name>.csv (or .tsv)');
end;

procedure Convert(var Fid: MxFilid; var OutF: Text;
  RowsInFile, ColsInFile, SF: Integer; Delim: Char);
var
  OutStr: string;
  ElVal: Double;
  Row, Col: Integer;
  ColStr: string;
begin
  { Write header row if requested }
  if IncludeHeader then
  begin
    for Col := 1 to ColsInFile do
    begin
      IntegerToString(Col, ColStr);
      if Col > 1 then
        Write(OutF, Delim);
      Write(OutF, 'Col', ColStr);
    end;
    WriteLn(OutF);
  end;

  { Write data rows }
  for Row := 1 to RowsInFile do
  begin
    for Col := 1 to ColsInFile do
    begin
      if Col > 1 then
        Write(OutF, Delim);
      ReadElement(Fid, Row, Col, ElVal);
      if ElVal = NoEntry then
        OutStr := ''
      else
        RealToString(ElVal, SF, OutStr);
      Write(OutF, OutStr);
    end;
    WriteLn(OutF);
  end;
end;

procedure ParseCommandLine(var S: Integer; var Cnt: Integer; var Names: NArray);
var
  an, TS, Ep: Integer;
  temp: string;
begin
  an := 1;
  Cnt := 0;
  S := 6;
  UseTab := False;
  IncludeHeader := False;
  OutputName := '';
  while an <= ParamCount do
  begin
    temp := ParamStr(an);
    TurboP.Trim(temp);
    if (Length(temp) > 0) and (temp[1] = '-') then
    begin
      if Length(temp) < 2 then
      begin
        an := an + 1;
        Continue;
      end;
      case temp[2] of
        'p':
        begin
          System.Delete(temp, 1, 2);
          if Length(temp) = 0 then
          begin
            if an < ParamCount then
            begin
              an := an + 1;
              temp := ParamStr(an);
              TurboP.Trim(temp);
              IntVAL(temp, TS, Ep);
              if Ep = 0 then
                S := TS;
            end;
          end
          else
          begin
            IntVAL(temp, TS, Ep);
            if Ep = 0 then S := TS;
          end;
        end;
        'd':
        begin
          System.Delete(temp, 1, 2);
          if Length(temp) = 0 then
          begin
            if an < ParamCount then
            begin
              an := an + 1;
              temp := ParamStr(an);
              TurboP.Trim(temp);
            end;
          end;
          if (temp = 'tab') or (temp = 'TAB') or (temp = 'tsv') then
            UseTab := True;
        end;
        'h':
          IncludeHeader := True;
        'o':
        begin
          System.Delete(temp, 1, 2);
          if Length(temp) = 0 then
          begin
            if an < ParamCount then
            begin
              an := an + 1;
              OutputName := ParamStr(an);
            end;
          end
          else
            OutputName := temp;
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

procedure MakeCSVFile(Fn, Sf: Integer; Names: NArray);
var
  iname, oname: string;
  Fid: MxFilid;
  OutF: Text;
  RowsInFile, ColsInFile: LongInt;
  tp: Integer;
  Delim: Char;
begin
  iname := Names[Fn];
  if OutputName <> '' then
    oname := OutputName
  else
  begin
    oname := iname;
    tp := Pos('.mx', oname);
    if tp > 0 then System.Delete(oname, tp, 3);
    if UseTab then
      oname := oname + '.tsv'
    else
      oname := oname + '.csv';
  end;

  if UseTab then
    Delim := #9
  else
    Delim := ',';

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
      WriteLn('Cannot create ', oname);
      CloseMX(Fid);
    end
    else
    begin
      WriteLn(iname, ' -------> ', oname);
      Convert(Fid, OutF, RowsInFile, ColsInFile, Sf, Delim);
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
    DisplayUsage
  else
  begin
    ParseCommandLine(SigFig, FileCount, NameArray);
    for FileNumber := 1 to FileCount do
      MakeCSVFile(FileNumber, SigFig, NameArray);
  end;
  WriteFooter;
end.
