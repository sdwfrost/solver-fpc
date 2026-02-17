
{******************************************************************************}
{*                                                                            *}
{*                                MxFiler.pas                                  *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{*                    Implementation of Module MxFiler                        *}
{*                                                                            *}
{*     Author:  WSC Gurney                            Last Update:27/8/92     *}
{*     Revised: DAJ Middleton                                                 *}
{*                                                                            *}
{******************************************************************************}



UNIT MxFiler;

INTERFACE
USES TurboP,WinCrt;


CONST NoEntry :DOUBLE = 1.1763452657E308;

(*DOUBLE Needed or complier assumes Extended*)


{******************************************************************************}
{*                                                                            *}
{*                                MxResult                                    *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{*    Gobal variable used as an error signal; After return from an MxFiler    *}
{*    routine, MxResult is set as follows:                                    *}
{*                                                                            *}
{*                  0     -  No error                                         *}
{*                  1     -  Null filename passed to NewMx                    *}
{*                  2     -  Can't create specified file                      *}
{*                  3     -  Can't open specified file                        *}
{*                  3     -  File created OK, but can't write to it           *}
{*                  4     -  File opened OK, but can't read from it           *}
{*                  5     -  Attempt to close an unopened file                *}
{*                  6     -  Can't update header record                       *}
{*                  10    -  Attempt to read from an unopened file            *}
{*                  11    -  Row or Column outside curent matrix limits       *}
{*                  12    -  Read from valid file failed                      *}
{*                  20    -  Attempt to write to an unopened file             *}
{*                  21    -  Row or column outside allowable matrix limits    *}
{*                  22    -  Write to a valid file failed                     *}
{*                                                                            *}
{******************************************************************************}

VAR MxResult:INTEGER ;






{******************************************************************************}
{*                                                                            *}
{*                        EXPORTED TYPE DEFINITIONS                           *}
{*                                                                            *}
{******************************************************************************}

TYPE MxRec    = RECORD CASE Boolean OF
                     TRUE : (Data:DOUBLE);
                     FALSE: (NoOfCols,NoOfRecs:LONGINT);
                END;
     MxFilid  = RECORD Handle   :FILE OF MxRec;
                       Name     :STRING;
                       NoOfCols :LONGINT;
                       NoOfRecs :LONGINT;
                       MaxRows  :LONGINT;
                END;





{******************************************************************************}
{*                                                                            *}
{*                         FILE HANDLING ROUTINES                             *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{* NewMX      - Make new MxFile "name" with "cols" columns, and connect it to *}
{*              mxfilid "Id". If "name" contains any U/C characters they are  *}
{*              forced to L/C. If "name" does not have a ".mx" extension it   *}
{*              is appended. "name" is returned in its modified form.         *}
{*              If "name" exists it is overwritten.  Once the physical file   *}
{*              contains some data it can be read as well as written.         *}
{*              The routine signals success by returning MxResult set to 0.   *}
{* OpenMX     - Modify string "name" as described for NewFile. Connect        *}
{*              mxfilid "Id" to physical file "name" and enable both reading  *}
{*              and writing. If file opened succesfully returns numbers of    *}
{*              rows and columns in it via variables "Rows" and "Cols".       *}
{*              Succesful connection is signaled by seting MxResult=0.        *}
{* CloseMX    - Update the header of the physical file currently connected to *}
{*              "Id" to reflect its current contents and then close it.       *}
{*                                                                            *}
{******************************************************************************}

PROCEDURE NewMX( VAR Id:MxFilid; VAR name:STRING;  Cols:LONGINT );
PROCEDURE CloseMX( VAR Id:MxFilid ); 
PROCEDURE OpenMX( VAR Id:MxFilid;  VAR name:STRING;  VAR Rows,Cols:LONGINT );


{******************************************************************************}
{*                                                                            *}
{*                     DATA READING AND WRITING ROUTINES                      *}
{*                                                                            *}
{******************************************************************************}
{*                                                                            *}
{* ReadElement  - Read the element in column "Col" of row "Row" of the MxFile *}
{*                currently attached to "Id". Return the value found in       *}
{*                variable "value".  Success is indicated by MxResult=0. If   *}
{*                a read fails "value" is returned set to NoEntry             *}
{* WriteElement - Write the value currently held in "value" into the MxFile   *}
{*                element at row "Row" and column "Col" of the file currently *}
{*                connected to mxfilid "Id".  Success indicated by MxResult=0 *}
{*                Now updates header at each write.                           *}
{******************************************************************************}

PROCEDURE ReadElement(VAR Id:MxFilid; Row,Col:LONGINT; VAR value:DOUBLE );
PROCEDURE WriteElement( VAR Id:MxFilid; Row,Col:LONGINT; value:DOUBLE );


{******************************************************************************}
{*                                                                            *}
{*                              IMPLEMENTATION                                *}
{*                                                                            *}
{******************************************************************************}
IMPLEMENTATION


CONST MxRecSize=8;  MaxMxRecs=268435455;



PROCEDURE NewMX;

VAR i,Junk:INTEGER; Header:MxRec;

BEGIN Header.NoOfCols:=Cols; Header.NoOfRecs:=1;
      IF length(name)=0
      THEN MxResult:=1
      ELSE BEGIN FOR i:=1 TO length(name) 
                 DO IF name[i] IN ['A'..'Z'] 
                    THEN name[i]:=CHR( ORD(name[i])+32);
                { IF index(name,'.mx')=0 THEN name:=name+'.mx';}
 (*NB   This is an alteration for the windows version if this is ported back to
        the Suns fft should be changed back*)

                 Assign(Id.Handle,Name);
                 IOErrorChecksOff; {$I-}
                 ReWrite(Id.Handle);                   
                 IF IOResult<>0
                 THEN MxResult:=2
                 ELSE BEGIN Write(Id.Handle,Header);
                            IF IOResult=0  (*err 105*)
                            THEN BEGIN Id.Name:=name;
                                       Id.NoOfCols:=Cols;
                                       Id.NoOfRecs:=1;
                                       Id.MaxRows:=MaxMxRecs DIV Cols;
                                       MxResult:=0;
                                 END
                            ELSE BEGIN Close(Id.Handle);
                                       Id.Name:='';
                                       Id.NoOfCols:=0; Id.NoOfRecs:=0;
                                       MxResult:=4;
                                 END;
                      END;
                     Junk:=IOResult;  
                 IOErrorChecksOn;  {$I+}
           END;
END;




PROCEDURE CloseMX;

VAR H:MxRec;  

BEGIN IOErrorChecksOff; {$I-}
      IF IOResult<>0
      THEN MxResult:=6
      ELSE BEGIN Seek(Id.Handle,0);
                 MxResult:=IOResult;
                 IF MxResult<>0
                 THEN MxResult:=7   (*what is 7*)
                 ELSE BEGIN H.NoOfCols:=Id.NoOfCols;
                            H.NoOfRecs:=Id.NoOfRecs;
                            Write(Id.Handle,H);
                            MxResult:=IOResult;
                            IF MxResult<>0 THEN MxResult:=6;
                            Close(Id.Handle);
                            Id.Name:='';
                            Id.NoOfRecs:=0;   Id.NoOfCols:=0;
                      END;
           END;
      IOErrorChecksOn;  {$I+}
END; 


PROCEDURE OpenMX;

VAR i:INTEGER;  Header:MxRec;

BEGIN   IOErrorChecksOff;  {$I-}
        IF length(name)=0
        THEN BEGIN MxResult:=1; Rows:=0; Cols:=0;
             END
        ELSE BEGIN FOR i:=1 TO length(name) 
                     DO IF name[i] IN ['A'..'Z'] 
                          THEN name[i]:=CHR( ORD(name[i])+32);
                   IF index(name,'.mx')=0 THEN name:=name+'.mx';
                   Assign(Id.Handle,Name); 
                   ReSet(Id.Handle);                   
                   IF IOResult<>0
                   THEN BEGIN MxResult:=3;  Rows:=0; Cols:=0;
                        END
                   ELSE BEGIN Read(Id.Handle,Header);
                              IF IOResult=0
                              THEN BEGIN Cols:=Header.NoOfCols;
                                         WITH Header
                                         DO IF NoOfRecs=1
                                            THEN Rows:=0
                                            ELSE Rows:=NoOfRecs DIV NoOfCols;
                                          Id.Name:=name;
                                          Id.NoOfCols:=Header.NoOfCols;
                                          Id.NoOfRecs:=Header.NoOfRecs;
                                          Id.MaxRows:=MaxMxRecs DIV Cols;
                                          MxResult:=0;
                                   END
                              ELSE BEGIN close(Id.Handle);
                                         {Id.Handle:=NIL;}  Id.Name:='';
                                         Id.NoOfCols:=0;  Id.NoOfRecs:=0;
                                         Rows:=0;         Cols:=0;
                                         MxResult:=4;
                                   END;
                        END;
              END;
     IOErrorChecksOn;  {$I+}
END;








PROCEDURE ExtendFile( VAR Id:MxFilid; ExtraEls:LONGINT; VAR OK:BOOLEAN );

VAR i,Offset:LONGINT;  D:MxRec;

BEGIN IOErrorChecksOff;  {$I-}
      Offset:=Id.NoOfRecs*MxRecSize;  D.Data:=NoEntry;
      seek(Id.Handle,Offset);   OK:=(IOResult=0); 
      IF OK THEN FOR i:=1 TO ExtraEls
                 DO BEGIN Write(Id.Handle,D);    
                          OK:=OK AND (IOResult=0);
                          IF OK THEN Id.NoOfRecs:=Id.NoOfRecs+1;
                    END;
     IOErrorChecksOn;  {$I+}
END;




PROCEDURE ReadElement;

VAR RecNo,Offset:LONGINT;  D:MxRec;

BEGIN IOErrorChecksOff;  {$I-}
      IF IOResult<>0
      THEN BEGIN value:=NoEntry; MxResult:=10;
           END
      ELSE IF (Row<1) OR (Col<1) OR (Col>Id.NoOfCols) OR (Row>Id.MaxRows)
           THEN BEGIN value:=NoEntry; MxResult:=11;
                END
           ELSE BEGIN RecNo:=Col+(Row-1)*Id.NoOfCols;
                      IF RecNo>(Id.NoOfRecs-1)
                      THEN BEGIN value:=NoEntry; MxResult:=11;
                           END
                      ELSE BEGIN Offset:=RecNo*MxRecSize;
                                 Seek(Id.Handle,Offset);
                                 IF IOResult=0
                                 THEN Read(Id.Handle,D);
                                 IF IOResult=0
                                 THEN BEGIN
                                         value:=D.Data;
{site of 6/8/92 modification by dajm}    if isnan(value)=1 then value:=NoEntry;
{site of 27/8/92 modification by dajm}   if isinf(value)=1 then value:=NoEntry;
                                         MxResult:=0;
                                       END
                                  ELSE BEGIN value:=NoEntry;MxResult:=12;END;
                           END;
                END;
      IOErrorChecksOn;  {$I+}
END;
















PROCEDURE WriteElement;

VAR RecNo,Offset:LONGINT; D:MxRec; OK:BOOLEAN;

BEGIN IOErrorChecksOff;  {$I-}
      IF IOResult<>0
      THEN MxResult:=20
      ELSE IF (Row<1) OR (Col<1) OR (Col>Id.NoOfCols) OR (Row>Id.MaxRows)
           THEN MxResult:=21
           ELSE BEGIN RecNo:=Col+(Row-1)*Id.NoOfCols;
                      IF RecNo>Id.NoOfRecs
                        THEN ExtendFile(Id,RecNo-Id.NoOfRecs,OK)
                        ELSE OK:=TRUE;
                      IF OK
                      THEN 
                      BEGIN if isnan(value)=1 then value:=NoEntry;
                            {site of 6/8/92 modification by dajm} 
                            if isinf(value)=1 then value:=NoEntry;
                            {site of 27/8/92 modification by dajm}
                            D.Data:=value;
                            Offset:=RecNo*MxRecSize;
                            Seek(Id.Handle,Offset); 
                            IF IOResult<>0
                            THEN MxResult:=22 
                            ELSE 
                            BEGIN Write(Id.Handle,D);
                                  IF IOResult=0 
                                  THEN BEGIN
                                        MxResult:=0 ;
                                        IF RecNo=Id.NoOfRecs
                                           THEN Id.NoOfRecs:=RecNo+1;
                                        Seek(Id.Handle,0);
                                        IF IOResult<>0
                                        THEN MxResult:=7
                                        ELSE BEGIN
   {Header updating procedure form}            D.NoOfCols:=Id.NoOfCols;
   {CloseMX inserted 6/8/92 by dajm}           D.NoOfRecs:=Id.NoOfRecs;
                                               Write(Id.Handle,D);
                                               IF IOResult=0 THEN MxResult:=0
                                                      ELSE MxResult:=6;
                                              END;
                                       END
                                  ELSE MxResult:=22;
                            END;   
                      END
                      ELSE MxResult:=22;                            
                END;
      IOErrorChecksOn;  {$I+}
END;


END.
