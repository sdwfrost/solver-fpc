{*****************************************************************************}
{*                                                                           *}
{*                               SOLVER UTILITY                              *}
{*                                    mkpg                                   *}
{*                                                                           *}
{*      Assembles PostScript plot discriptions into a one-page plot          *}
{*   NOTE: expects name of PS initialisation file to be passed as first arg  *}
{*                                                                           *}
{*   Author: WSC Gurney                                                      *}
{*                                                                           *}
{*   Revised by: S. Tobia                          Last Revision:   5/5/94   *}
{*                                                                           *}
{*****************************************************************************}
PROGRAM mkpg(input,output);
{$M 16384,8192}

USES MxFiler,TurboP,WinCrt,Winprocs,strings;

CONST
   MaxFiles =32;
   MaxSwitches = 15;
   VisibleTextSize = 70.0;
   VisibleScale =0.55;
   TitleHeight = 276;
   TopGap = 300;  (*No Less Than 240*)
   LeftMargin = 720; 
   FrameHeight = 3000;
   FrameWidth = 4000;
   NonPrintable = 240;
   TextHeight = 540;
   
TYPE NArray = array[1..MaxFiles+1+MaxSwitches] OF STRING;
     Posn   = RECORD X,Y:INTEGER END;
     PgSpec = RECORD Scale:String; Portrait:BOOLEAN; 
                     Origin:ARRAY[1..100] OF Posn;
              END;

Page = RECORD Scale:DOUBLE;
              Portrait:BOOLEAN;
              Rows:INTEGER;
              Cols:INTEGER;
         END;


VAR  NameArray:NArray;    FileCount,FileNo:INTEGER;  SigFig,argc:INTEGER;
     OutF:text;           OpOK,Margin,Keep:BOOLEAN;  PageSpec:PgSpec;
     Width,Height:REAL;   Scale:DOUBLE;              Title:String;



















PROCEDURE DisplayUsage;
BEGIN
  WriteLn ('Usage    : psprn [ -E ] [ -P.. ] [ -US ] [ -UL ] [ -A4 ] [ -A3 ]');
  WriteLn ('          [-UD Width Height] [ -M ] [-T "Title of Page" ]');
  WriteLn ('          <name1> [ <name2>, <name3> ... <name32> ]');
  WriteLn;
  WriteLn ('Function : Assemble PostScript plot descriptions in <name1>.ps');
  WriteLn ('           etc into a single page description in a temporary file');
  WriteLn ('           page.epsf. Send this to laser printer defined by the -P');
  WriteLn ('           switch (default if switch absent). Removes page.epsf');
  WriteLn;
  WriteLn ('Switches : ');
  WriteLn ('-Pprinter  --> Send output to the named printer.');
  WriteLn ('-E         --> Creates an Encapsulated PostScript file, page.epsf');
  WriteLn ('-US        --> Plot onto U.S. Letter paper');
  WriteLn ('-UL        --> Plot onto U.S. Legal paper');
  WriteLn ('-A4        --> Plot onto A4 paper             {default}');  
  WriteLn ('-A3        --> Plot onto A3 paper');
  WriteLn ('-UD W H    --> Specifies a user defined paper size in millimetres.');
  WriteLn ('-M         --> Adds a 1 inch margin at left of plot.');
  WriteLn ('-T "Title" --> Adds specified title over whole page.');  
 END;









PROCEDURE ReadPlots(VAR Args:NArray; VAR an:INTEGER);

VAR Index,TitleIndex,Count:INTEGER; Arg:STRING;
    ParamStrF:Text;
   
BEGIN an:=1;     
      Args[an]:=ParamStr(1);
      {$I-}
      Assign(ParamStrF,'~ParamSt.SFW');
      ReSet(ParamStrF);
      {$I+}
      IF IOResult<>0
      THEN BEGIN Messagebox(0,'Halted! Could not read from Temporary File',nil,0);
                 HALT;
           END;
      WHILE NOT EOF(ParamStrF)
      DO BEGIN an:=an+1;
               ReadLn(ParamStrF,Args[an]);
         END; 
     { Erase(ParamStrF);}
END;














