{******************************************************************************}
{*                                                                            *}
{*                                 Matrix.p                                   *}
{*                                                                            *}
{*                       Implentation of Module Matrix                        *}
{*                                                                            *}
{*  Author: WSC Gurney, N Broekhuizen               Last Revision 26/11/91    *}
{*                                                                            *}
{******************************************************************************}

UNIT Matrix;

INTERFACE


{******************************************************************************}
{*                                                                            *}
{*                              Exported Constants                            *}
{*                                                                            *}
{******************************************************************************}


CONST    MaxDimension  = 20;
VAR      CurDimension  : INTEGER;        {initialised in SetDimension}
         MatrixResult  : INTEGER;        {OpOK=0, Singularity=1,2    }
         SortEigenVals : BOOLEAN;        {initialised in SetDimension} 






{**************************************************************************}
{*                         EXPORTED TYPE DEFINITIONS                      *}
{**************************************************************************}

TYPE COMPLEX    = RECORD Rl,Im:DOUBLE END;

     Dimension  = 1..MaxDimension;
     RealMatrix = ARRAY[Dimension,Dimension] OF DOUBLE;
     CompMatrix = ARRAY[Dimension,Dimension] OF COMPLEX;
     IntVector  = ARRAY[Dimension] OF INTEGER;
     RealVector = ARRAY[Dimension] OF DOUBLE;
     CompVector = ARRAY[Dimension] OF COMPLEX;



{**************************************************************************}
{*                                                                        *}
{* PROCEDURE C_Add(A,B,Res)  - Add complex A to B , result in "Res"       *}
{* PROCEDURE C_Mult(A,B,Res) - Multiply complex A and B, result in "Res"  *}
{*                                                                        *}
{**************************************************************************}

PROCEDURE C_Mult( A,B:COMPLEX; VAR result:COMPLEX );   
PROCEDURE C_Add( A,B:COMPLEX; VAR result:COMPLEX );       



{**************************************************************************}
{*                                                                        *}
{* PROCEDURE SetDimension(D)  - set the dimensionality of current working *}
(*        to the value D; set SortEigenVals to true.                      *}
{* FUNCTION GetCurDimension  - Return the currently set value of the      *}
{*                             working dimension.                         *}
{*                                                                        *}
{**************************************************************************)

PROCEDURE SetDimension( D:Dimension );               
FUNCTION  GetCurDimension:Dimension;                            



{**************************************************************************}
{*                                                                        *}
{* PROCEDURE GetEigenValues(M,E) - Calculate all the eigenvalues of the   *}
{*                                 real matrix stored in the upper left   *}
{*                                 corner (1..D,1..D) of M. Return the    *}
{*                                 calculated values in E.                *}
{*                                 If SortEigenValues is TRUE (default)   *}
{*                                 then values are sorted in descending   *}
{*                                 order of real part.                    *}
{*                                                                        *}
{**************************************************************************}

PROCEDURE GetEigenValues( M:RealMatrix; VAR EigenVals:CompVector );










{**************************************************************************}
{*                                                                        *}
{* FUNCTION RealDet( Rm ) - Calculate determinant of a real matric Rm     *}
{*                                                                        *}
{* PROCEDURE GetCompDet( Cm, Cd ) - calculate determinant of a complex    *}
{*                                  matrix Cm, and return ( complex)      *}
{*                                  result in Cd                          *}
{*                                                                        *}
{**************************************************************************}

FUNCTION RealDet( M:RealMatrix ):DOUBLE;

PROCEDURE GetComplexDet( M:CompMatrix; VAR Det:COMPLEX );          



{**************************************************************************}
{*                                                                        *}
{*                           PROCEDURE Balance                            *}
{*                                                                        *}
{*  Lifted from Press et al "Numerical recipes in Pascal" p407 (balanc)   *}
{*  Replaces a general matrix "a" with a balanced matrix with the same    *}
{*  eigenvalues                                                           *}
{*                                                                        *}
{**************************************************************************}


IMPLEMENTATION



PROCEDURE Balance(VAR a: RealMatrix; n: integer);
CONST
   radix = 2.0;
VAR
   last,j,i: integer;
   s,r,g,f,c,sqrdx: real;
