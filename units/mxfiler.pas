{******************************************************************************}
{*                                                                            *}
{*                               mxfiler.pas                                  *}
{*                                                                            *}
{*                    MxFile binary I/O - ported to Free Pascal               *}
{*                                                                            *}
{*  Original Authors: WSC Gurney, DAJ Middleton, G Watt                       *}
{*  Ported to Free Pascal: 2026                                               *}
{*                                                                            *}
{******************************************************************************}

unit MxFiler;

{$mode objfpc}{$H-}

interface

uses Math, TurboP;

const
  NoEntry = 1.1763452657E308;

type
  MxRec = record
    case Integer of
      0: (Data: Double);
      1: (NoOfCols, NoOfRecs: LongInt);
      2: (S: packed array[1..8] of Char);
  end;

  MxType = (DoubleType, LongIntType);

  MxFilid = record
    F: file;
    IsOpen: Boolean;
    Name: string;
    NoOfCols: LongInt;
    NoOfRecs: LongInt;
    MaxRows: LongInt;
  end;

function MxResult: Integer;
procedure NewMX(var Id: MxFilid; var name: string; Cols: LongInt);
procedure CloseMX(var Id: MxFilid);
procedure OpenMX(var Id: MxFilid; var name: string; var Rows, Cols: LongInt);
procedure ReadElement(var Id: MxFilid; Row, Col: LongInt; var value: Double);
procedure WriteElement(var Id: MxFilid; Row, Col: LongInt; value: Double);
procedure SwapMxRec(var M: MxRec; Kind: MxType);

implementation

const
  MxRecSize = 8;
  MaxMxRecs = 268435455;

var
  LocMxResult: Integer;

procedure SwapMxRec(var M: MxRec; Kind: MxType);
var
  tmp: Char;
begin
  {$IFDEF ENDIAN_LITTLE}
  if Kind = LongIntType then
  begin
    { swap first 4-byte integer }
    tmp := M.S[1]; M.S[1] := M.S[4]; M.S[4] := tmp;
    tmp := M.S[2]; M.S[2] := M.S[3]; M.S[3] := tmp;
    { swap second 4-byte integer }
    tmp := M.S[5]; M.S[5] := M.S[8]; M.S[8] := tmp;
    tmp := M.S[6]; M.S[6] := M.S[7]; M.S[7] := tmp;
  end
  else
  begin
    { swap 8-byte double }
    tmp := M.S[1]; M.S[1] := M.S[8]; M.S[8] := tmp;
    tmp := M.S[2]; M.S[2] := M.S[7]; M.S[7] := tmp;
    tmp := M.S[3]; M.S[3] := M.S[6]; M.S[6] := tmp;
    tmp := M.S[4]; M.S[4] := M.S[5]; M.S[5] := tmp;
  end;
  {$ENDIF}
end;

procedure NewMX(var Id: MxFilid; var name: string; Cols: LongInt);
var
  Header: MxRec;
  BytesWritten: LongInt;
begin
  Header.NoOfCols := Cols;
  Header.NoOfRecs := 1;
  { MxFiles are stored in big-endian format }
  {$IFDEF ENDIAN_LITTLE}
  SwapMxRec(Header, LongIntType);
  {$ENDIF}
  if Length(name) = 0 then
    LocMxResult := 1
  else
  begin
    if Pos('.mx', name) = 0 then
      name := name + '.mx';
    {$I-}
    Assign(Id.F, name);
    Rewrite(Id.F, 1);
    {$I+}
    if IOResult <> 0 then
      LocMxResult := 2
    else
    begin
      BlockWrite(Id.F, Header, MxRecSize, BytesWritten);
      if BytesWritten = MxRecSize then
      begin
        Id.Name := name;
        Id.NoOfCols := Cols;
        Id.NoOfRecs := 1;
        Id.MaxRows := (MaxMxRecs - 1) div Cols;
        Id.IsOpen := True;
        LocMxResult := 0;
      end
      else
      begin
        Close(Id.F);
        Id.IsOpen := False;
        Id.Name := '';
        Id.NoOfCols := 0;
        Id.NoOfRecs := 0;
        LocMxResult := 4;
      end;
    end;
  end;
end;

procedure CloseMX(var Id: MxFilid);
var
  H: MxRec;
  BytesWritten: LongInt;
begin
  if not Id.IsOpen then
    LocMxResult := 6
  else
  begin
    Seek(Id.F, 0);
    H.NoOfCols := Id.NoOfCols;
    H.NoOfRecs := Id.NoOfRecs;
    {$IFDEF ENDIAN_LITTLE}
    SwapMxRec(H, LongIntType);
    {$ENDIF}
    BlockWrite(Id.F, H, MxRecSize, BytesWritten);
    if BytesWritten = MxRecSize then
      LocMxResult := 0
    else
      LocMxResult := 6;
    Close(Id.F);
    Id.IsOpen := False;
    Id.Name := '';
    Id.NoOfRecs := 0;
    Id.NoOfCols := 0;
  end;
end;

procedure OpenMX(var Id: MxFilid; var name: string; var Rows, Cols: LongInt);
var
  Header: MxRec;
  BytesRead: LongInt;