PROCEDURE ParsePaper(a,b:CHAR;Dim1,Dim2:REAL;VAR Index:INTEGER;
                      VAR W:REAL; VAR H:REAL; VAR Args:NArray);

VAR Switch : STRING;

BEGIN
     IF (Args[Index][2]=a) AND (Args[Index][3]=b)
     THEN BEGIN
               Switch:='-'+a+b;
               W:=Dim1; H:=Dim2;
               IF Args[Index]<>Switch
               THEN BEGIN  (*This makes possible no space after switch*)
                         Delete(Args[Index],1,3); 
                         Index:=Index-1;      
                    END;  
       END;
END;







PROCEDURE UDPaper(VAR Args:NArray; VAR Index:INTEGER; VAR W:REAL; VAR H:REAL);

VAR Ep:INTEGER; TS:DOUBLE;

BEGIN
     IF (Args[Index][2]='U') AND (Args[Index][3]='D')
     THEN BEGIN
               IF Args[Index]='-UD'
               THEN
                   Index:=Index+1 (*Move by switch*)
               ELSE
                   Delete(Args[Index],1,3);
               DblVAL(Args[Index],TS,Ep);

               IF (Ep=0) AND (TS>50)
               THEN BEGIN
                         W:=(TS/25.4)*720.0;
                         DblVAL(Args[Index+1],TS,Ep);
                         IF (Ep=0) AND (TS>50)
                         THEN
                             H:=(TS/25.4)*720.0
                         ELSE BEGIN
                                   W:=5950; 
                                   IF Ep=0 
                                   THEN Messagebox(0,'Height {in millimetres} too small defaulted to A4',nil,0)
                                   ELSE Messagebox(0,'User Defined Height not a number defaulted to A4',nil,0);
                              END;
                         END
               ELSE BEGIN    
                         H:=8419;    
                         IF Ep=0 
                         THEN Messagebox(0,'Width {in millimetres} too small defaulted to A4',nil,0)
                         ELSE Messagebox(0,'User Defined Width not a number defaulted to A4',nil,0);
                    END;
               Index:=Index+1;
          END;
END;






PROCEDURE ParseBoolean (a:CHAR;VAR Args : NArray;
                        VAR Index:INTEGER;VAR Flag:BOOLEAN);

VAR Switch:STRING; 

BEGIN 
     Switch:='-'+a;
     IF (Args[Index][2]=a)
     THEN BEGIN
               Flag:=TRUE;
               IF Args[Index]<>Switch
               THEN BEGIN     (*This makes possible no space after switch*)              
                         Delete(Args[Index],1,2); 
                         Index:=Index-1;      
                    END;   
          END;
END;





PROCEDURE ParseCommandLine(VAR W:REAL;VAR H:REAL;VAR Cnt:INTEGER;
           VAR Names:NArray;VAR Title:STRING; VAR Margin:BOOLEAN; 
           VAR Keep : BOOLEAN);
           (* Note this is different in the Sun/UNIX version *)

VAR an,Ep,Index:INTEGER; TS:DOUBLE;
    Args:NArray;

BEGIN 
     Cnt:=0; W:=5950; H:=8419;
     Ep:=0; TS:=0; Title:='NULL';
     Margin:=FALSE;
     ReadPlots(Args,an);
     Index:=0;
     WHILE an>Index 
     DO BEGIN
             Index:=Index+1;
             IF Args[Index][1]='-' 
             THEN BEGIN
                       UDPaper(Args,Index,W,H);
                       ParsePaper('A','4',5950,8419,Index,W,H,Args);
                       ParsePaper('A','3',8419,11900,Index,W,H,Args);
                       ParsePaper('U','L',6120,10080,Index,W,H,Args);
                       ParsePaper('U','S',6120,7920,Index,W,H,Args);
                       ParseBoolean ('M',Args,Index,Margin);
                       ParseBoolean ('E',Args,Index,Keep);
                       IF Args[Index][2]='T'
                       THEN BEGIN (*Parse Title Switch*)
                                 IF Args[Index]='-T'
                                 THEN Index:=Index+1 
                                 ELSE Delete(Args[Index],1,2);       
                                 Title:=Args[Index];
                            END;
                  END
             ELSE BEGIN
                       Cnt:=Cnt+1;
                       Names[Cnt]:=Args[Index];
                  END;
        END;