BEGIN
   sqrdx := sqr(radix);
   REPEAT
      last := 1;
      FOR i := 1 TO n DO BEGIN
         c := 0.0;  r := 0.0;
         FOR j := 1 TO n DO
            IF j <> i THEN BEGIN
               c := c+abs(a[j,i]);
               r := r+abs(a[i,j])
            END;
         IF (c <> 0.0) AND (r <> 0.0) THEN BEGIN
            g := r/radix; f := 1.0; s := c+r;
            WHILE c < g DO BEGIN f := f*radix; c := c*sqrdx END;
            g := r*radix;
            WHILE c > g DO BEGIN f := f/radix; c := c/sqrdx END;
            IF (c+r)/f < 0.95*s THEN BEGIN
               last := 0;  g := 1.0/f;
               FOR j := 1 TO n DO a[i,j] := a[i,j]*g;
               FOR j := 1 TO n DO a[j,i] := a[j,i]*f
            END
         END
      END;
   UNTIL last <> 0
END;










{**************************************************************************}
{*                                                                        *}
{*                          PROCEDURE Hessenberg                          *}
{*                                                                        *}
{*  Lifted from Press et al. "Numerical Recipes in Pascal" p409 (elmhes)  *}
{*  Reduces a real, non-symetric matrix "a" to Hessenberg form by the     *}
{*  elimination method. Hessenberg matrix is returned in elements of "a"  *}
{*  having i<=j+1. Other (notionally zero) elements are returned with     *}
{*  undetermined values                                                   *}
{*                                                                        *}
{**************************************************************************}

PROCEDURE Hessenberg(VAR a: RealMatrix; n: integer);
VAR m,j,i: integer;  y,x: real;

BEGIN
   FOR m := 2 TO n-1 DO BEGIN
      x := 0.0;
      i := m;
      FOR j := m TO n DO BEGIN
         IF abs(a[j,m-1]) > abs(x) THEN BEGIN
            x := a[j,m-1];
            i := j
         END
      END;
      IF i <> m THEN BEGIN
         FOR j := m-1 TO n DO BEGIN
            y := a[i,j];
            a[i,j] := a[m,j];
            a[m,j] := y
         END;
         FOR j := 1 TO n DO BEGIN
            y := a[j,i];
            a[j,i] := a[j,m];
            a[j,m] := y
         END
      END;
      IF x <> 0.0 THEN BEGIN
         FOR i := m+1 TO n DO BEGIN
            y := a[i,m-1];
            IF y <> 0.0 THEN BEGIN
               y := y/x;
               a[i,m-1] := y;
               FOR j := m TO n DO
                  a[i,j] := a[i,j]-y*a[m,j];
               FOR j := 1 TO n DO
                  a[j,m] := a[j,m]+y*a[j,i]
            END
         END
      END
   END
END;



FUNCTION sign(a,b: real): real;
BEGIN IF b < 0.0 THEN sign := -abs(a) ELSE sign := abs(a) END;

FUNCTION min(a,b: integer): integer;
BEGIN IF a < b THEN min := a ELSE min := b END;






{**********************************************************************}
{*                                                                    *}
{*                         PROCEDURE HesQR                            *}
{*                                                                    *}
{*  Lifted ffrom Press et al "Numerical recipes in Pascal" p415 (hqr) *}
{*  Finds all eigenvalues of an upper Hessenberg matrix "a"           *}
{*  WARNING: Destroys the contents of "a" !!!                         *}
{*                                                                    *}
{**********************************************************************}

PROCEDURE HesQR(VAR a: RealMatrix; n: integer; VAR wr,wi: RealVector);

label 2,3,4;

VAR
   nn,m,l,k,j,its,i,mmin: integer;
   z,y,x,w,v,u,t,s,r,q,p,anorm: Double;

BEGIN
   anorm := abs(a[1,1]);
   FOR i := 2 TO n DO
      FOR j := i-1 TO n DO anorm := anorm+abs(a[i,j]);
   nn := n;
   t := 0.0;
   WHILE nn >= 1 DO BEGIN
      its := 0;
2:    FOR l := nn DOWNTO 2 DO BEGIN
         s := abs(a[l-1,l-1])+abs(a[l,l]);
         IF s = 0.0 THEN s := anorm;
         IF abs(a[l,l-1])+s = s THEN goto 3
      END;
      l := 1;