begin
  if Length(name) = 0 then
  begin
    LocMxResult := 1;
    Rows := 0;
    Cols := 0;
  end
  else
  begin
    if Pos('.mx', name) = 0 then
      name := name + '.mx';
    {$I-}
    Assign(Id.F, name);
    Reset(Id.F, 1);
    {$I+}
    if IOResult <> 0 then
    begin
      LocMxResult := 3;
      Rows := 0;
      Cols := 0;
      Id.IsOpen := False;
    end
    else
    begin
      BlockRead(Id.F, Header, MxRecSize, BytesRead);
      {$IFDEF ENDIAN_LITTLE}
      SwapMxRec(Header, LongIntType);
      {$ENDIF}
      if BytesRead = MxRecSize then
      begin
        Cols := Header.NoOfCols;
        if Header.NoOfRecs = 1 then
          Rows := 0
        else
          Rows := (Header.NoOfRecs - 1) div Header.NoOfCols;
        Id.Name := name;
        Id.NoOfCols := Header.NoOfCols;
        Id.NoOfRecs := Header.NoOfRecs;
        Id.MaxRows := (MaxMxRecs - 1) div Cols;
        Id.IsOpen := True;
        LocMxResult := 0;
      end
      else
      begin
        Close(Id.F);
        Id.IsOpen := False;
        Id.Name := '';
        Id.NoOfCols := 0;
        Id.NoOfRecs := 0;
        Rows := 0;
        Cols := 0;
        LocMxResult := 4;
      end;
    end;
  end;
end;

procedure ExtendFile(var Id: MxFilid; ExtraEls: LongInt; var OK: Boolean);
var
  i: LongInt;
  Offset: LongInt;
  D: MxRec;
  BytesWritten: LongInt;
begin
  Offset := Id.NoOfRecs * MxRecSize;
  D.Data := NoEntry;
  {$IFDEF ENDIAN_LITTLE}
  SwapMxRec(D, DoubleType);
  {$ENDIF}
  Seek(Id.F, Offset);
  OK := (IOResult = 0);
  if OK then
    for i := 1 to ExtraEls do
    begin
      BlockWrite(Id.F, D, MxRecSize, BytesWritten);
      OK := OK and (BytesWritten = MxRecSize);
      if OK then
        Id.NoOfRecs := Id.NoOfRecs + 1;
    end;
end;

procedure ReadElement(var Id: MxFilid; Row, Col: LongInt; var value: Double);
var
  RecNo, Offset: LongInt;
  D: MxRec;
  BytesRead: LongInt;
  SeekOK: Boolean;
begin
  if not Id.IsOpen then
  begin
    value := NoEntry;
    LocMxResult := 10;
  end
  else if (Row < 1) or (Col < 1) or (Col > Id.NoOfCols) or (Row > Id.MaxRows) then
  begin
    value := NoEntry;
    LocMxResult := 11;
  end
  else
  begin
    RecNo := Col + (Row - 1) * Id.NoOfCols;
    if RecNo > (Id.NoOfRecs - 1) then
    begin
      value := NoEntry;
      LocMxResult := 11;
    end
    else
    begin
      Offset := RecNo * MxRecSize;
      {$I-}
      Seek(Id.F, Offset);
      {$I+}
      SeekOK := (IOResult = 0);
      if SeekOK then
      begin
        BlockRead(Id.F, D, MxRecSize, BytesRead);
        {$IFDEF ENDIAN_LITTLE}
        SwapMxRec(D, DoubleType);
        {$ENDIF}
      end
      else
        BytesRead := 0;
      if SeekOK and (BytesRead = MxRecSize) then
      begin
        value := D.Data;
        if IsNaN(value) then value := NoEntry;
        if IsInfinite(value) then value := NoEntry;
        LocMxResult := 0;
      end
      else
      begin
        value := NoEntry;
        LocMxResult := 12;
      end;
    end;
  end;
end;

procedure WriteElement(var Id: MxFilid; Row, Col: LongInt; value: Double);
var
  RecNo, Offset: LongInt;
  D: MxRec;
  OK: Boolean;
  BytesWritten: LongInt;
begin
  if not Id.IsOpen then
    LocMxResult := 20
  else if (Row < 1) or (Col < 1) or (Col > Id.NoOfCols) or (Row > Id.MaxRows) then
    LocMxResult := 21
  else
  begin
    RecNo := Col + (Row - 1) * Id.NoOfCols;
    if RecNo > Id.NoOfRecs then
      ExtendFile(Id, RecNo - Id.NoOfRecs, OK)
    else
      OK := True;
    if OK then
    begin
      if IsNaN(value) then value := NoEntry;
      if IsInfinite(value) then value := NoEntry;
      D.Data := value;
      Offset := RecNo * MxRecSize;
      {$I-}
      Seek(Id.F, Offset);
      {$I+}
      if IOResult <> 0 then
        LocMxResult := 22
      else
      begin
        {$IFDEF ENDIAN_LITTLE}
        SwapMxRec(D, DoubleType);
        {$ENDIF}
        BlockWrite(Id.F, D, MxRecSize, BytesWritten);
        if BytesWritten = MxRecSize then
        begin
          LocMxResult := 0;
          if RecNo = Id.NoOfRecs then
            Id.NoOfRecs := RecNo + 1;
          { Update header }
          {$I-}
          Seek(Id.F, 0);
          {$I+}
          if IOResult <> 0 then
            LocMxResult := 7
          else
          begin
            D.NoOfCols := Id.NoOfCols;
            D.NoOfRecs := Id.NoOfRecs;
            {$IFDEF ENDIAN_LITTLE}
            SwapMxRec(D, LongIntType);
            {$ENDIF}
            BlockWrite(Id.F, D, MxRecSize, BytesWritten);
            if BytesWritten = MxRecSize then
              LocMxResult := 0
            else
              LocMxResult := 6;
          end;
        end
        else
          LocMxResult := 22;
      end;
    end
    else
      LocMxResult := 22;
  end;
end;

function MxResult: Integer;
begin
  MxResult := LocMxResult;
end;

end.
