{******************************************************************************}
{*                                                                            *}
{*                              yamlinput.pas                                 *}
{*                                                                            *}
{*       YAML input file reader for SOLVER batch mode                        *}
{*                                                                            *}
{*  Uses otYaml event-based parser to read YAML parameter files.             *}
{*  Stores key-value pairs and sequences in simple arrays.                   *}
{*                                                                            *}
{******************************************************************************}

unit YamlInput;

{$mode delphi}{$H+}

interface

procedure LoadYamlFile(const AFilename: string);
function YamlLoaded: Boolean;
function YamlHasKey(const AKey: string): Boolean;
function YamlString(const AKey: string; const ADefault: string = ''): string;
function YamlDouble(const AKey: string; ADefault: Double = 0.0): Double;
function YamlInt(const AKey: string; ADefault: Integer = 0): Integer;
function YamlBool(const AKey: string; ADefault: Boolean = False): Boolean;
function YamlChar(const AKey: string; ADefault: Char = ' '): Char;
function YamlArrayCount(const AKey: string): Integer;
function YamlArrayDouble(const AKey: string; AIndex: Integer;
  ADefault: Double = 0.0): Double;

implementation

uses SysUtils, Classes, otYamlParser, otYamlEvent;

const
  MaxEntries = 64;
  MaxSeqValues = 128;

type
  TYamlEntry = record
    Key: string;
    Value: string;
    IsSeq: Boolean;
    SeqCount: Integer;
    SeqValues: array[0..MaxSeqValues - 1] of string;
  end;

var
  FEntries: array[0..MaxEntries - 1] of TYamlEntry;
  FCount: Integer;
  FLoaded: Boolean;

function FindEntry(const AKey: string): Integer;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    if FEntries[I].Key = AKey then
      Exit(I);
  Result := -1;
end;

procedure LoadYamlFile(const AFilename: string);
var
  Parser: TYamlParser;
  Stream: TFileStream;
  Ev: TYamlEvent;
  InRootMap: Boolean;
  InSeq: Boolean;
  CurKey: string;
  CurIdx: Integer;
begin
  FCount := 0;
  FLoaded := False;

  if not FileExists(AFilename) then
  begin
    WriteLn('YamlInput: file not found: ', AFilename);
    Exit;
  end;

  Parser := TYamlParser.Create;
  try
    Stream := TFileStream.Create(AFilename, fmOpenRead);
    try
      Parser.SetInput(Stream);
      InRootMap := False;
      InSeq := False;
      CurKey := '';
      CurIdx := -1;

      while True do
      begin
        Ev := Parser.Parse;
        if Ev = nil then Break;
        try
          if Ev is TStreamEndEvent then
            Break
          else if Ev is TMappingStartEvent then
            InRootMap := True
          else if Ev is TMappingEndEvent then
            InRootMap := False
          else if Ev is TSequenceStartEvent then
          begin
            if InRootMap and (CurKey <> '') and (FCount < MaxEntries) then
            begin
              CurIdx := FCount;
              FEntries[CurIdx].Key := CurKey;
              FEntries[CurIdx].Value := '';
              FEntries[CurIdx].IsSeq := True;
              FEntries[CurIdx].SeqCount := 0;
              Inc(FCount);
              InSeq := True;
              CurKey := '';
            end;
          end
          else if Ev is TSequenceEndEvent then
            InSeq := False
          else if (Ev is TScalarEvent) and InRootMap then
          begin
            if InSeq and (CurIdx >= 0) then
            begin
              if FEntries[CurIdx].SeqCount < MaxSeqValues then
              begin
                FEntries[CurIdx].SeqValues[FEntries[CurIdx].SeqCount] :=
                  TScalarEvent(Ev).Value;
                Inc(FEntries[CurIdx].SeqCount);
              end;
            end
            else if CurKey = '' then
              CurKey := TScalarEvent(Ev).Value
            else
            begin
              if FCount < MaxEntries then
              begin
                FEntries[FCount].Key := CurKey;
                FEntries[FCount].Value := TScalarEvent(Ev).Value;
                FEntries[FCount].IsSeq := False;
                FEntries[FCount].SeqCount := 0;
                Inc(FCount);
              end;
              CurKey := '';
            end;
          end;
        finally
          Ev.Free;
        end;
      end;

      FLoaded := (FCount > 0);
    finally
      Stream.Free;
    end;
  finally
    { Note: Parser.Free may trigger a bus error in otYaml cleanup on
      FPC 3.2.2 aarch64, but we catch and ignore it since parsing is done }
    try
      Parser.Free;
    except
    end;
  end;
