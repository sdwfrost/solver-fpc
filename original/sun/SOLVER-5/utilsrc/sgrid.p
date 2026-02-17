{*****************************************************************************}
{*									     *}
{*									     *}
{*				sgrid					     *}
{*									     *}
{*	Grids an MxFile of data points onto a chosen grid taking into	     *}
{*			account coastlines				     *}
{*									     *}
{*	Authors: WSC Gurney & H Dobby		Last Revision: 25/10/95	     *}
{*									     *}
{*****************************************************************************}
program sgrid(input,output);

{*****************************************************************************}
{*                                DEPENDENCIES                               *}
{*****************************************************************************}

#include "MxFiler.def"


{*****************************************************************************}
{*                    GLOBAL CONSTANTS AND TYPE DECLARATIONS                 *}
{*****************************************************************************}

CONST MaxPointLength = 10000;  
      MaxVerts       = 1000;   
      MaxDP	     = 10000; 
      MaxNoC	     = 50;
      NoDataFlag     = -999999999e9;
      pi	     = 3.141592653589793;
      
TYPE  angsize      = DOUBLE;
      Vector	   = ARRAY[1..100000] OF DOUBLE;
      point        = RECORD x,y:DOUBLE END;
      intpoint     = RECORD m,n:INTEGER END;
      datapnt      = RECORD value:DOUBLE; posn:point END;
      seg          = RECORD p1,p2:point END;
      corec        = RECORD NoP:INTEGER; V:ARRAY[1..MaxVerts] OF point END;
      dlist        = RECORD NoDP:INTEGER; DV:ARRAY[1..MaxDP] OF datapnt END;
      coastlist    = RECORD NoC:INTEGER; DC:ARRAY[1..MaxNoC] OF corec END;
      NameArray	   = ARRAY[1..MaxNoC] OF STRING;
      TransInfoRec = RECORD CoastfileName	:NameArray;
			    Coastfilecount	:INTEGER;
			    BottomLeft,TopRight	:point;
			    RefPoint,Increment	:point;
			    NumberIncs		:intpoint;
			    DataFileName	:STRING;
			    OutfileName		:STRING;
			    Incsknown		:BOOLEAN;
			    Namedoutput		:BOOLEAN;
			    DistancePower	:INTEGER;
			    CutOffDistance	:DOUBLE;
		     END; 




{*****************************************************************************}
{*                            GLOBAL VARIABLES                               *}
{*****************************************************************************}
VAR TransInfo	:TransInfoRec;
    OSRef	:point;

{****************************************************************************}
{*                            PROCEDURES AND FUNCTIONS                      *}
{****************************************************************************}


		{*******************************************}
		{*	      DISPLAY PROCEDURES	   *}
		{*******************************************}


PROCEDURE WriteHeader;

BEGIN WriteLn; WriteLn; 
      WriteLn('******************* sgrid  Rev 1.00  **********************');
      WriteLn;
END;



PROCEDURE WriteFooter;

BEGIN WriteLn;
      WriteLn('*********************************************************');
      WriteLn;
END;



PROCEDURE DisplayUseage;

BEGIN WriteLn('Useage  : sgrid [switches] <name> ');
      WriteLn;
      WriteLn('Function: <name>.mx --- sgrid    ----> <name1>.grid.mx');
      WriteLn('{grids a set of data points <name>.mx onto a specified mesh with optionally specified excluded areas using an inverse distance algorithm - output in <name1>.grid.mx}');
      WriteLn;
      WriteLn('Switches: -b <x:y>                 --> Bottom left gridpoint {Default 0:0}');
      WriteLn('          -t <x1:y1>               --> Top right gridpoint   {Default 1:1}');
      WriteLn('          -r <x2:y2>               --> Ref. pt. outside excluded areas');
      WriteLn('                                       {Default -100:-100}');
      WriteLn('          -s <xi:yi>               --> Grid mesh size       {Default 0.1:0.1}');
      WriteLn('          -n <m,n>                 --> No. of increments    {Default 10:10}');
      WriteLn('          -p <N>                   --> Integer power to which 1/distance is'); 
      WriteLn('                                       raised {Default 1}');
      WriteLn('          -d <R>                   --> Cut off radius {Default 0.25}');
      WriteLn('          -c <name2> <name3> ..    --> Names of excluded area MxFiles');
      WriteLn('          -o <name1>               --> Output filename {Default <name>.grid.mx}');
      WriteLn;
END;



		{*****************************************}
		{*	INITIALISING PROCEDURES	         *}
		{*****************************************}



