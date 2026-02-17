{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                     fft                                   *}
{*                                                                           *}
{*        Performs Fast Fourier Transform on a column of an MxFile           *}
{*                                                                           *}
{*   Author: WSC Gurney                              Last Revision: 8/7/94   *}
{*   Revised By: S Tobia                                                     *}
{*                                                                           *}
{*****************************************************************************}
program efeft(input,output);

{*****************************************************************************}
{*                                DEPENDENCIES                               *}
{*****************************************************************************}

USES MxFiler,TurboP,WinCrt,Strings, Winprocs;


{*****************************************************************************}
{*                    GLOBAL CONSTANTS AND TYPE DECLARATIONS                 *}
{*****************************************************************************}

CONST MaxPoints=4096;
      NoOfPrimes=100;
      Pi       = 3.141592653589793;
      TwoPi    = 6.283185307179596;
      PiByTwo  = 1.570796326794897;

TYPE Vectors       = ARRAY[0..MaxPoints] OF DOUBLE;
     PVector      = ^Vectors;   
     PrimeArray   = ARRAY[1..NoOfPrimes] OF INTEGER;
     Complex      = RECORD re,im:DOUBLE 
                    END;
     TransInfoRec = RECORD DataFileName        :ARRAY[1..20] OF STRING;
                           DataFileCount       :INTEGER;
                           DataIncrement       :DOUBLE;
                           TransCol,NoOfPoints :INTEGER;
                           StartRow,EndRow     :INTEGER;
                           RealData            :BOOLEAN;
                           FwdTrans,PwrSpec    :BOOLEAN;
                           SmoothPS,SupMean    :BOOLEAN;
                     END;




{*****************************************************************************}
{*                            GLOBAL VARIABLES                               *}
{*****************************************************************************}

VAR PrimeNumbers       :PrimeArray;
    TransInfo,FileTI   :TransInfoRec;
    Fn                 :INTEGER;
    Open               :BOOLEAN; 

 











{****************************************************************************}
{*                            PROCEDURES AND FUNCTIONS                      *}
{****************************************************************************}

PROCEDURE OpenCharWindow;
BEGIN IF NOT Open
      THEN BEGIN WindowOrg.X := 300;
                 WindowOrg.Y := 350;
                 StrCopy(WindowTitle,'FFT Monitor');
                 InitWinCrt;
                 Open:=TRUE;
           END;
END;


PROCEDURE WriteHeader;

BEGIN WriteLn; WriteLn; 
      WriteLn('*******************  FFT  Rev 5.03 **********************');
      WriteLn; 
END;



PROCEDURE WriteFooter;

BEGIN WriteLn;
      WriteLn('*********************************************************');
      WriteLn;
END;




PROCEDURE DisplayUseage;

BEGIN WriteLn('Useage  : fft [switches] <name1> [<name2> <name3>...]');
      WriteLn;
      WriteLn('Function: <name>.mx --- FFT ----> <name>.fft.mx');
      WriteLn('Switches: -c <Col>  --> Transform <Col>');
      WriteLn('          -s <Row>  --> Start  at <Row>');
      WriteLn('          -f <Row>  --> Finish at <Row>');
      WriteLn('          -d <Inc>  --> Data inc= <Inc>');
      WriteLn('          -i        --> O/P inverse transform');
      WriteLn('          -p        --> O/P power spec to <name>.psp.mx');
      WriteLn('          -t        --> Smooth power spectrum');
      WriteLn('          -m        --> Suppress data mean when smoothing');
      WriteLn;
      WriteLn('NB: <name1>..<nameN> processed with same switch settings');
      WriteLn('  : O/P to <name>.fft is freq, Re{FFT}, Im{FFT}');
      WriteLn('  : O/P to <name>.psp is freq, Power Dens, Phase');
      WriteLn('  : Inverse transform assumes Re{} Im{} in adjacent cols');
END;




PROCEDURE InitTransInfo( VAR I:TransInfoRec );