end;

function YamlLoaded: Boolean;
begin
  Result := FLoaded;
end;

function YamlHasKey(const AKey: string): Boolean;
begin
  Result := FLoaded and (FindEntry(AKey) >= 0);
end;

function YamlString(const AKey: string; const ADefault: string = ''): string;
var
  Idx: Integer;
begin
  if not FLoaded then Exit(ADefault);
  Idx := FindEntry(AKey);
  if Idx >= 0 then
    Result := FEntries[Idx].Value
  else
    Result := ADefault;
end;

function YamlDouble(const AKey: string; ADefault: Double = 0.0): Double;
var
  Idx: Integer;
  V: Double;
  Code: Integer;
begin
  if not FLoaded then Exit(ADefault);
  Idx := FindEntry(AKey);
  if Idx >= 0 then
  begin
    Val(FEntries[Idx].Value, V, Code);
    if Code = 0 then
      Result := V
    else
      Result := ADefault;
  end
  else
    Result := ADefault;
end;

function YamlInt(const AKey: string; ADefault: Integer = 0): Integer;
var
  Idx: Integer;
  V: Integer;
  Code: Integer;
begin
  if not FLoaded then Exit(ADefault);
  Idx := FindEntry(AKey);
  if Idx >= 0 then
  begin
    Val(FEntries[Idx].Value, V, Code);
    if Code = 0 then
      Result := V
    else
      Result := ADefault;
  end
  else
    Result := ADefault;
end;

function YamlBool(const AKey: string; ADefault: Boolean = False): Boolean;
var
  Idx: Integer;
  S: string;
begin
  if not FLoaded then Exit(ADefault);
  Idx := FindEntry(AKey);
  if Idx >= 0 then
  begin
    S := LowerCase(FEntries[Idx].Value);
    if (S = 'true') or (S = 'yes') or (S = 'on') or (S = '1') then
      Result := True
    else if (S = 'false') or (S = 'no') or (S = 'off') or (S = '0') then
      Result := False
    else
      Result := ADefault;
  end
  else
    Result := ADefault;
end;

function YamlChar(const AKey: string; ADefault: Char = ' '): Char;
var
  S: string;
begin
  S := YamlString(AKey, ADefault);
  if Length(S) > 0 then
    Result := S[1]
  else
    Result := ADefault;
end;

function YamlArrayCount(const AKey: string): Integer;
var
  Idx: Integer;
begin
  if not FLoaded then Exit(0);
  Idx := FindEntry(AKey);
  if (Idx >= 0) and FEntries[Idx].IsSeq then
    Result := FEntries[Idx].SeqCount
  else
    Result := 0;
end;

function YamlArrayDouble(const AKey: string; AIndex: Integer;
  ADefault: Double = 0.0): Double;
var
  Idx: Integer;
  V: Double;
  Code: Integer;
begin
  if not FLoaded then Exit(ADefault);
  Idx := FindEntry(AKey);
  if (Idx >= 0) and FEntries[Idx].IsSeq and
     (AIndex >= 0) and (AIndex < FEntries[Idx].SeqCount) then
  begin
    Val(FEntries[Idx].SeqValues[AIndex], V, Code);
    if Code = 0 then
      Result := V
    else
      Result := ADefault;
  end
  else
    Result := ADefault;
end;

initialization
  FCount := 0;
  FLoaded := False;

end.