PROCEDURE InitTransInfo( VAR I:TransInfoRec );

BEGIN I.BottomLeft.x:=0.0;        I.BottomLeft.y:=0;
      I.TopRight.x:=1;            I.TopRight.y:=1;
      I.RefPoint.x:=-100;         I.RefPoint.y:=-100;
      I.Increment.x:=0.1;         I.Increment.y:=0.1;  
      I.NumberIncs.m:=10;   	  I.NumberIncs.n:=10;
      I.Namedoutput:=FALSE;       I.Coastfilecount:=0;
      I.Incsknown:=FALSE;	  I.DistancePower:=1;
      I.CutOffDistance:=0.25;
END;





PROCEDURE SplitArg( VAR XArg:STRING; VAR YArg,CurArg:STRING);

VAR i,marker,Len:INTEGER;

BEGIN	Len:=length(CurArg); 	
	marker:=MaxPointLength;
	FOR i:=1 TO Len DO
		IF CurArg[i]=':' THEN marker:=i;
	IF (marker<MaxPointLength) 
	THEN BEGIN XArg:=CurArg;
		   YArg:=CurArg;
		   Delete(XArg,marker,Len-marker+1);
		   Delete(YArg,1,marker);
	     END
	ELSE BEGIN XArg:=CurArg;
		   YArg:=CurArg;
	     END;
END;
	


PROCEDURE ParsePoint( VAR P:point; VAR CurArg:STRING; VAR NxtArg:INTEGER );

VAR Ep1,Ep2:INTEGER; TemVal1,TemVal2:DOUBLE; TS,xarg,yarg:STRING; 
	OK1,OK2:BOOLEAN;

BEGIN  IF length(CurArg)>0
       THEN BEGIN SplitArg(xarg,yarg,CurArg);
	     	  DblVAL(xarg,TemVal1,Ep1);
		  DblVAL(yarg,TemVal2,Ep2);
		  OK1:=(Ep1=0);
		  OK2:=(Ep2=0);
		  IF OK1 AND OK2 
		  THEN BEGIN P.x:=TemVal1;
			     P.y:=TemVal2;
		       END;
            END
       ELSE IF NxtArg<(argc-1)
            THEN BEGIN argv(NxtArg+1,TS);
                       Trim(TS);
		       SplitArg(xarg,yarg,TS);
	     	       DblVAL(xarg,TemVal1,Ep1);
		       DblVAL(yarg,TemVal2,Ep2);
		       OK1:=(Ep1=0);
		       OK2:=(Ep2=0);
		       IF OK1 AND OK2 
		       THEN BEGIN P.x:=TemVal1;
				  P.y:=TemVal2;
				  NxtArg:=NxtArg+1; 
			    END;
                 END;
END;


PROCEDURE ParseIncs( VAR IP:intpoint; VAR B:BOOLEAN; VAR CurArg:STRING; 
			VAR NxtArg:INTEGER );

VAR Ep1,Ep2:INTEGER; TemVal1,TemVal2:INTEGER; TS,xarg,yarg:STRING;

BEGIN  IF length(CurArg)>0
       THEN BEGIN SplitArg(xarg,yarg,CurArg);
	     	  IntVAL(xarg,TemVal1,Ep1);
		  IntVAL(yarg,TemVal2,Ep2);
		  IF ((Ep1=0) AND (Ep2=0)) 
		  THEN BEGIN B:=TRUE;
			     IP.m:=TemVal1;
			     IP.n:=TemVal2;
		       END;
            END
       ELSE IF NxtArg<(argc-1)
            THEN BEGIN argv(NxtArg+1,TS);
                       Trim(TS);
		       SplitArg(xarg,yarg,TS);
	     	       IntVAL(xarg,TemVal1,Ep1);
		       IntVAL(yarg,TemVal2,Ep2);
                       IF ((Ep1=0) AND (Ep2=0)) 
		       THEN BEGIN B:=TRUE;
			          IP.m:=TemVal1;
				  IP.n:=TemVal2;
				  NxtArg:=NxtArg+1 
			    END;
                 END;
END;


PROCEDURE ParseInt( VAR I:INTEGER; VAR CurArg:STRING; VAR NxtArg:INTEGER );

VAR	TempVal:INTEGER; Ep:INTEGER; TS:STRING;

