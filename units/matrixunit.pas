{******************************************************************************}
{*                                                                            *}
{*                              matrixunit.pas                                *}
{*                                                                            *}
{*                  Linear algebra - ported to Free Pascal                    *}
{*                                                                            *}
{*  Original Authors: WSC Gurney, N Broekhuizen                               *}
{*  Ported to Free Pascal: 2026                                               *}
{*                                                                            *}
{******************************************************************************}

unit MatrixUnit;

{$mode objfpc}{$H-}

interface

const
  MaxDimension = 20;

type
  COMPLEX = record
    Rl, Im: Double;
  end;

  Dimension = 1..MaxDimension;
  RealMatrix = array[Dimension, Dimension] of Double;
  CompMatrix = array[Dimension, Dimension] of COMPLEX;
  IntVector = array[Dimension] of Integer;
  RealVector = array[Dimension] of Double;
  CompVector = array[Dimension] of COMPLEX;

var
  CurDimension: Integer;
  MatrixResult: Integer;
  SortEigenVals: Boolean;

procedure C_Mult(A, B: COMPLEX; var result: COMPLEX);
procedure C_Add(A, B: COMPLEX; var result: COMPLEX);
procedure SetDimension(D: Dimension);
function GetCurDimension: Dimension;
procedure GetEigenValues(M: RealMatrix; var EigenVals: CompVector);
function RealDet(M: RealMatrix): Double;
procedure GetComplexDet(M: CompMatrix; var Det: COMPLEX);

implementation

procedure Balance(var a: RealMatrix; n: Integer);
const
  radix = 2.0;
var
  last, j, i: Integer;
  s, r, g, f, c, sqrdx: Double;
begin
  sqrdx := Sqr(radix);
  repeat
    last := 1;
    for i := 1 to n do
    begin
      c := 0.0;
      r := 0.0;
      for j := 1 to n do
        if j <> i then
        begin
          c := c + Abs(a[j, i]);
          r := r + Abs(a[i, j]);
        end;
      if (c <> 0.0) and (r <> 0.0) then
      begin
        g := r / radix;
        f := 1.0;
        s := c + r;
        while c < g do
        begin
          f := f * radix;
          c := c * sqrdx;
        end;
        g := r * radix;
        while c > g do
        begin
          f := f / radix;
          c := c / sqrdx;
        end;
        if (c + r) / f < 0.95 * s then
        begin
          last := 0;
          g := 1.0 / f;
          for j := 1 to n do
            a[i, j] := a[i, j] * g;
          for j := 1 to n do
            a[j, i] := a[j, i] * f;
        end;
      end;
    end;
  until last <> 0;
end;

procedure Hessenberg(var a: RealMatrix; n: Integer);
var
  m, j, i: Integer;
  y, x: Double;
begin
  for m := 2 to n - 1 do
  begin
    x := 0.0;
    i := m;
    for j := m to n do
    begin
      if Abs(a[j, m - 1]) > Abs(x) then
      begin
        x := a[j, m - 1];
        i := j;
      end;
    end;
    if i <> m then
    begin
      for j := m - 1 to n do
      begin
        y := a[i, j];
        a[i, j] := a[m, j];
        a[m, j] := y;
      end;
      for j := 1 to n do
      begin
        y := a[j, i];
        a[j, i] := a[j, m];
        a[j, m] := y;
      end;
    end;
    if x <> 0.0 then
    begin
      for i := m + 1 to n do
      begin
        y := a[i, m - 1];
        if y <> 0.0 then
        begin
          y := y / x;
          a[i, m - 1] := y;
          for j := m to n do
            a[i, j] := a[i, j] - y * a[m, j];
          for j := 1 to n do
            a[j, m] := a[j, m] + y * a[j, i];
        end;
      end;
    end;
  end;
end;

function sign(a, b: Double): Double;
begin
  if b < 0.0 then
    sign := -Abs(a)
  else
    sign := Abs(a);
end;

function min(a, b: Integer): Integer;
begin
  if a < b then
    min := a
  else
    min := b;
end;