BEGIN I.DataIncrement:=1.0;       I.TransCol:=2;
      I.StartRow:=1;              I.EndRow:=-1;
      I.FwdTrans:=TRUE;           I.PwrSpec:=FALSE;
      I.SmoothPS:=FALSE;          I.SupMean:=FALSE;     
      I.RealData:=TRUE;           I.DataFileCount:=0;
END;











PROCEDURE ParseReal( VAR R:DOUBLE; VAR CurArg:STRING; VAR NxtArg:INTEGER );

VAR Ep:INTEGER; TemVal:DOUBLE; TS:STRING;

BEGIN  IF length(CurArg)>0
       THEN BEGIN DblVAL(CurArg,TemVal,Ep);
                  IF Ep=0 THEN R:=TemVal;
            END
       ELSE IF NxtArg<(argc-1)
            THEN BEGIN argv(NxtArg+1,TS);
                       Trim(TS);
                       DblVAL(TS,TemVal,Ep);
                       IF Ep=0 THEN BEGIN R:=TemVal; NxtArg:=NxtArg+1 END;
                 END;
END; 


PROCEDURE ParseInt( VAR I:INTEGER; VAR CurArg:STRING; VAR NxtArg:INTEGER );

VAR Ep:INTEGER; TemVal:INTEGER; TS:STRING;

BEGIN  IF length(CurArg)>0
       THEN BEGIN IntVAL(CurArg,TemVal,Ep);
                  IF Ep=0 THEN I:=TemVal;
            END
       ELSE IF NxtArg<(argc-1)
            THEN BEGIN argv(NxtArg+1,TS);
                       Trim(TS);
                       IntVAL(TS,TemVal,Ep);
                       IF Ep=0 THEN BEGIN I:=TemVal; NxtArg:=NxtArg+1 END;
                 END;
END; 








PROCEDURE InitPrimes(VAR P:PrimeArray );
 
BEGIN P[1]:=2;  P[2]:=3;  P[3]:=5;  P[4]:=7;  P[5]:=11; P[6]:=13; P[7]:=17;
      P[8]:=19; P[9]:=23; P[10]:=29;P[11]:=31;P[12]:=37;P[13]:=41;P[14]:=43;
      P[15]:=47;P[16]:=53;P[17]:=59;P[18]:=61;P[19]:=67;P[20]:=71;P[21]:=73;
      P[22]:=79;P[23]:=83;P[24]:=89;P[25]:=97;P[26]:=101;P[27]:=103;P[28]:=107;
      P[29]:=109;P[30]:=113;P[31]:=127;P[32]:=131;P[33]:=137;P[34]:=139;
      P[35]:=149;P[36]:=151;P[37]:=157;P[38]:=163;P[39]:=167;P[40]:=173;
      P[41]:=179;P[42]:=181;P[43]:=191;P[44]:=193;P[45]:=197;P[46]:=199;
      P[47]:=211;P[48]:=223;P[49]:=227;P[50]:=229;P[51]:=233;P[52]:=239;
      P[53]:=241;P[54]:=251;P[55]:=257;P[56]:=263;P[57]:=269;P[58]:=271;
      P[59]:=277;P[60]:=281;P[61]:=283;P[62]:=293;P[63]:=307;P[64]:=311;
      P[65]:=313;P[66]:=317;P[67]:=331;P[68]:=337;P[69]:=347;P[70]:=349;
      P[71]:=353;P[72]:=359;P[73]:=367;P[74]:=373;P[75]:=379;P[76]:=383;
      P[77]:=389;P[78]:=397;P[79]:=401;P[80]:=409;P[81]:=419;P[82]:=421;
      P[83]:=431;P[84]:=433;P[85]:=439;P[86]:=443;P[87]:=449;P[88]:=457;
      P[89]:=461;P[90]:=463;P[91]:=467;P[92]:=479;P[93]:=487;P[94]:=491;
      P[95]:=499;P[96]:=503;P[97]:=509;P[98]:=521;P[99]:=523;P[100]:=541;
END;


















PROCEDURE ParseCommandLine( VAR I:TransInfoRec );

VAR an:INTEGER; temp:STRING; Sel:CHAR;