BEGIN	IF length(CurArg)>0
	THEN BEGIN IntVAL(CurArg,TempVal,Ep);
		   IF (Ep=0) THEN I:=TempVal;
	     END
	ELSE IF NxtArg<(argc-1)
	     THEN BEGIN argv(NxtArg+1,TS);
			Trim(TS);
			IntVAL(TS,TempVal,Ep);
			IF (Ep=0) 
			THEN BEGIN I:=TempVal;
				   NxtArg:=NxtArg+1;
			     END;
		  END;
END;


PROCEDURE ParseReal( VAR R:DOUBLE; VAR CurArg:STRING;
		VAR NxtArg:INTEGER );

VAR	TempVal:DOUBLE; TS:STRING; Ep:INTEGER;

BEGIN	IF length(CurArg)>0
	THEN BEGIN DblVAL(CurArg,TempVal,Ep);
		   IF Ep=0 THEN R:=TempVal;
	     END
	ELSE IF NxtArg<(argc-1)
	     THEN BEGIN argv(NxtArg+1,TS);
			Trim(TS);
			DblVAL(TS,TempVal,Ep);
			IF Ep=0 
			THEN BEGIN R:=TempVal;
				   NxtArg:=NxtArg+1;
			     END;
		  END;
END;

	

PROCEDURE ParseCoast( VAR N:INTEGER; VAR CoastArg:NameArray; VAR CurArg:STRING;
		VAR NxtArg:INTEGER );

VAR TS:STRING;

BEGIN	IF length(CurArg)>0 
	THEN BEGIN N:=1;
		   CoastArg[1]:=CurArg;
	     END
	ELSE IF NxtArg<(argc-1)
	     THEN BEGIN argv(NxtArg+1,TS);
		        Trim(TS);
			N:=1;
			CoastArg[1]:=TS;
			NxtArg:=NxtArg+1;
		  END;
	argv(NxtArg+1,TS);
	WHILE ((NxtArg<(argc-2)) AND (NOT(TS[1]='-'))) DO
		BEGIN Trim(TS);
		      N:=N+1;
		      CoastArg[N]:=TS;
		      NxtArg:=NxtArg+1;
		      argv(NxtArg+1,TS);
		END;
END;



PROCEDURE ParseName( VAR Cond:BOOLEAN; VAR Name,CurArg:STRING; 
			VAR NxtArg:INTEGER );

VAR TS:STRING;

BEGIN	argv(NxtArg+1,TS);
	IF length(CurArg)>0
	THEN BEGIN Cond:=TRUE;
		   Name:=CurArg;
	     END
	ELSE IF (NxtArg<(argc-2)) AND (NOT(TS[1]='-'))
	     THEN BEGIN Trim(TS);
			Cond:=TRUE;
			Name:=TS;
			NxtArg:=NxtArg+1;
		  END;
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
                           'b','B': ParsePoint(I.BottomLeft,temp,an);
                           't','T': ParsePoint(I.TopRight,temp,an);
                           'r','R': ParsePoint(I.RefPoint,temp,an);
                           's','S': ParsePoint(I.Increment,temp,an);  
                           'n','N': ParseIncs(I.NumberIncs,I.Incsknown,temp,an);
			   'p','P': ParseInt(I.DistancePower,temp,an);
			   'd','D': ParseReal(I.CutOffDistance,temp,an);
                           'c','C': ParseCoast(I.Coastfilecount,I.CoastfileName,
			    temp,an);
			   'o','O': ParseName(I.Namedoutput,I.OutfileName,
			    temp,an);
                            otherwise BEGIN END; 
                          END;
                    END
              ELSE WITH I
                   DO  DataFileName:=temp;
              an:=an+1;
         END;
 END;





PROCEDURE GetData (VAR Ti:TransInfoRec; VAR D:dlist; VAR C:coastlist; 
			VAR OK:BOOLEAN);

VAR OK1,OK2:BOOLEAN; FileRows,FileCols,i,Row,NoofPts,NoofCoasts:INTEGER;
    InFile:MxFilid; TempX,TempY,TempVal:DOUBLE;