procedure HesQR(var a: RealMatrix; n: Integer; var wr, wi: RealVector);
label 2, 3, 4;
var
  nn, m, l, k, j, its, i, mmin: Integer;
  z, y, x, w, v, u, t, s, r, q, p, anorm: Double;
begin
  anorm := Abs(a[1, 1]);
  for i := 2 to n do
    for j := i - 1 to n do
      anorm := anorm + Abs(a[i, j]);
  nn := n;
  t := 0.0;
  while nn >= 1 do
  begin
    its := 0;
2:  for l := nn downto 2 do
    begin
      s := Abs(a[l - 1, l - 1]) + Abs(a[l, l]);
      if s = 0.0 then s := anorm;
      if Abs(a[l, l - 1]) + s = s then goto 3;
    end;
    l := 1;
3:  x := a[nn, nn];
    if l = nn then
    begin
      wr[nn] := x + t;
      wi[nn] := 0.0;
      nn := nn - 1;
    end
    else
    begin
      y := a[nn - 1, nn - 1];
      w := a[nn, nn - 1] * a[nn - 1, nn];
      if l = nn - 1 then
      begin
        p := 0.5 * (y - x);
        q := Sqr(p) + w;
        z := Sqrt(Abs(q));
        x := x + t;
        if q >= 0.0 then
        begin
          z := p + sign(z, p);
          wr[nn] := x + z;
          wr[nn - 1] := wr[nn];
          if z <> 0.0 then wr[nn] := x - w / z;
          wi[nn] := 0.0;
          wi[nn - 1] := 0.0;
        end
        else
        begin
          wr[nn] := x + p;
          wr[nn - 1] := wr[nn];
          wi[nn] := z;
          wi[nn - 1] := -z;
        end;
        nn := nn - 2;
      end
      else
      begin
        if its = 30 then
        begin
          WriteLn('pause in routine HQR');
          WriteLn('too many iterations');
        end;
        if (its = 10) or (its = 20) then
        begin
          t := t + x;
          for i := 1 to nn do
            a[i, i] := a[i, i] - x;
          s := Abs(a[nn, nn - 1]) + Abs(a[nn - 1, nn - 2]);
          x := 0.75 * s;
          y := x;
          w := -0.4375 * Sqr(s);
        end;
        its := its + 1;
        for m := nn - 2 downto l do
        begin
          z := a[m, m];
          r := x - z;
          s := y - z;
          p := (r * s - w) / a[m + 1, m] + a[m, m + 1];
          q := a[m + 1, m + 1] - z - r - s;
          r := a[m + 2, m + 1];
          s := Abs(p) + Abs(q) + Abs(r);
          p := p / s;
          q := q / s;
          r := r / s;
          if m = l then goto 4;
          u := Abs(a[m, m - 1]) * (Abs(q) + Abs(r));
          v := Abs(p) * (Abs(a[m - 1, m - 1]) + Abs(z) + Abs(a[m + 1, m + 1]));
          if u + v = v then goto 4;
        end;
4:      for i := m + 2 to nn do
        begin
          a[i, i - 2] := 0.0;
          if i <> m + 2 then a[i, i - 3] := 0.0;
        end;
        for k := m to nn - 1 do
        begin
          if k <> m then
          begin
            p := a[k, k - 1];
            q := a[k + 1, k - 1];
            if k <> nn - 1 then
              r := a[k + 2, k - 1]
            else
              r := 0.0;
            x := Abs(p) + Abs(q) + Abs(r);
            if x <> 0.0 then
            begin
              p := p / x;
              q := q / x;
              r := r / x;
            end;
          end;
          s := sign(Sqrt(Sqr(p) + Sqr(q) + Sqr(r)), p);
          if s <> 0.0 then
          begin
            if k = m then
            begin
              if l <> m then
                a[k, k - 1] := -a[k, k - 1];
            end
            else
              a[k, k - 1] := -s * x;
            p := p + s;
            x := p / s;
            y := q / s;
            z := r / s;
            q := q / p;
            r := r / p;
            for j := k to nn do
            begin
              p := a[k, j] + q * a[k + 1, j];
              if k <> nn - 1 then
              begin
                p := p + r * a[k + 2, j];
                a[k + 2, j] := a[k + 2, j] - p * z;
              end;
              a[k + 1, j] := a[k + 1, j] - p * y;
              a[k, j] := a[k, j] - p * x;
            end;
            mmin := min(nn, k + 3);
            for i := l to mmin do
            begin
              p := x * a[i, k] + y * a[i, k + 1];
              if k <> nn - 1 then
              begin
                p := p + z * a[i, k + 2];
                a[i, k + 2] := a[i, k + 2] - p * r;
              end;
              a[i, k + 1] := a[i, k + 1] - p * q;
              a[i, k] := a[i, k] - p;
            end;
          end;
        end;
        goto 2;
      end;
    end;
  end;