BEGIN an:=1; 
      WHILE an<argc
      DO BEGIN argv(an,temp);
               Trim(temp);
               IF temp[1]='-'
               THEN BEGIN IF length(temp)=1 THEN Sel:='?'
                                            ELSE Sel:=temp[2];
                          Delete(temp,1,2);
                          CASE Sel OF
                           'c','C': ParseInt(I.TransCol,temp,an);
                           's','S': ParseInt(I.StartRow,temp,an);
                           'f','F': ParseInt(I.EndRow,temp,an);
                           'd','D': ParseReal(I.DataIncrement,temp,an);
                           'i','I': I.FwdTrans:=FALSE;  
                           'p','P': I.PwrSpec:=TRUE;
                           't','T': I.SmoothPS:=TRUE;
                           'm','M': I.SupMean:=TRUE;
                            ELSE BEGIN END; 
                          END;
                    END
              ELSE WITH I
                   DO BEGIN DataFileCount:=DataFileCount+1; 
                            DataFileName[DataFileCount]:=temp; 
                       END;
              an:=an+1;
         END;
      I.RealData:=I.FwdTrans;
END;


































PROCEDURE FFT_Step(VAR zinr,zini,zoutr,zouti:PVector; after,now,before:INTEGER);

VAR angle:DOUBLE;
    ia,ib,in1,j,aftbef,aftbefn1,aftnow,index1,index2,index4:INTEGER;
    arg,omega,value1,value2,value3,czero:Complex;

BEGIN 
      czero.re:=0.0; czero.im:=0.0;
      angle:=TwoPi/(now*after);
      omega.re:=cos(angle); omega.im:=-sin(angle);
      arg.re:=1.0; arg.im:=0.0;
      aftbef:=after*before; aftbefn1:=aftbef*(now-1);
      aftnow:=after*now;
      FOR j:=1 TO now DO
      BEGIN
          FOR ia:=1 TO after DO
              BEGIN
              FOR ib:=1 TO before DO
                  BEGIN
                  index1:=aftbefn1 + after*(ib-1)+ia;
                  value1.re:=zinr^[index1];
                  value1.im:=zini^[index1];
                  FOR in1 :=now-1 DOWNTO 1 DO
                      BEGIN
                      index2:=aftbef*(in1-1)+after*(ib-1)+ia;
                      value2.re:=zinr^[index2];
                      value2.im:=zini^[index2];
                      value3.re:=value1.re*arg.re-value1.im*arg.im+value2.re;
                      value3.im:=value1.im*arg.re+value1.re*arg.im+value2.im;
                      value1:=value3;
                      END;
                  index4:=aftnow*(ib-1)+after*(j-1)+ia;
                  zoutr^[index4]:=value1.re;
                  zouti^[index4]:=value1.im
                  END;
              value2.re:=arg.re*omega.re-arg.im*omega.im;
              value2.im:=arg.im*omega.re+arg.re*omega.im;
              arg:=value2;
              END;
      END;
END;


























PROCEDURE FFT( VAR z1r,z1i:PVector; n:INTEGER; VAR increment:DOUBLE;
                                          VAR TransOk:BOOLEAN;  fwd:BOOLEAN);

VAR    after, now, before,next, inzee,j,nj,ErrorNo:INTEGER;
       nextprime, nextgtmx : BOOLEAN; 
       z2r,z2i:PVector;