BEGIN 
      IF Ti.Coastfilecount>0
      THEN BEGIN 
		NoofCoasts:=0;
		FOR i:=1 to Ti.Coastfilecount DO
		 BEGIN 
		    	OpenMX(InFile,Ti.CoastfileName[i],FileRows,FileCols);
			OK1:=(MxResult=0) AND (FileCols>=2);
		    	NoofPts:=0;
			IF OK1 THEN 
		    	BEGIN    
			    FOR Row:=1 TO FileRows DO
		    	    BEGIN 
		      	     	ReadElement(InFile,Row,1,TempX);
			     	ReadElement(InFile,Row,2,TempY);
			     	IF (TempX<>NoEntry) AND (TempY<>NoEntry) THEN
			     	BEGIN
					NoofPts:=NoofPts+1;
					C.DC[i].V[NoofPts].x:=TempX;
					C.DC[i].V[NoofPts].y:=TempY;
			     	END;
			    END;
			    C.DC[i].NoP:=NoofPts;
			    NoofCoasts:=NoofCoasts+1;
		       END
		       ELSE BEGIN IF MxResult=0
				   THEN BEGIN Write('Not enough columns ');
					      CloseMX(InFile);
					END
				   ELSE Write('Cant open ');
				  WriteLn(Ti.CoastfileName[i]);
			    END;
		END;
	        C.NoC:=NoofCoasts;
	   END
	ELSE BEGIN
		C.NoC:=0;
		OK1:=TRUE;
	     END;
	OpenMX(InFile,Ti.DataFileName,FileRows,FileCols);
	OK2:=(MxResult=0) AND (FileCols>=3);
	NoofPts:=0;
	IF OK2 THEN 
	BEGIN    
	     FOR Row:=1 TO FileRows DO
	     BEGIN 
		ReadElement(InFile,Row,1,TempX);
		ReadElement(InFile,Row,2,TempY);
		ReadElement(InFile,Row,3,TempVal);
		IF (TempX<>NoEntry) AND (TempY<>NoEntry) AND (TempVal<>NoEntry)
		THEN BEGIN
			NoofPts:=NoofPts+1;
			D.DV[NoofPts].posn.x:=TempX;
			D.DV[NoofPts].posn.y:=TempY;
			D.DV[NoofPts].value:=TempVal;
		     END;
	     END;
	     D.NoDP:=NoofPts;
	END
	ELSE BEGIN IF MxResult=0
		       THEN BEGIN Write('Not enough columns ');
				  CloseMX(InFile);
			    END
		       ELSE Write('Cant open ');
		   WriteLn(Ti.DataFileName);
	     END;
	OK:=OK1 AND OK2;
END;	


		{********************************************}
		{*      GRIDDING FUNCTIONS & PROCEDURES     *}
		{********************************************}


function angle( CosA,SinA:DOUBLE):angsize;
var TanA,RawArc:DOUBLE;
begin if CosA<>0.0
      then begin TanA:=SinA/CosA;
                 RawArc:=arctan(TanA)*360.0/2/pi;
                 if CosA<0.0
                    then angle:=RawArc+180.0
                    else if SinA>=0
                            then angle:=RawArc
                            else angle:=RawArc+360.0;
           end
      else if SinA>0.0 then angle:=90.0 else angle:=270.0;
end;



function distance(here,there:point):DOUBLE;
var xd,yd:DOUBLE;
begin xd:=there.x-here.x;  yd:=there.y-here.y;
      distance:=sqrt(xd*xd+yd*yd);
end;



function CourseFromTo(here,there:point):angsize;
var seglen,CosTheta,SinTheta:DOUBLE;
begin seglen:=distance(here,there);
      if seglen=0.0
         then CourseFromTo:=999
         else begin CosTheta:=(there.x-here.x)/seglen;
                    SinTheta:=(there.y-here.y)/seglen;
                    CourseFromTo:=angle(CosTheta,SinTheta);
              end;
end;




function ray_hits_seg( orig:point; dir:angsize; s:seg):boolean;
var cs1,cs2,big,small:double;  open:boolean;
begin cs1:=CourseFromTo(orig,s.p1);  cs2:=CourseFromTo(orig,s.p2);

      if cs1>cs2 then begin big:=cs1; small:=cs2 end
                 else begin big:=cs2; small:=cs1 end;

      if   ((big+small)>900)    {p1 or p2 coincide with p}
        or (big-small=180)      {so p lies on segment between p1 and p2}
      then open:=TRUE
      else if (big-small)<180
           then open:=(dir<=small) or (dir>big)
           else open:=(dir>small) and (dir<=big);
      ray_hits_seg:= NOT open;
end;



{***************************************************************}
{*  function range calculates the distance from orig along the *}
{*  direction defined by dir to the intersection with segment  *}
{*  s. NB !!!!! it is ASSUMED that the line cuts the segment.  *}
{***************************************************************}
function range( orig:point;  dir:angsize; s:seg ):double;
var SegOrient,x1,x2,y1,y2,Gr,IGr,Gs,IGs,Xs,Ys,crd,srd,rd:double;
    RayHoriz,SegHoriz:boolean;