end;

procedure SetDimension(D: Dimension);
begin
  CurDimension := D;
  SortEigenVals := True;
end;

function GetCurDimension: Dimension;
begin
  GetCurDimension := CurDimension;
end;

procedure C_Mult(A, B: COMPLEX; var result: COMPLEX);
begin
  result.Rl := A.Rl * B.Rl - A.Im * B.Im;
  result.Im := A.Rl * B.Im + A.Im * B.Rl;
end;

procedure C_Add(A, B: COMPLEX; var result: COMPLEX);
begin
  result.Rl := A.Rl + B.Rl;
  result.Im := A.Im + B.Im;
end;

procedure SortOnRealPart(var Arr: CompVector);
var
  I, Source, Target: Integer;
  Temp: COMPLEX;
begin
  for Source := CurDimension - 1 downto 1 do
  begin
    Temp := Arr[Source];
    Target := Source;
    while (Target < CurDimension) and (Temp.Rl < Arr[Target + 1].Rl) do
      Target := Target + 1;
    for I := Source to Target - 1 do
      Arr[I] := Arr[I + 1];
    Arr[Target] := Temp;
  end;
end;

procedure GetEigenValues(M: RealMatrix; var EigenVals: CompVector);
var
  EvR, EvI: RealVector;
  I: Integer;
begin
  Balance(M, CurDimension);
  Hessenberg(M, CurDimension);
  HesQR(M, CurDimension, EvR, EvI);
  for I := 1 to CurDimension do
  begin
    EigenVals[I].Rl := EvR[I];
    EigenVals[I].Im := EvI[I];
  end;
  if SortEigenVals then SortOnRealPart(EigenVals);
end;

procedure LU_Decompose(var a: RealMatrix; n: Integer;
  var indx: IntVector; var d: Double);
const
  tiny = 1.0e-20;
var
  k, j, imax, i: Integer;
  sum, dum, big: Double;
  vv: RealVector;
  singular: Boolean;
begin
  singular := False;
  d := 1.0;
  imax := 1;
  for i := 1 to n do
  begin
    big := 0.0;
    for j := 1 to n do
      if Abs(a[i, j]) > big then big := Abs(a[i, j]);
    if big = 0.0 then singular := True;
    if not singular then vv[i] := 1.0 / big;
  end;
  if singular then
  begin
    MatrixResult := 1;
    WriteLn;
    Write('Unit MATRIX: ');
    WriteLn('Singular matrix in LU_Decompose');
  end
  else
  begin
    MatrixResult := 0;
    for j := 1 to n do
    begin
      for i := 1 to j - 1 do
      begin
        sum := a[i, j];
        for k := 1 to i - 1 do
          sum := sum - a[i, k] * a[k, j];
        a[i, j] := sum;
      end;
      big := 0.0;
      for i := j to n do
      begin
        sum := a[i, j];
        for k := 1 to j - 1 do
          sum := sum - a[i, k] * a[k, j];
        a[i, j] := sum;
        dum := vv[i] * Abs(sum);
        if dum >= big then
        begin
          big := dum;
          imax := i;
        end;
      end;
      if j <> imax then
      begin
        for k := 1 to n do
        begin
          dum := a[imax, k];
          a[imax, k] := a[j, k];
          a[j, k] := dum;
        end;
        d := -d;
        vv[imax] := vv[j];
      end;
      indx[j] := imax;
      if a[j, j] = 0.0 then a[j, j] := tiny;
      if j <> n then
      begin
        dum := 1.0 / a[j, j];
        for i := j + 1 to n do
          a[i, j] := a[i, j] * dum;
      end;
    end;
  end;