END;



PROCEDURE Swap(VAR A:REAL; VAR B:REAL);

VAR Hold:REAL;

BEGIN
     Hold:=A;
     A:=B;
     B:=Hold;
END;




PROCEDURE FindSpace(S:STRING;Spaces,Start:INTEGER;VAR Index:INTEGER);

VAR Count:INTEGER;

BEGIN
     Index:=Start-1; 
     FOR Count:=1 to Spaces 
     DO BEGIN  
             Index:=Index+1;           
             WHILE S[Index]<>' '
             DO 
               Index:=Index+1;

        END;
END;




FUNCTION FindEndBracket(S:STRING):INTEGER;

VAR Tail : INTEGER;

BEGIN
     Tail:=Length(S);  
     WHILE S[Tail]<>')' DO
        Tail:=Tail-1;
     FindEndBracket:=Tail;
END;                  




        
PROCEDURE GetLegend(VAR Buffer:STRING; Scale:DOUBLE);

VAR OldXS,NewXS:STRING;
    NewX,OldX,Front,Back,Dummy:INTEGER;

BEGIN
     Front:=FindEndBracket(Buffer);
     FindSpace(Buffer,1,Front,Front);
     FindSpace(Buffer,2,Front,Back);
     OldXS:=Buffer;
     Delete(OldXS,Back,(Length(OldXS)-Back+1));
     Delete(OldXS,1,Front);
     IntVAL(OldXS,OldX,Dummy);
     OldX:=1250-OldX;
     NewX:=ROUND(1250-(OldX*( VisibleTextSize /(120*Scale) )));
     IntegerToString(NewX,NewXS);
     Delete(Buffer,Front,(Length(Buffer)-Front+1));
     Buffer:=Buffer+' '+NewXS+' 2500'+' pcv';
END;

PROCEDURE Squirt( Name:STRING; VAR OutF:text;Scl:DOUBLE);
 
VAR InF:text;   Buffer,NewYS:STRING;
    NewY,Front:INTEGER;
    temp : pchar;

BEGIN 
      NewY:=ROUND(1000.0-(2.4*VisibleTextSize/Scl));
      IntegerToString(NewY,NewYS);

      IOErrorChecksOFF; {$I-}
      Assign(Inf,Name);
      reset(InF);
     { reset(InF,Name);}
      IOErrorChecksON;  {$I+}
      IF LastIOErrorCode<>IO_NoError then begin
         temp := '';
         strpcopy(temp,Name+' NOT found 1 ');
         Messagebox(0,temp,nil,0);
      end ELSE BEGIN
                (*WriteLn(Name,' -----> page.epsf');*)
                WHILE NOT eof(InF)
                DO BEGIN
                        readln(InF,Buffer);
                        IF (Buffer='% Write Y Legend') AND (Scl< VisibleScale) 
                        THEN BEGIN
                                  WriteLn(OutF,Buffer);
                                  readln(InF,Buffer);
                                  GetLegend(Buffer,Scl);
                                  WriteLn(OutF,Buffer);
                             END
                        ELSE BEGIN
                                  IF (Buffer='% Write X Legend') 
                                                       AND (Scl< VisibleScale)
                                  THEN BEGIN
                                            WriteLn(OutF,Buffer);
                                            readln(InF,Buffer);
                                            Front:=FindEndBracket(Buffer);
                                            FindSpace(Buffer,2,Front,Front);
                                            Delete(Buffer,Front,
                                                    (Length(Buffer)-Front+1));
                                            Buffer:=Buffer+' '+NewYS+' pch';
                                            WriteLn(OutF,Buffer);
                                       END
                                  ELSE   
                                      WriteLn(OutF,Buffer);  
                             END;   
                   END; 
                close(InF);    
           END;
END;



















PROCEDURE SquirtHeader( Name:STRING; VAR OutF:text ; Scl:DOUBLE; 
                        W,H:REAL; Portrait : BOOLEAN);

VAR InF:text;   Buffer,NewSize,WS,HS:STRING;
    Size:REAL;  temp : pchar;

