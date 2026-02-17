{****************************************************************************}
{*                                                                          *}
{*                                                                          *}
{*            Ring Buffer procedures for program template iterator          *}
{*                                                                          *}
{*      Author: W. S. C. Gurney          Revised for Iterator: S Tobia      *}
{*      Solver Revision: 4.40            Last Revision:  1/9/94             *}
{*                                                                          *}
{*      Copyright 1986 - 90 :    Applied Physics Industrial Consultants     *}
{*                               Strathclyde University                     *}
{*                               GLASGOW G4 0NG, Scotland, U.K.             *}
{*                                                                          *}
{****************************************************************************}

 (* take note that the word ROW and COL are ambiguous Row in these procedures
    is the time slice and col is the array value of the history variable*)

CONST Max_RB_Len = 4000000; 
      RealSize   = 8;
      K=1024;
      SizeOfHvec = Sizeof(HVec);
      ElementsPerSeg= (64*K) DIV SizeOfHVec;

TYPE LongType = RECORD
     CASE Word OF
       0: (Ptr: ^HVec);
       1: (Offset: Word; Selector: Word);
     END;

     HIRec  = RECORD RB                          : THandle;
                     BufHead,BufLen              : INTEGER;
                     LastUpdateTime,MeshStep     : DOUBLE;
              END;


VAR HBInfo : HIRec;
    LastPosn: ARRAY[HsNo] OF INTEGER;
    QlastLow,QlastHigh: ARRAY[HsNo] OF DOUBLE;


PROCEDURE AHIncr; FAR; external 'KERNEL' Index 114;

PROCEDURE FindAddress(VAR Required:LongType;Offset:LongInt);

VAR Chunk:LongInt;

BEGIN Chunk:=0;
      WHILE Offset-ElementsPerSeg>=0
      DO BEGIN Offset:=Offset-ElementsPerSeg;
               Chunk:=Succ(Chunk);
         END;
      Required.Selector:=Required.Selector+(Ofs(AHIncr)*Chunk);
      Required.Offset:=Offset*SizeOfHVec;
END;


PROCEDURE RingBufWrite(H:HiRec;Row,Col:LongInt;Value:DOUBLE);

VAR RingBuf:LongType;

BEGIN RingBuf.Ptr:=GlobalLock(H.RB);
      FindAddress(RingBuf,Row);
      RingBuf.Ptr^[Col]:=Value;
      GlobalUnLock(H.RB);
END;

PROCEDURE RingBufWriteVec(H:HiRec;Row:LongInt;Vec:HVec);

VAR RingBuf:LongType;     

BEGIN RingBuf.Ptr:=GlobalLock(H.RB);
      FindAddress(RingBuf,Row);
      RingBuf.Ptr^:=Vec;
      GlobalUnLock(H.RB);
END;

PROCEDURE RingBufRead(H:HiRec;Row,Col:LongInt;VAR Value:DOUBLE);

VAR RingBuf:LongType;

BEGIN RingBuf.Ptr:=GlobalLock(H.RB);
      FindAddress(RingBuf,Row);
      Value:=RingBuf.Ptr^[Col];
      GlobalUnLock(H.RB);
END;

PROCEDURE RingBufReadVec(H:HiRec;Row:LongInt;VAR Vec:HVec);

VAR RingBuf:LongType;   

BEGIN RingBuf.Ptr:=GlobalLock(H.RB);
      FindAddress(RingBuf,Row);
      Vec:=RingBuf.Ptr^;
      GlobalUnLock(H.RB);
END;

PROCEDURE MakeRingBuffer ( ExpLen:LongInt; VAR H:HIRec );

VAR SpaceNeeded,SliceSize:LongInt;

BEGIN SliceSize:=RealSize*NoofHisVar;
      IF ExpLen > (MaxLongInt DIV SliceSize)
         THEN Writeln('can"t configure specified RingBuffer');
      SpaceNeeded:=(ExpLen+1)*SliceSize;  {Plus one because the arrays in original program
                                           start at  1}
      H.RB:=GlobalAlloc(GMem_Moveable OR GMem_ZeroInit,SpaceNeeded);
      IF H.RB=0
      THEN BEGIN Writeln(SpaceNeeded,' not enough memory for specified RingBuffer');
                 HALT;
           END;

      H.BufLen:=ExpLen;
END;






PROCEDURE InitPastTime;

VAR Vn:HsNo;

BEGIN FOR Vn:=1 TO NoofHisVar
      DO BEGIN LastPosn[Vn]:=HBInfo.BufLen DIV 2;
               RingBufRead(HBinfo,LastPosn[Vn],Vn,QlastHigh[Vn]);
               RingBufRead(HBinfo,LastPosn[Vn]-1,Vn,QlastLow[Vn]);
         END;
END;


PROCEDURE ConfirmBufSize( VAR Bl:INTEGER; YPos:INTEGER );

VAR Li:INTEGER;  WB:WinSetRec;