3:    x := a[nn,nn];
      IF l = nn 
      THEN BEGIN wr[nn] := x+t; wi[nn] := 0.0; nn := nn-1 END
      ELSE BEGIN
         y := a[nn-1,nn-1];
         w := a[nn,nn-1]*a[nn-1,nn];
         IF l = nn-1 THEN BEGIN
            p := 0.5*(y-x);
            q := sqr(p)+w;
            z := sqrt(abs(q));
            x := x+t;
            IF q >= 0.0 THEN BEGIN
               z := p+sign(z,p);
               wr[nn] := x+z;
               wr[nn-1] := wr[nn];
               IF z <> 0.0 THEN wr[nn] := x-w/z;
               wi[nn] := 0.0;
               wi[nn-1] := 0.0
            END
            ELSE BEGIN
               wr[nn] := x+p;
               wr[nn-1] := wr[nn];
               wi[nn] := z;
               wi[nn-1] := -z
            END;
            nn := nn-2
         END
         ELSE
         BEGIN {continued over page}







            IF its = 30 THEN BEGIN
               writeln('pause in routine HQR');
               writeln('too many iterations');
               readln
            END;
            IF (its = 10) OR (its = 20) THEN BEGIN
               t := t+x;
               FOR i := 1 TO nn DO
                  a[i,i] := a[i,i]-x;
               s := abs(a[nn,nn-1])+abs(a[nn-1,nn-2]);
               x := 0.75*s;
               y := x;
               w := -0.4375*sqr(s)
            END;
            its := its+1;
            FOR m := nn-2 DOWNTO l DO BEGIN
               z := a[m,m];
               r := x-z;
               s := y-z;
               p := (r*s-w)/a[m+1,m]+a[m,m+1];
               q := a[m+1,m+1]-z-r-s;
               r := a[m+2,m+1];
               s := abs(p)+abs(q)+abs(r);
               p := p/s;
               q := q/s;
               r := r/s;
               IF m = l THEN goto 4;
               u := abs(a[m,m-1])*(abs(q)+abs(r));
               v := abs(p)*(abs(a[m-1,m-1])+abs(z) +abs(a[m+1,m+1]));
               IF u+v = v THEN goto 4
            END;
4:          FOR i := m+2 TO nn DO BEGIN
               a[i,i-2] := 0.0;
               IF i <> m+2 THEN a[i,i-3] := 0.0
            END;
            FOR k := m TO nn-1 DO BEGIN
               IF k <> m THEN BEGIN
                  p := a[k,k-1];
                  q := a[k+1,k-1];
                  IF k <> nn-1 THEN
                     r := a[k+2,k-1]
                  ELSE
                     r := 0.0;
                  x := abs(p)+abs(q)+abs(r);
                  IF x <> 0.0 
                  THEN BEGIN p := p/x; q := q/x;  r := r/x END
               END;
               s := sign(sqrt(sqr(p)+sqr(q)+sqr(r)),p);
               IF s <> 0.0 THEN BEGIN
                  IF k = m THEN BEGIN
                     IF l <> m THEN
                        a[k,k-1] := -a[k,k-1];
                  END
                  ELSE
                     a[k,k-1] := -s*x;
                  p := p+s;
                  x := p/s;
                  y := q/s;
                  z := r/s;
                  q := q/p;
                  r := r/p;  {continued over page}



                  FOR j := k TO nn DO BEGIN
                     p := a[k,j]+q*a[k+1,j];
                     IF k <> nn-1 THEN BEGIN
                        p := p+r*a[k+2,j];
                        a[k+2,j] := a[k+2,j]-p*z
                     END;
                     a[k+1,j] := a[k+1,j]-p*y;
                     a[k,j] := a[k,j]-p*x
                  END;
                  mmin := min(nn,k+3);
                  FOR i := l TO mmin DO BEGIN
                     p := x*a[i,k]+y*a[i,k+1];
                     IF k <> nn-1 THEN BEGIN
                        p := p+z*a[i,k+2];
                        a[i,k+2] := a[i,k+2]-p*r
                     END;
                     a[i,k+1] := a[i,k+1]-p*q;
                     a[i,k] := a[i,k]-p
                  END
               END
            END;
            goto 2
         END
      END
   END
END;




PROCEDURE SetDimension{( D:Dimension )};
BEGIN 
  CurDimension  := D;
  SortEigenVals := TRUE;
END;


FUNCTION GetCurDimension;
BEGIN GetCurDimension:=CurDimension END;