BEGIN  New(z2r);New(z2i);
       ErrorNo:=0;
       FOR j:=n DOWNTO 1 DO z1r^[j]:=z1r^[j-1]; z1i^[j]:=z1i^[j-1];

       IF NOT fwd THEN FOR j:=1 TO n DO z1i^[j]:=-z1i^[j];
       inzee:=1;
       IF n<1
       THEN ErrorNo:=1
       ELSE
       BEGIN
         after:=1; before:=n; next:=1; nextgtmx:=false;
         REPEAT  nextprime:=(before mod(PrimeNumbers[next]))=0;
                 IF nextgtmx OR nextprime
                 THEN BEGIN
                        now:=PrimeNumbers[next];
                        before:=before DIV (PrimeNumbers[next])
                      END
                 ELSE BEGIN
                      next:=next+1;
                      nextgtmx:= next>NoOfPrimes;
                      IF nextgtmx
                      THEN BEGIN
                           ErrorNo:=2;
                           now:=before; before:=1
                           END
                      END;
                 IF nextprime
                 THEN BEGIN
                      IF inzee=1
                      THEN FFT_Step(z1r,z1i,z2r,z2i,after,now,before)
                      ELSE FFT_Step(z2r,z2i,z1r,z1i,after,now,before);
                      inzee:=3-inzee; after:=after*now;
                      END;
         UNTIL before=1;
         IF inzee=2 THEN BEGIN z1r:=z2r; z1i:=z2i END;
         IF NOT fwd THEN nj:=-1 ELSE nj:=1;
         FOR j:=1 TO n DO
             BEGIN
                  z1r^[j-1] := z1r^[j]*increment;
                  z1i^[j-1] := z1i^[j]*increment*nj;
             END;
         increment:=1/(n*increment);
         TransOk:=(ErrorNo=0);
         IF TransOk 
          THEN 
          ELSE BEGIN 
                     IF ErrorNo=1 THEN Messagebox(0,'Transformation Failed : No Data','Warning',0)
                                  ELSE Messagebox(0,'Transformation Failed : Too Many Primes','Warning',0);
               END;
     END;
END;













PROCEDURE GetData (Fn:INTEGER; VAR Ti:TransInfoRec; VAR R,I:PVector; 
                                                            VAR OK:BOOLEAN);

VAR InFile:MxFilid; FileRows,FileCols,LStart,LEnd,Row:LONGINT; 
    TempR,TempI:DOUBLE;
    strtemp1 : array[0..100] of char;
    strtemp2 : array[0..20] of char;
    tempstr : string[15];

BEGIN OpenMX(InFile,Ti.DataFileName[Fn],FileRows,FileCols);
      WITH Ti
      DO IF RealData
          THEN OK:=(TransCol<=FileCols) AND (TransCol>0) AND (MxResult=0)
          ELSE OK:=((TransCol+1)<=FileCols) AND (TransCol>0) AND (MxResult=0);
      IF OK
      THEN WITH Ti
           DO BEGIN NoOfPoints:=0;
                    LStart:=StartRow; LEnd:=EndRow;
                    IF LStart >=FileRows THEN LStart:=1;
                    IF (LEnd<LStart) OR (LEnd>FileRows)
                       THEN LEnd:=FileRows;
                    FOR Row:=LStart TO LEnd
                    DO BEGIN ReadElement(InFile,Row,TransCol,TempR);
                             IF RealData
                               THEN TempI:=0.0
                               ELSE ReadElement(InFile,Row,TransCol+1,TempI);
                             IF (TempR<>NoEntry) AND (TempI<>NoEntry)
                               THEN BEGIN R^[NoOfPoints]:=TempR;
                                          I^[NoOfPoints]:=TempI;
                                          NoOfPoints:=NoOfPoints+1;
                                    END;
                       END;
                    CloseMX(InFile);
              END
       ELSE BEGIN
                  IF MxResult=0 
                  THEN BEGIN
                            MessageBox(0,'Specified column(s) outside file range','Warning',0);
                            CloseMX(InFile);
                       END
                  ELSE BEGIN
                            MessageBox(0,'Cant open data file','Warning',0);
                       END;
            END;
END;
























PROCEDURE MakePwr( VAR Ty:TransInfoRec; VAR idr,idi:PVector);

VAR n:INTEGER;         tr,ti,powdens,rev,imv,arev,aimv,fqang,ang : DOUBLE;
    l,t,nt : Complex;  alarm                                     : BOOLEAN;