BEGIN 
      WriteLn(OutF,'%!PS-Adobe-2.0 EPSF-2.0');
      
      IF Portrait=FALSE
      THEN Swap(W,H);
      IntegerToString(Round(W/10),WS);
      IntegerToString(Round(H/10),HS);
      
      WriteLn(OutF,'%%BoundingBox: 0 0 '+WS+' '+HS);
      IF Scale< VisibleScale
      THEN BEGIN
                Size:=VisibleTextSize/Scl;
                IntegerToString(ROUND(Size),NewSize);
                NewSize:='/chrht {'+NewSize+'} def';
           END
      ELSE
          NewSize:='/chrht {120} def';

     IOErrorChecksOFF; {$I-}
     Assign(InF,Name);
     Reset(InF);
     { reset(InF,Name);}
     IOErrorChecksON;  {$I+}
     IF LastIOErrorCode<>IO_NoError THEN begin
         temp := '';
         strpcopy(temp,Name+' NOT found 2 ');
         Messagebox(0,temp,nil,0);
     end ELSE BEGIN
               WHILE NOT eof(InF)
               DO BEGIN
                       readln(InF,Buffer);
                       IF Buffer='/chrht {120} def'
                       THEN 
                           WriteLn(OutF,NewSize)
                       ELSE            
                           WriteLn(OutF,Buffer);
                  END;
               close(InF);    
          END;
END;







PROCEDURE OpenOutputFile(VAR OutF:text; Name:String; VAR OK:BOOLEAN);
var
   temp : pchar;

BEGIN IOErrorChecksOFF; {$I-}
      Assign(Outf,Name);
      ReWrite(OutF);
     { Rewrite(OutfF,Name);}
      IOErrorChecksON;  {$I+}
      OK:=(LastIOErrorCode=IO_NoError);
      IF NOT OK then begin
         temp := '';
         strpcopy(temp,'Terminated: cant create '+Name);
         Messagebox(0,temp,nil,0);
      end;
END;







PROCEDURE ExtendFileNames( Cnt:INTEGER; VAR NA:NArray);

VAR n:INTEGER;

BEGIN FOR n:=2 TO Cnt
      DO IF length(NA[n])>0
         THEN IF index(NA[n],'.')=0
              THEN NA[n]:=NA[n]+'.ps';
END;






PROCEDURE InitPage(Ps:PgSpec; N:String; VAR OutF:text;W,H:REAL;
                   Keep:BOOLEAN);

VAR WidthS:STRING; Dummy:INTEGER; S:DOUBLE;

BEGIN  
      DblVAL(Ps.Scale,S,Dummy); 
      SquirtHeader(N,OutF,S,W,H,Ps.Portrait);
      IF NOT Ps.Portrait AND NOT Keep
      THEN BEGIN 
                 IntegerToString(Round(W),WidthS);
                 WriteLn(OutF,'  ');
                 WriteLn(OutF,'% Landscape Set-up');
                 WriteLn(OutF,'  90 rotate');
                 WriteLn(OutF,'  0 -'+WidthS+' translate');
           END;
END;






PROCEDURE ClosePage(VAR OutF:text);
BEGIN WriteLn(OutF,'  ');
      WriteLn(OutF,'% Page finished - print it');
      WriteLn(OutF,'showpage'); 
END;





PROCEDURE ClosePic(VAR OutF:text);
BEGIN WriteLn(OutF,' grestore');
      WriteLn(OutF,'% Frame finished');
END;

PROCEDURE InitPic( N:INTEGER; P:PgSpec; VAR O:text);

VAR Xs,Ys:String;

BEGIN IntegerToString(P.Origin[N].X,Xs); 
      IntegerToString(P.Origin[N].Y,Ys);
      WriteLn(O,'  ');
      WriteLn(O,'% Frame setup');
      WriteLn(O,'  gsave');
      WriteLn(O,'  ',Xs,' ',Ys,'  translate');
      WriteLn(O,'  ',P.Scale,' ',P.Scale,' scale');
      WriteLn(O,'  ');
END;

FUNCTION Expand(InStr:String):STRING;

VAR Count:INTEGER;