BEGIN SaveState(OpWin,WB);
      WITH OpWin DO BEGIN NullStart:=FALSE;  EraseOnExit:=TRUE; END;
      Li:=Bl;
      REPEAT GetInteger(OpWin,Li,7,'RING BUFFER:  Length = ',LmX,YPos);
             IF (Li<0) OR (Li>Max_RB_Len) OR (li<50) THEN Beep;
      UNTIL (Li>=0) AND (Li<=Max_RB_Len);
      Bl:=Li;
      RestoreState(OpWin,WB);
END;



PROCEDURE WriteHistory( VAR H:HIRec; VAR mo:MPAD; time:DOUBLE );

BEGIN WITH H
      DO IF BufLen>0
         THEN BEGIN IF BufHead=BufLen THEN BufHead:=1
                                      ELSE BufHead:=BufHead+1;
                    RingBufWriteVec(H,BufHead,mo.his);
                    LastUpdateTime:=time;
              END;
END;



PROCEDURE Init_RingBuffer (ExpLen:INTEGER; VAR H:HIRec; Ts,Dt:DOUBLE; C:CVEC);

VAR SliceNo,i,CoLines,YPos,Nx,SOInt:INTEGER;  t:DOUBLE; PS,Ns:STRING;
    NullHis,ThisSlice:HVEC;  Wb:WinSetRec;  NrmBgd:ColorID;

BEGIN SaveState(OpWin,Wb);
      PS:='RING BUFFER: initialising element --> ';
      Nx:=LmX+TextWidth(PS,OpWin);
      PS:=PS+'               ';
      WITH OpWin
      DO BEGIN NrmBgd:=OpWin.Bgd; MsgFillColor:=NrmBgd;
               BoxMessages:=FALSE; CenterMessages:=FALSE;
         END;
      CoLines:=1+(NoofCoeffs DIV 3);    IF CoLines>5 THEN CoLines:=5;
      YPos:=(Coeff_St_Ln+2)*NrmChrHt + CoLines*LineHt + LineHt; {Sun->PC}
      FOR i:=1 TO NoofHisVar DO NullHis[i]:=0.0;
      IF NOT RingBufferAllocated
         THEN BEGIN IF ExpLen>0 THEN ConfirmBufSize( ExpLen, YPos);
		    IF ExpLen>0 THEN MakeRingBuffer( ExpLen,H)
                                ELSE H.BufLen:=0;
                    RingBufferAllocated:=TRUE;
              END;
      IF H.BufLen > 0
      THEN BEGIN SOInt:=H.BufLen DIV 50;
                 DisplayMessage(OpWin,PS,LmX,YPos);
                 DisplayMessage(OpWin,'1',Nx,YPos);
                 FOR SliceNo:=1 TO H.BufLen
                 DO BEGIN IF (SliceNo MOD SOInt) =0
                             THEN BEGIN IntegerToString(SliceNo,Ns);
                                        DisplayMessage(OpWin,Ns,Nx,YPos);
                                  END;
                          IF SliceNo=H.BufLen
                             THEN t:=Ts - H.BufLen*Dt
                             ELSE t:=Ts+(SliceNo-H.BufLen)*Dt;
                          ThisSlice:=NullHis;
                          Get_History(ThisSlice,C,Trunc(t));
                          RingBufWriteVec(H,SliceNo,ThisSlice);
                    END;
                 H.BufHead:=H.BufLen-1;
		 H.LastUpdateTime:=Ts-Dt;
		 H.MeshStep:=Dt;
                 CalParams.MaxLag:=Dt*(H.BufLen-1);
                 EraseMessage(OpWin,PS,LmX,YPos);
	   END;
       IF HBInfo.BufLen>3 THEN InitPastTime;
       RestoreState(OpWin,Wb);
END;


{****************************************************************************}
{*                                                                          *}
{*           USER SERVICE FUNCTIONS DECLARED FORWARD IN ITERATOR            *}
{*                                                                          *}
{****************************************************************************}





FUNCTION PastValue;      {    (Vn: HSNO; PastTime: LONGINT ): DOUBLE     }

VAR lag,OldVal:DOUBLE;
    S         :STRING;
    Row       :LONGINT;
    

BEGIN IF HBInfo.BufLen=0
      THEN Abort('Cant use PastValue with no R/B')
      ELSE BEGIN IF PastTime<0 THEN Abort('PastValue has received a negative value for time');
                 lag:=HBInfo.LastUpdateTime-PastTime;
                 IF (lag<0.0) OR (lag>CalParams.MaxLag)
                 THEN BEGIN PastValue:=0.0;
                            IF lag<0.0 THEN S:='Negative lag in PastValue !'
                                       ELSE S:='Lag too big in PastValue ! ';
                            Abort(S);
                      END
                 ELSE WITH HBInfo DO
                      BEGIN Row:=PastTime MOD BufLen;
                            RingBufRead(HBInfo,Row,Vn,OldVal);
                            PastValue:=OldVal;
                      END;
           END;
END;


