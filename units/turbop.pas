{******************************************************************************}
{*                                                                            *}
{*                                turbop.pas                                  *}
{*                                                                            *}
{*           Compatibility unit - ported from Sun Pascal to Free Pascal       *}
{*                                                                            *}
{*    Original Author: WSC GURNEY                                             *}
{*    Ported to Free Pascal: 2026                                             *}
{*                                                                            *}
{******************************************************************************}

unit TurboP;

{$mode objfpc}{$H-}

interface

uses SysUtils;

const
  MaxLongInt = 2147483647;
  Version = '5.04-fpc';

type
  CString = array[1..250] of Char;

procedure Delete(var S: string; Pos, NoOfChars: Integer);
procedure Trim(var S: string);
procedure Insert(InS: string; var S: string; Pos: Integer);
procedure DblVAL(S: string; var R: Double; var ErrPos: Integer);
procedure IntVAL(S: string; var I: Integer; var ErrPos: Integer);
procedure IntegerToString(I: Integer; var S: string);
procedure RealToString(R: Double; Sf: Integer; var S: string);
procedure mkcstr(instr: string; var outstr: CString);
function FileExists(Name: string): Boolean;

implementation

procedure mkcstr(instr: string; var outstr: CString);
var
  l, i: Integer;
begin
  if Length(instr) > 249 then
    l := 249
  else
    l := Length(instr);
  for i := 1 to l do
    outstr[i] := instr[i];
  outstr[l + 1] := Chr(0);
end;

procedure Delete(var S: string; Pos, NoOfChars: Integer);
begin
  System.Delete(S, Pos, NoOfChars);
end;

procedure Trim(var S: string);
begin
  while (Length(S) > 0) and (S[1] = ' ') do
    System.Delete(S, 1, 1);
  while (Length(S) > 0) and (S[Length(S)] = ' ') do
    System.Delete(S, Length(S), 1);
end;

procedure Insert(InS: string; var S: string; Pos: Integer);
begin
  System.Insert(InS, S, Pos);
end;

procedure DblVAL(S: string; var R: Double; var ErrPos: Integer);
var
  Code: Integer;
begin
  { Trim leading/trailing spaces }
  while (Length(S) > 0) and (S[1] = ' ') do
    System.Delete(S, 1, 1);
  while (Length(S) > 0) and (S[Length(S)] = ' ') do
    System.Delete(S, Length(S), 1);
  if Length(S) = 0 then
  begin
    ErrPos := 1;
    R := 0.0;
    Exit;
  end;
  System.Val(S, R, Code);
  ErrPos := Code;
end;

procedure IntVAL(S: string; var I: Integer; var ErrPos: Integer);
var
  Code: Integer;
begin
  while (Length(S) > 0) and (S[1] = ' ') do
    System.Delete(S, 1, 1);
  while (Length(S) > 0) and (S[Length(S)] = ' ') do
    System.Delete(S, Length(S), 1);
  if Length(S) = 0 then
  begin
    ErrPos := 1;
    I := 0;
    Exit;
  end;
  System.Val(S, I, Code);
  ErrPos := Code;
end;

procedure IntegerToString(I: Integer; var S: string);
begin
  Str(I, S);
end;

function Exponent(R: Double): Integer;
var
  Ln10: Double;
begin
  Ln10 := Ln(10.0);
  R := Abs(R);
  if R = 0.0 then
    Exponent := 0
  else if R > 1.0 then
    Exponent := Trunc(Ln(R) / Ln10)
  else
    Exponent := Trunc(Ln(R) / Ln10) - 1;
end;

procedure MakeFigString(R: Double; Sf, ExpVal: Integer; var S: string);
const
  ZeroPad = '00000000000000000';
var
  Scale, Remainder, Ln10: Double;
  MantVal1, MantVal2: Integer;
  MS1, MS2: string;
begin
  Ln10 := Ln(10.0);
  if Sf < 10 then
  begin
    Scale := Exp(Ln10 * (ExpVal - Sf + 1));
    MantVal1 := Round(R / Scale);
    IntegerToString(MantVal1, MS1);
    MS2 := '';
  end
  else
  begin
    Scale := Exp(Ln10 * (ExpVal - 8));
    MantVal1 := Trunc(R / Scale);
    Remainder := (R / Scale) - MantVal1;
    Scale := Exp(Ln10 * (9 - Sf));
    MantVal2 := Round(Remainder / Scale);
    IntegerToString(MantVal2, MS2);
    if Length(MS2) > (Sf - 9) then
    begin
      MantVal1 := MantVal1 + 1;
      MS2 := '';
    end;
    while Length(MS2) < (Sf - 9) do
      MS2 := '0' + MS2;
    IntegerToString(MantVal1, MS1);
  end;
  S := ZeroPad + MS1 + MS2;
end;

procedure RealToString(R: Double; Sf: Integer; var S: string);
const
  MaxSf = 16;
  MinSf = 2;
  ExpLen = 5;
var
  Negative, Fixed: Boolean;
  MantStr, ExpStr, EStr, PlusStr, MinusStr: string;
  ExpVal, ChrCnt, ChrPos, DecPlaces, PntPos, MantLen: Integer;
begin
  EStr := 'E';
  PlusStr := '+';
  MinusStr := '-';
  if Sf > MaxSf then Sf := MaxSf;
  if Sf < MinSf then Sf := MinSf;
  Negative := (R < 0.0);
  R := Abs(R);
  ExpVal := Exponent(R);

  MakeFigString(R, Sf, ExpVal, MantStr);

  if ExpVal >= (Sf - 1) then
    Fixed := ((ExpVal + 2) < (Sf + ExpLen))
  else if ExpVal >= 0 then
    Fixed := True
  else
    Fixed := (-ExpVal < ExpLen);

  if not Fixed then
    DecPlaces := Sf - 1
  else if ExpVal < (Sf - 1) then
    DecPlaces := Sf - 1 - ExpVal
  else
  begin
    DecPlaces := 1;
    for ChrCnt := 1 to ExpVal - Sf + 2 do
      MantStr := MantStr + '0';
  end;

  MantStr := MantStr + ' ';
  MantLen := Length(MantStr);
  PntPos := MantLen - DecPlaces;
  for ChrPos := MantLen downto (PntPos + 1) do
    MantStr[ChrPos] := MantStr[ChrPos - 1];
  MantStr[PntPos] := '.';
  ChrPos := Length(MantStr);
  while (MantStr[ChrPos] = '0') and (ChrPos > PntPos + 1) do
  begin
    System.Delete(MantStr, ChrPos, 1);
    ChrPos := ChrPos - 1;
  end;
  while (MantStr[1] = '0') and (MantStr[2] <> '.') do
    System.Delete(MantStr, 1, 1);
  if Fixed then
    ExpStr := ''
  else
  begin
    IntegerToString(ExpVal, ExpStr);
    if ExpVal > 0 then
      ExpStr := EStr + PlusStr + ExpStr
    else
      ExpStr := EStr + ExpStr;
  end;
  if Negative then
    S := MinusStr + MantStr + ExpStr
  else
    S := MantStr + ExpStr;
end;

function FileExists(Name: string): Boolean;
begin
  FileExists := SysUtils.FileExists(Name);
end;

end.