BEGIN WITH Ty DO
      BEGIN FOR n:=0 TO NoOfPoints-1 
            DO
            BEGIN
                  rev:=idr^[n];     imv:=idi^[n];
                  arev:=ABS(rev); aimv:=ABS(imv);
                  powdens:=(arev*arev+aimv*aimv)*DataIncrement;
                  IF aimv < 1 THEN alarm:=(arev=0.0)
                              ELSE alarm:=(arev < aimv*1E-31);
                  IF alarm THEN fqang:=PiByTwo
                           ELSE fqang:=arctan(aimv/arev);
                  IF rev < 0.0 THEN ang:=Pi-fqang
                               ELSE ang:=fqang;
                  IF imv < 0.0 THEN ang:=-ang;
                  idr^[n]:=powdens;
                  idi^[n]:=ang;
            END;
            IF SupMean THEN BEGIN idr^[0]:=0.0;
                                  idi^[0]:=0.0;
                            END;
            IF SmoothPS THEN
            BEGIN idr^[NoOfPoints]:=idr^[0];
                  idi^[NoOfPoints]:=idi^[0];
                  t.re:=idr^[NoOfPoints-1];
                  t.im:=idi^[NoOfPoints-1];
                  nt.re:=idr^[0];
                  nt.im:=idi^[0];
                  FOR n:=0 TO NoOfPoints-1 DO
                  BEGIN l:=t; t:=nt;
                        nt.re:=idr^[n+1];
                        nt.im:=idi^[n+1];
                        tr:=0.25*l.re+0.5*t.re+0.25*nt.re;
                        ti:=0.25*l.im+0.5*t.im+0.25*nt.im;
                        idr^[n]:=tr;
                        idi^[n]:=ti;
                  END;
            END;
      END;
END;

















FUNCTION FindEndSlash(S:STRING):INTEGER;

VAR Tail : INTEGER;

BEGIN Tail:=Length(S);  
      WHILE S[Tail]<>'\'
      DO Tail:=Tail-1;
      FindEndSlash:=Tail;
END;



PROCEDURE Output( Fn:INTEGER; VAR Ti:TransInfoRec; VAR R,I:PVector );

VAR OutFile:MxFilid;  OutName:STRING;  ExPos,Row:INTEGER; Freq:DOUBLE;
    Strtemp: string;
    Strtemp2: array[0..20] of char;

BEGIN OutName:=Ti.DataFileName[Fn];
      ExPos:=index(OutName,'.mx');
      IF ExPos>0 THEN Delete(OutName,ExPos,3);
      IF (Length(OutName)-FindEndSlash(OutName))>4
      THEN Delete(Outname,FindEndSlash(OutName)+5,4);

      IF Ti.PwrSpec THEN OutName:=OutName+'_psp.mx'
                    ELSE OutName:=OutName+'_fft.mx';
      NewMX(OutFile,OutName,3);
      IF MxResult<>0
      THEN MessageBox(0,'O/P failed - Cant create output file','Warning',0)
      ELSE BEGIN
                 FOR Row:=1 TO Ti.NoOfPoints
                 DO BEGIN  Freq:=(Row-1)*Ti.DataIncrement;
                           WriteElement(OutFile,Row,1,Freq);
                           WriteElement(OutFile,Row,2,R^[Row-1]);
                           WriteElement(OutFile,Row,3,I^[Row-1]);
                    END;
                  CloseMX(OutFile);
           END;
END;



PROCEDURE Transform( Fn:INTEGER; VAR Ti:TransInfoRec );

VAR R,I:PVector;  OK :BOOLEAN;

BEGIN New(R);New(I);
      WITH Ti DO
      BEGIN GetData(Fn,Ti,R,I,OK);
            IF OK
            THEN BEGIN FFT(R,I,NoOfPoints,DataIncrement,OK,FwdTrans);
	               IF OK 
                       THEN BEGIN IF PwrSpec THEN MakePwr(Ti,R,I);
                                  Output(Fn,Ti,R,I);
                            END;
                 END;
            IF Fn<DataFileCount THEN ;
      END;
END;
















{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

BEGIN {OpenCharWindow;
      WriteHeader;
      IF argc<2
      THEN DisplayUseage

      ELSE BEGIN}Open:=TRUE;
                 InitTransInfo(TransInfo);
                 InitPrimes(PrimeNumbers);
                 ParseCommandLine(TransInfo);
                 FOR Fn:=1 TO TransInfo.DataFileCount
                      DO BEGIN FileTI:=TransInfo;
                               Transform(Fn,FileTI);
                         END;
      {     END;
      WriteFooter;}   
END.