begin SegOrient:=CourseFromTo(s.p1,s.p2);
      SegHoriz:=    (SegOrient<45) or (SegOrient>315)
                or ( (225>SegOrient) and (SegOrient>135));
      RayHoriz:=    (dir<45) or (dir>315)
                or ( (225>dir) and (dir>135));
      x1:=s.p1.x-orig.x;     x2:=s.p2.x-orig.x;
      y1:=s.p1.y-orig.y;     y2:=s.p2.y-orig.y;
      rd:=2*pi*dir/360.0;   crd:=cos(rd);        srd:=sin(rd);

      if SegHoriz
      then begin Gs:=(y2-y1)/(x2-x1);
                 if RayHoriz
                 then begin Gr:=srd/crd;
                            Xs:=(y1-Gs*x1)/(Gr-Gs);
                            Ys:=Gr*Xs;
                      end
                 else begin IGr:=crd/srd;
                            Ys:=(y1-Gs*x1)/(1-IGr*Gs);
                            Xs:=IGr*Ys;
                      end;
           end
      else begin IGs:=(x2-x1)/(y2-y1);
                 if RayHoriz
                 then begin Gr:=srd/crd;
                            Xs:=(x1-IGs*y1)/(1-IGs*Gr);
                            Ys:=Gr*Xs;
                      end
                 else begin IGr:=crd/srd;
                            Ys:=(x1-IGs*y1)/(IGr-IGs);
                            Xs:=IGr*Ys;
                      end;
           end;
      range:=sqrt(Xs*Xs+Ys*Ys);
end;





function inside(p:point; var c:corec):BOOLEAN;
var dir:angsize; s:seg; i,NoX:INTEGER;
begin NoX:=0;
      dir:=CourseFromTo(p,OSRef);
      for i:=1 to c.NoP
      do begin s.p1:=c.V[i];
               if i=1 then s.p2:=c.V[c.NoP] else s.p2:=c.V[i-1];
               if ray_hits_seg(p,dir,s) then NoX:=NoX+1;
         end;
      inside:=( (NoX mod 2)=1 );
end;





function view_obscured(p,q:point; s:seg):boolean;
var RayDir:angsize;
begin RayDir:=CourseFromTo(p,q);
      if ray_hits_seg(p,RayDir,s)
      then view_obscured:= range(p,RayDir,s)<distance(p,q)
      else view_obscured:=FALSE;
end;





function in_view(p,q:point; c:corec):boolean;
var i:integer; s:seg; obscured:boolean;
begin obscured:=FALSE;
      for i:=1 to c.NoP
      do begin s.p1:=c.V[i];
               if i=1 then s.p2:=c.V[c.NoP] else s.p2:=c.V[i-1];
               obscured:=obscured or view_obscured(p,q,s);
         end;
      in_view:= NOT obscured;
end;



procedure GetInfPts( wp:point; var Work,Data:dlist; cutoff:double;
                                                       var Coasts:coastlist);
var i,j:integer; curPOS:point; curVAL:double; visible:boolean;

begin Work.NoDP:=0;
      for i:=1 to Data.NoDP
      do begin curPOS:=Data.DV[i].posn;
               curVAL:=Data.DV[i].value;
               if distance(wp,curPOS)<cutoff then 
		  begin 
			visible:=TRUE;
			for j:=1 to Coasts.NoC do
			   visible:=visible and in_view(wp,curPOS,Coasts.DC[j]);
		       	if visible
                       	then begin Work.NoDP:=Work.NoDP+1;
                                  Work.DV[Work.NoDP].posn:=curPOS;
                                  Work.DV[Work.NoDP].value:=curVAL;
                              end;
		  end;
         end;
end;



function InferValue(wp:point; var d:dlist; var coasts:coastlist; lim:double;
			power:integer):double;

var W:dlist; i,j:integer; curPOS:point;
    curVAL,curWT,valsum,normsum:double;
    range,temprange:array[1..MaxDP] of double;
    InsideCoast,CoIncidence:BOOLEAN;