PROCEDURE C_Mult{( A,B:COMPLEX; VAR result:COMPLEX )};
BEGIN result.Rl:=A.Rl*B.Rl-A.Im*B.Im;
      result.Im:=A.Rl*B.Im+A.Im*B.Rl;
END;

PROCEDURE C_Add{( A,B:COMPLEX;  VAR result:COMPLEX )};
BEGIN result.Rl:=A.Rl+B.Rl; result.Im:=A.Im+B.Im END;


















{**************************************************************************}
{*                                                                        *}
{*                        PROCEDURE SortOnRealPart                        *}
{*                                                                        *}
{* Modified from PikSrt - Press et al. "Numerical Recipes in Pascal" p255 *}
{* Performs straight insertion sort on a SMALL vector (n<50) leaving it   *}
{* in reverse numerical order of the magnitude of the real parts          *}
{*                                                                        *}
{**************************************************************************}

PROCEDURE SortOnRealPart( VAR Arr:CompVector );


VAR  I,Source,Target : INTEGER;
     Temp            : COMPLEX;

BEGIN FOR Source:=CurDimension-1 DOWNTO 1
      DO BEGIN Temp := Arr[Source];
               Target:=Source;
               WHILE (Target<CurDimension)
                     AND (Temp.Rl<Arr[Target+1].Rl)
               DO Target:=Target+1;
               FOR I:=Source TO Target-1 DO Arr[I]:=Arr[I+1];
               Arr[Target]:=Temp;
      END
END;




PROCEDURE GetEigenValues{( M:RealMatrix; VAR EigenVals:CompVector )};

VAR EvR,EvI:RealVector;  I:INTEGER;

BEGIN Balance(M,CurDimension);
      Hessenberg(M,CurDimension);
      HesQR(M,CurDimension,EvR,EvI);
      FOR I:=1 TO CurDimension DO BEGIN EigenVals[I].Rl:=EvR[I];
                                        EigenVals[I].Im:=EvI[I];
                                  END;
      IF SortEigenVals THEN SortOnRealPart(EigenVals);
END;
























PROCEDURE LU_Decompose(VAR a: RealMatrix; n:INTEGER;
                                 VAR indx: IntVector; VAR d: Double);
CONST tiny = 1.0e-20;
VAR
   k,j,imax,i : integer;     sum,dum,big: real;
   vv         : RealVector;  singular   : BOOLEAN;

BEGIN
   singular := false;  d:= 1.0;
   FOR i := 1 TO n DO
     BEGIN
       big := 0.0;
       FOR j := 1 TO n DO
         IF abs(a[i,j]) > big THEN big := abs(a[i,j]);
         IF big = 0.0 THEN singular:=true; 
         IF NOT singular THEN vv[i] := 1.0/big;
     END;
   IF singular
     THEN BEGIN MatrixResult:=1; WriteLn; Write('Unit MATRIX: ');
             WriteLn('Singular matrix in LU_Decompose');
          END
     ELSE
       BEGIN
         MatrixResult:=0;
         FOR j := 1 TO n DO
           BEGIN
             FOR i := 1 TO j-1 DO
               BEGIN
                 sum := a[i,j];
                 FOR k := 1 TO i-1 DO sum := sum-a[i,k]*a[k,j];
                 a[i,j] := sum
               END;
             big := 0.0;
             FOR i := j TO n DO
               BEGIN
                 sum := a[i,j];
                 FOR k := 1 TO j-1 DO sum := sum-a[i,k]*a[k,j];
                 a[i,j] := sum;
                 dum := vv[i]*abs(sum);
                 IF dum >= big THEN BEGIN big := dum; imax := i END
               END;
             IF j <> imax
               THEN
                 BEGIN
                   FOR k := 1 TO n DO
                     BEGIN dum := a[imax,k]; a[imax,k] := a[j,k];
                           a[j,k] := dum
                     END;
                   d := -d;
                   vv[imax] := vv[j]
                 END;
             indx[j] := imax;
             IF a[j,j] = 0.0 THEN a[j,j] := tiny;
             IF j <> n
               THEN BEGIN dum := 1.0/a[j,j];
                          FOR i := j+1 TO n DO a[i,j] := a[i,j]*dum
                    END
           END;
         END;
END;



PROCEDURE ComplexLU(VAR A: CompMatrix; n:INTEGER;
                                 VAR indx: IntVector; VAR d: Double);
