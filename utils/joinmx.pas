{*****************************************************************************}
{*                               SOLVER UTILITY                              *}
{*                                  joinmx                                   *}
{*                      joins two MX files side by side                      *}
{*                                                                           *}
{*  Original Author: WSC Gurney                                              *}
{*  Ported to Free Pascal: 2026                                              *}
{*****************************************************************************}
program joinmx;

{$mode objfpc}{$H-}

uses TurboP, MxFiler;

type
  FileInfo = record
    Name: array[1..3] of string;
    Id: array[1..3] of MxFilid;
    Rows, Cols: array[1..3] of Integer;
    Offset: Integer;
  end;

procedure WriteHeader;
begin
  WriteLn;
  WriteLn;
  WriteLn('****************  joinmx  Rev ' + Version + '  *******************');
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
  WriteLn('Useage  : joinmx <name1> <name2> [-o <name3> -d <NoOfRows>]');
  WriteLn;
  WriteLn('Function: <name1>.mx + <name2>.mx -------> <name3>.mx');
  WriteLn('           If -o not used then output goes to union.mx.  ');
  WriteLn('           Join happens side-by side, with <name2> offset');
  WriteLn('           NoOfRows below start of <name1>. If -d is not   ');
  WriteLn('           used NoOfRows=0. All empty slots ---> NoEntry');
end;

procedure ParseCommandLine(var F: FileInfo);
var
  an, TS, Ep, Cnt, i: Integer;
  temp: string;
  Sel: Char;
begin
  an := 1;
  Cnt := 0;
  F.Name[1] := '';
  F.Name[2] := '';
  F.Name[3] := 'union.mx';
  F.Offset := 0;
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
        'd':
          if Length(temp) > 0 then
          begin
            IntVAL(temp, TS, Ep);
            if Ep = 0 then F.Offset := TS;
          end
          else if an < ParamCount then
          begin
            temp := ParamStr(an + 1);
            TurboP.Trim(temp);
            IntVAL(temp, TS, Ep);
            if Ep = 0 then
            begin
              F.Offset := TS;
              an := an + 1;
            end;
          end;
        'o':
          if Length(temp) > 0 then
            F.Name[3] := temp
          else if an < ParamCount then
          begin
            temp := ParamStr(an + 1);
            TurboP.Trim(temp);
            F.Name[3] := temp;
            an := an + 1;
          end;
      end;
    end
    else
    begin
      Cnt := Cnt + 1;
      if Cnt < 3 then F.Name[Cnt] := temp;
    end;
    an := an + 1;
  end;
  for i := 1 to 3 do
    if (Length(F.Name[i]) > 0) and (Pos('.mx', F.Name[i]) = 0) then
      F.Name[i] := F.Name[i] + '.mx';
end;

procedure OpenFiles(var F: FileInfo; var AllOpen: Boolean);
var
  i: Integer;
  OK: array[1..3] of Boolean;
  LRows, LCols: LongInt;
begin
  AllOpen := True;
  with F do
    for i := 1 to 3 do
      if Length(Name[i]) = 0 then
        OK[i] := False
      else if not (i = 3) then
      begin
        OpenMX(Id[i], Name[i], LRows, LCols);
        Rows[i] := LRows;
        Cols[i] := LCols;
        OK[i] := (MxResult = 0);
      end
      else
      begin
        Cols[3] := Cols[1] + Cols[2];
        NewMX(Id[3], Name[3], Cols[3]);
        OK[3] := (MxResult = 0);
      end;
  AllOpen := OK[1] and OK[2] and OK[3];
  if not AllOpen then
    for i := 1 to 3 do
      if OK[i] then
        CloseMX(F.Id[i])
      else if Length(F.Name[i]) > 0 then
        WriteLn('Failed to open ', F.Name[i])
      else
        WriteLn('Null input file');
end;

procedure CloseFiles(var F: FileInfo);
var
  i: Integer;
begin
  for i := 1 to 3 do CloseMX(F.Id[i]);
end;

procedure JoinFiles(var F: FileInfo);
var
  LeftRows, RightRows, OutRows, LeftRow, RightRow, OutRow: Integer;
  LeftDisp, RightDisp, RCol, OutCol: Integer;
  CurVal: Double;
begin
  with F do
  begin
    if Offset >= 0 then
    begin
      LeftRows := Rows[1];
      RightRows := Rows[2] + Offset;
      LeftDisp := 0;
      RightDisp := -Offset;
    end
    else
    begin
      LeftRows := Rows[1] - Offset;
      RightRows := Rows[2];
      LeftDisp := Offset;
      RightDisp := 0;
    end;
    if RightRows > LeftRows then
      OutRows := RightRows
    else
      OutRows := LeftRows;
    for OutRow := 1 to OutRows do
    begin
      LeftRow := OutRow + LeftDisp;
      RightRow := OutRow + RightDisp;
      for OutCol := 1 to Cols[3] do
      begin
        if OutCol <= Cols[1] then
        begin
          if (LeftRow < 1) or (LeftRow > Rows[1]) then
            CurVal := NoEntry
          else
            ReadElement(Id[1], LeftRow, OutCol, CurVal);
        end
        else
        begin
          if (RightRow < 1) or (RightRow > Rows[2]) then
            CurVal := NoEntry
          else
          begin
            RCol := OutCol - Cols[1];
            ReadElement(Id[2], RightRow, RCol, CurVal);
          end;
        end;
        WriteElement(Id[3], OutRow, OutCol, CurVal);
      end;
    end;
  end;
end;

{****************************************************************************}
{*                                MAIN PROGRAM                              *}
{****************************************************************************}

var
  F: FileInfo;
  AllFilesOpen: Boolean;

begin
  WriteHeader;
  if ParamCount < 2 then
    DisplayUseage
  else
  begin
    ParseCommandLine(F);
    OpenFiles(F, AllFilesOpen);
    if AllFilesOpen then
    begin
      Write(F.Name[1], ' + ', F.Name[2]);
      WriteLn(' ------> ', F.Name[3]);
      JoinFiles(F);
      CloseFiles(F);
    end;
  end;
  WriteFooter;
end.