BEGIN Count:=0;
      WHILE Count<=Length(InStr)
      DO BEGIN IF (InStr[Count]='(') OR (InStr[Count]=')') OR (InStr[Count]='\')
               THEN BEGIN Insert('\',InStr,Count);
                          Count:=Count+1;
                    END;
               Count:=Count+1;
         END;
      Expand:=InStr;
END;




PROCEDURE TitlePage ( P:PgSpec; Title:String; VAR O:text ;
                      W,H:REAL; Margin:BOOLEAN);

VAR Line,XPos,YPos,THS:STRING;

BEGIN
     IF (P.Portrait=FALSE) AND (Margin=TRUE) 
     THEN W:=W-LeftMargin;
     IF P.Portrait=FALSE 
     THEN Swap(W,H);
     IntegerToString(TitleHeight,THS);
     IntegerToString(ROUND((W/2)),XPos);
     IntegerToString(ROUND(H-TitleHeight-TopGap),YPos);
     Line:='  ('+Expand(Title)+') '+XPos+' '+YPos+' pch';  

     WriteLn(O,'  ');
     WriteLn(O,'% Write Page Title');
     WriteLn(O,'  gsave');
     WriteLn(O,'  /Times-Roman findfont');
     WriteLn(O,'  '+THS+' scalefont');
     WriteLn(O,'  setfont');
     WriteLn(O,Line);
     WriteLn(O,'  grestore');
END;






FUNCTION DivUp(a,b:INTEGER):INTEGER; (*Divides a / b and rounds up*)

VAR Result:INTEGER;

BEGIN
     Result:=a DIV b;
     IF (a MOD b) <> 0 
     THEN Result:=Result+1;
     DivUp:=Result;
END;








PROCEDURE GetScale(R,C:INTEGER;VAR SetUp:Page;W,H,GraphLength,GraphHeight:REAL);

VAR XScale,YScale,PScale,LScale:REAL;

BEGIN
     XScale:=W/(C*GraphLength);   (*Portrait*)
     YScale:=H/(R*GraphHeight);

     IF XScale<YScale
     THEN PScale:=XScale
     ELSE PScale:=YScale;

     XScale:=H/(C*GraphLength);  (*Landscape*)
     YScale:=W/(R*GraphHeight);
     IF XScale<YScale
     THEN LScale:=XScale
     ELSE LScale:=YScale;

     IF PScale>LScale
     THEN BEGIN        (*Return Largest Scale*)
               SetUp.Scale:=PScale;
               SetUp.Portrait:=TRUE;
               SetUp.Rows:=R;
               SetUp.Cols:=C;
          END
     ELSE BEGIN
               SetUp.Scale:=LScale;
               SetUp.Portrait:=FALSE;
               SetUp.Rows:=R;
               SetUp.Cols:=C;
          END;
END;




PROCEDURE SetPage(VAR Setup:Page; Cnt:INTEGER; 
                  Width,Height,GraphLength,GraphHeight:REAL);

VAR Rows,Cols,Temp,Times:INTEGER;
    Result,Setup1,Setup2:Page;

BEGIN 
     Rows:=Cnt;
     Cols:=1;
     Setup.Scale:=0;
     Setup1.Scale:=0;
     Setup2.Scale:=0;
     FOR Times:=1 to DivUp(Cnt,2)
     DO BEGIN
             Temp:= DivUp(Cnt,Cols);
             GetScale(Temp,Cols,Setup1,Width,Height,GraphLength,GraphHeight);
             IF Cols+1<=Cnt
             THEN BEGIN
                       Temp:=DivUp(Cnt,Cols + 1);
                       GetScale(Temp,Cols+1,Setup2,Width,Height,
                                                    GraphLength,GraphHeight);
                  END;
             IF Setup1.Scale>Setup2.Scale
             THEN Result:=Setup1
             ELSE Result:=Setup2;
             IF Result.Scale>Setup.Scale
             THEN  Setup:=Result; (*find overall max*)
             Cols:=Cols+2;
             Rows:=DivUp(Cnt,Cols);
        END;
END;

PROCEDURE FormatPage( VAR Ps:PgSpec; Cnt:INTEGER; Width,Height:REAL;
                      VAR Scale:DOUBLE; Title:STRING;Margin:BOOLEAN);

VAR GraphLength,GraphHeight,MScale:REAL;
    StartX,OriginX,OriginY,Cols,Rows,Offset,i,j:INTEGER;
    SpacingX,SpacingY,Spares,Graph,Border:INTEGER;
    Setup:Page;

BEGIN 
     Border:=TextHeight;
     IF Cnt>18 THEN Border:=Border+200;
     IF Cnt<7 THEN Border:=Border-100;
     Height:=Height-(2.0*NonPrintable);Width:=Width-(2.0*NonPrintable); 
     IF Margin=TRUE
     THEN BEGIN
               Width := Width-LeftMargin; Border := Border + 150;
          END;
     
     GraphHeight:=FrameHeight+(Border*2);
     GraphLength:=FrameWidth+(Border*2);
     SetPage(Setup,Cnt,Width,Height,GraphLength,GraphHeight);
     Ps.Portrait:=Setup.Portrait;
     IF Setup.Portrait = FALSE
     THEN Swap(Width,Height);
     Scale:=Setup.Scale; 

     IF Title <> 'NULL'
     THEN BEGIN
               MScale:=(Height-(TopGap+TitleHeight))/Height;
               Height:=Height*MScale; Scale:=Scale*MScale;
          END;
     GraphLength:=TRUNC(GraphLength*Scale);
     GraphHeight:=TRUNC(GraphHeight*Scale);
     Rows:=Setup.Rows; Cols:=Setup.Cols;
     Ps.Portrait:=Setup.Portrait;
     RealToString(Scale,3,Ps.Scale);
     
     OriginX:= (NonPrintable+ROUND(Border*Scale))-ROUND(1250*Scale);
     OriginY:= (NonPrintable+ROUND(Border*Scale))-ROUND(1000*Scale);
     SpacingX:=ROUND(Width-(GraphLength*Cols)) DIV (Cols+1); 
     SpacingY:=ROUND(Height-(GraphHeight*Rows)) DIV (Rows+1);
     OriginY:= OriginY+ROUND(((Rows-1)*GraphHeight)+(Rows*SpacingY)); 
     Spares:=Cnt MOD Cols;
     Offset:=ROUND( Width-((GraphLength*Spares)+(SpacingX*(Spares-1))) );
     Offset:=((Offset DIV 2)-SpacingX); 
   
     StartX:=OriginX+SpacingX;
     IF (Margin=TRUE) AND (Ps.Portrait = TRUE) 
     THEN StartX := StartX+LeftMargin;
     Graph:=1;
     FOR j:=1 to Rows
     DO BEGIN
             IF (Spares<>0) AND (j=Rows)
             THEN OriginX:=StartX+Offset
             ELSE OriginX:=StartX;
             FOR i:=1 to Cols
             DO BEGIN
                     Ps.Origin[Graph].X:=OriginX;Ps.Origin[Graph].Y:=OriginY;
                     OriginX:=ROUND(OriginX+GraphLength+SpacingX);
                     Graph:=Graph+1;
                END;
             OriginY:= ROUND(OriginY-GraphHeight-SpacingY);
         END;    
END;
 


{****************************************************************************}
{*                               Main Program                               *}
{****************************************************************************}

BEGIN argc:=ParamCount+1;    {*Sun->PC*}
      ParseCommandLine(Width,Height,FileCount,NameArray,Title,Margin,Keep);
      IF FileCount=1 THEN BEGIN OpOK:=FALSE; DisplayUsage 
                          END
                     ELSE OpenOutputFile(OutF,'page.eps',OpOK);
    
      IF OpOK AND (FileCount>1)
      THEN BEGIN 
                IF FileCount>(MaxFiles+1) THEN FileCount:=(MaxFiles+1);
                ExtendFileNames(FileCount,NameArray);
                FormatPage(PageSpec,FileCount-1,Width,Height,Scale,Title,Margin);
                InitPage(PageSpec,NameArray[1],OutF,Width,Height,Keep);
                IF Title<>'NULL'
                THEN TitlePage(PageSpec,Title,OutF,Width,Height,Margin);
                FOR FileNo:=2 TO FileCount
                DO BEGIN InitPic(FileNo-1,PageSpec,OutF);
                         Squirt(NameArray[FileNo],OutF,Scale);
                         ClosePic(OutF);
                   END;
                IF Keep = FALSE
                THEN ClosePage(OutF);
           END;
      Close(OutF);
END.
 