CONST tiny = 1.0e-20;
VAR  k,j,imax,i: integer;    sum,dum,p,q: COMPLEX; big,tem:DOUBLE;
     vv       : RealVector;  singular : BOOLEAN;
BEGIN
   singular:=false; d := 1.0;
   FOR i := 1 TO n DO
         BEGIN big:=0.0;
           FOR j := 1 TO n DO
             BEGIN 
               tem:=sqrt( A[i,j].Rl*A[i,j].Rl + A[i,j].Im*A[i,j].Im );
               IF tem > big THEN big := tem;
             END;
           IF big = 0.0 THEN singular:=true;
           IF NOT singular THEN vv[i] := 1.0/big;
         END;
   IF singular
     THEN BEGIN MatrixResult:=2; WriteLn; Write('Unit MATRIX:');
                WriteLn(' Singular Matrix in Complex_LU');
          END
     ELSE 
       BEGIN MatrixResult:=0;
         FOR j := 1 TO n DO
         BEGIN FOR i := 1 TO j-1 DO
               BEGIN sum := A[i,j];
                     FOR k := 1 TO i-1 DO
                     BEGIN p:=A[i,k]; q:=A[k,j];
                           sum.Rl := sum.Rl-p.Rl*q.Rl+p.Im*q.Im;
                           sum.Im := sum.Im-p.Rl*q.Im-p.Im*q.Rl;
                     END;
                     A[i,j] := sum
               END;
               big := 0.0;
               FOR i := j TO n DO
               BEGIN sum := A[i,j];
                     FOR k := 1 TO j-1 DO
                     BEGIN p:=A[i,k]; q:=A[k,j];
                           sum.Rl := sum.Rl-p.Rl*q.Rl+p.Im*q.Im;
                           sum.Im := sum.Im-p.Rl*q.Im-p.Im*q.Rl;
                     END;
                     A[i,j] := sum;
                     tem := vv[i]*sqrt(sum.Rl*sum.Rl+sum.Im*sum.Im);
                     IF tem >= big THEN BEGIN big := tem; imax := i END
               END;
               IF j <> imax THEN
               BEGIN FOR k := 1 TO n DO
                     BEGIN dum:=A[imax,k]; A[imax,k]:=A[j,k]; A[j,k] := dum
                     END;
                     d := -d; vv[imax] := vv[j]
               END;
               indx[j] := imax;
               IF (A[j,j].Rl = 0.0) AND (A[j,j].Im=0.0)
                 THEN BEGIN A[j,j].Rl := tiny; A[j,j].Im:=tiny END;
               IF j <> n
               THEN BEGIN p:=A[j,j];  tem:=p.Rl*p.Rl+p.Im*p.Im;
                          dum.Rl := p.Rl/tem;  dum.Im:= -p.Im/tem;
                          FOR i := j+1 TO n DO
                          BEGIN p:=A[i,j];
                                A[i,j].Rl := p.Rl*dum.Rl-p.Im*dum.Im;
                                A[i,j].Im := p.Rl*dum.Im+p.Im*dum.Rl;
                          END;
                    END
            END;
       END;
END;




FUNCTION RealDet{( M:RealMatrix ):DOUBLE};

VAR Index:IntVector; Parity,Det:DOUBLE; I,J:INTEGER;

BEGIN LU_Decompose(M,CurDimension,Index,Parity);
      Det:=1.0;
      FOR I:=1 TO CurDimension DO Det:=Det*M[I,I];
      RealDet:=Parity*Det;
END;



PROCEDURE GetComplexDet{( M:CompMatrix; VAR Det:COMPLEX )};

VAR Index:IntVector; Parity:DOUBLE; I,J:INTEGER; tem:COMPLEX;

BEGIN ComplexLU(M,CurDimension,Index,Parity);
      Det.Rl:=1.0; Det.Im:=0.0;
      FOR I:=1 TO CurDimension
          DO BEGIN tem:=Det;
                   Det.Rl:=(M[I,I].Rl*tem.Rl - M[I,I].Im*tem.Im);
                   Det.Im:=(M[I,I].Rl*tem.Im + M[I,I].Im*tem.Rl);
             END;
      Det.Im:=Parity*Det.Im;
      Det.Rl:=Parity*Det.Rl;
END;


END.