end;

procedure ComplexLU(var A: CompMatrix; n: Integer;
  var indx: IntVector; var d: Double);
const
  tiny = 1.0e-20;
var
  k, j, imax, i: Integer;
  sum, dum, p, q: COMPLEX;
  big, tem: Double;
  vv: RealVector;
  singular: Boolean;
begin
  singular := False;
  d := 1.0;
  imax := 1;
  for i := 1 to n do
  begin
    big := 0.0;
    for j := 1 to n do
    begin
      tem := Sqrt(A[i, j].Rl * A[i, j].Rl + A[i, j].Im * A[i, j].Im);
      if tem > big then big := tem;
    end;
    if big = 0.0 then singular := True;
    if not singular then vv[i] := 1.0 / big;
  end;
  if singular then
  begin
    MatrixResult := 2;
    WriteLn;
    Write('Unit MATRIX:');
    WriteLn(' Singular Matrix in Complex_LU');
  end
  else
  begin
    MatrixResult := 0;
    for j := 1 to n do
    begin
      for i := 1 to j - 1 do
      begin
        sum := A[i, j];
        for k := 1 to i - 1 do
        begin
          p := A[i, k];
          q := A[k, j];
          sum.Rl := sum.Rl - p.Rl * q.Rl + p.Im * q.Im;
          sum.Im := sum.Im - p.Rl * q.Im - p.Im * q.Rl;
        end;
        A[i, j] := sum;
      end;
      big := 0.0;
      for i := j to n do
      begin
        sum := A[i, j];
        for k := 1 to j - 1 do
        begin
          p := A[i, k];
          q := A[k, j];
          sum.Rl := sum.Rl - p.Rl * q.Rl + p.Im * q.Im;
          sum.Im := sum.Im - p.Rl * q.Im - p.Im * q.Rl;
        end;
        A[i, j] := sum;
        tem := vv[i] * Sqrt(sum.Rl * sum.Rl + sum.Im * sum.Im);
        if tem >= big then
        begin
          big := tem;
          imax := i;
        end;
      end;
      if j <> imax then
      begin
        for k := 1 to n do
        begin
          dum := A[imax, k];
          A[imax, k] := A[j, k];
          A[j, k] := dum;
        end;
        d := -d;
        vv[imax] := vv[j];
      end;
      indx[j] := imax;
      if (A[j, j].Rl = 0.0) and (A[j, j].Im = 0.0) then
      begin
        A[j, j].Rl := tiny;
        A[j, j].Im := tiny;
      end;
      if j <> n then
      begin
        p := A[j, j];
        tem := p.Rl * p.Rl + p.Im * p.Im;
        dum.Rl := p.Rl / tem;
        dum.Im := -p.Im / tem;
        for i := j + 1 to n do
        begin
          p := A[i, j];
          A[i, j].Rl := p.Rl * dum.Rl - p.Im * dum.Im;
          A[i, j].Im := p.Rl * dum.Im + p.Im * dum.Rl;
        end;
      end;
    end;
  end;
end;

function RealDet(M: RealMatrix): Double;
var
  Index: IntVector;
  Parity, Det: Double;
  I: Integer;
begin
  LU_Decompose(M, CurDimension, Index, Parity);
  Det := 1.0;
  for I := 1 to CurDimension do
    Det := Det * M[I, I];
  RealDet := Parity * Det;
end;

procedure GetComplexDet(M: CompMatrix; var Det: COMPLEX);
var
  Index: IntVector;
  Parity: Double;
  I: Integer;
  tem: COMPLEX;
begin
  ComplexLU(M, CurDimension, Index, Parity);
  Det.Rl := 1.0;
  Det.Im := 0.0;
  for I := 1 to CurDimension do
  begin
    tem := Det;
    Det.Rl := (M[I, I].Rl * tem.Rl - M[I, I].Im * tem.Im);
    Det.Im := (M[I, I].Rl * tem.Im + M[I, I].Im * tem.Rl);
  end;
  Det.Im := Parity * Det.Im;
  Det.Rl := Parity * Det.Rl;
end;

end.