begin GetInfPts(wp, W,d, lim, coasts);
      CoIncidence:=FALSE;
      InsideCoast:=FALSE;
      for i:=1 to coasts.NoC do
	   InsideCoast:=InsideCoast or inside(wp,coasts.DC[i]);
      normsum:=0.0;
      if NOT InsideCoast
      then for i:=1 to W.NoDP
           do begin curPOS:=W.DV[i].posn;
                    temprange[i]:=distance(wp,curPOS);
		    range[i]:=1;
		    for j:=1 to power do
			range[i]:=range[i]*temprange[i];
                    if temprange[i]=0.0 then CoIncidence:=TRUE
                                    else normsum:=normsum+1/range[i]
              end;
      if InsideCoast or (W.NoDP=0)
      then valsum:=NoDataFlag
      else if CoIncidence
           then begin for i:=1 to W.NoDP
                      do if range[i]=0.0 then valsum:=W.DV[i].value;
           end
           else begin valsum:=0.0;
                      for i:=1 to W.NoDP
                      do begin curVAL:=W.DV[i].value;
                               curWT:=1/(range[i]*normsum);
                               valsum:=valsum+curVAL*curWT;
                         end;
                 end;

      InferValue:=valsum;
end;


PROCEDURE GRIDDER( VAR Ti:TransInfoRec; Dat:dlist; Co:coastlist;
		VAR Vec:Vector);

VAR i,j,Noofgridpts:INTEGER; infval:DOUBLE; p:point;

BEGIN 
      
      Noofgridpts:=0;
      WITH Ti DO
      BEGIN
      	FOR j:=0 TO NumberIncs.n DO
      	BEGIN FOR i:=0 TO NumberIncs.m DO
	    BEGIN Noofgridpts:=Noofgridpts+1;
	   	  p.x:=BottomLeft.x+i*Increment.x;
		  p.y:=BottomLeft.y+j*Increment.y;
		  infval:=InferValue(p,Dat,Co,CutOffDistance,DistancePower);
		  IF infval=NoDataFlag THEN Vec[Noofgridpts]:=NoEntry
		 	ELSE Vec[Noofgridpts]:=infval;
	    END;
	END;
      END;
END;




PROCEDURE OutPutMx( VAR Ti:TransInfoRec; VAR answer:Vector);

VAR OutFile:MxFilid; OutName:STRING; ExPos,Row,Col,Noofgridpts:INTEGER; 

BEGIN WITH Ti DO
	IF Namedoutput=TRUE THEN OutName:=OutfileName
		ELSE OutName:=DataFileName;
      ExPos:=index(OutName,'.mx');
      IF ExPos>0 THEN Delete(OutName,ExPos,3);
      OutName:=OutName+'.grid';
      Noofgridpts:=0;
      NewMX(OutFile,OutName,Ti.NumberIncs.n+1);
      IF MxResult<>0
      THEN WriteLn('O/P failed - cant create ',OutName)
      ELSE BEGIN FOR Col:=1 TO Ti.NumberIncs.n+1 DO
		BEGIN FOR Row:=1 TO Ti.NumberIncs.m+1 DO
			BEGIN Noofgridpts:=Noofgridpts+1;
			      WriteElement(OutFile,Row,Col,answer[Noofgridpts]);
			END;
		END;
	   	CloseMX(OutFile);
		Write('  Gridded Data -----> ');
		WriteLn(OutName);
	   END;
END;


PROCEDURE GRID( VAR Ti:TransInfoRec );

VAR Data:dlist; Coasts:coastlist; Results:Vector; OSRef:point; OK:BOOLEAN;

BEGIN WITH Ti DO
	BEGIN GetData(Ti,Data,Coasts,OK);
	      IF OK THEN
	      BEGIN IF Incsknown=FALSE THEN
		    BEGIN NumberIncs.m:=trunc((TopRight.x-BottomLeft.x)/
			  (Increment.x));
			  NumberIncs.n:=trunc((TopRight.y-BottomLeft.y)/
			  (Increment.y));
		    END
		    ELSE BEGIN
			    Increment.x:=(TopRight.x-BottomLeft.x)/NumberIncs.m;
			    Increment.y:=(TopRight.y-BottomLeft.y)/NumberIncs.n;
			 END;
	      	    OSRef.x:=RefPoint.x;
	            OSRef.y:=RefPoint.y;
    	            GRIDDER(Ti,Data,Coasts,Results);
	            OutPutMx(Ti,Results);
	      END;
	END;
END;   
      

{*****************************************************************************}
{*				Main Program				     *}
{*****************************************************************************}

BEGIN	WriteHeader;
	IF argc<2
	THEN DisplayUseage
	ELSE BEGIN InitTransInfo(TransInfo);
		   ParseCommandLine(TransInfo);
		   GRID(TransInfo);
       	     END;
	WriteFooter;
END.
		   
