{***************************************************************************}
{*                                                                         *}
{*                                DRIVLIB.PAS                              *}
{*                                                                         *}
{***************************************************************************}
{*                                                                         *}
{*    Library of procedures/functions for Solver Suite Windows Drivers     *}
{*                                                                         *}
{*  Author: Stephen Tobia                           Last Update:05/01/96   *}
{*                                                                         *}
{***************************************************************************}

                                  
UNIT DrivLib;

INTERFACE

USES WinTypes, WinProcs,strings,WinCrt,WinDos,LZExpand,MxFiler;

TYPE TParam = ARRAY [0..100] OF STRING;

{***************************************************************************}
{*                  CONSTANT & VARIABLE DEFINITIONS                        *}
{***************************************************************************}


CONST
  PathBox =100;
  EdWnd   =101;
  OkBtn   =102;
  QuitBtn =103;
  ReRunBtn=104;
  FileBox =105;
  DirBox  =106;
  EditBtn =107;
  NewBtn  =108;

  MenNew       =115;
  MenEdit      =116;
  MenExit      =117;
  NewEditWnd   =118;
  NewOKBtn     =119;
  NewCancelBtn =120;
  NewCheck     =121;

  BufferSize = 69;
  All:PCHAR  = '*.*';
  NotePadExitID = 28;
  MaxNotePads = 20;

VAR
   HDlg,HEdWnd,HOkBtn,HFileBox,HDirBox,HPathBox,HNotePad:HWnd;
   PFName,PFilter,POutPutDir,PHardDisk:PChar;
   NewPath,Filter,Ext,Path,OutPutDir,HardDisk,InstallPath:STRING;
   NosOfDrives,NoofNotePads,Hands:INTEGER;
   FileExists,Cross:BOOLEAN;
   TaskName,NotePadFile : ARRAY[0..24] OF Char;
   NPads:ARRAY[1..MaxNotePads] OF STRING;
   OldHandles:ARRAY[1..50] OF HWnd;

{***************************************************************************}
{*                                                                         *}
{*                       DIALOG CONTROL ROUTINES                           *}
{*                                                                         *}
{***************************************************************************}
FUNCTION GetMxMetrics(MXName:STRING;VAR NosRows,NosCols:INTEGER):BOOLEAN;
PROCEDURE CopyFile(Source,Dest:String);
FUNCTION BinaryCopyFile(Source,Dest:String):BOOLEAN;
FUNCTION DoesFileExist(FileName:String): BOOLEAN;
FUNCTION FileNotEmpty(FileName:String): BOOLEAN;
FUNCTION IsValid(FileName:STRING): BOOLEAN;
FUNCTION IsValidPath(FileName:STRING): INTEGER;
FUNCTION FindEndSlash(S:STRING):INTEGER;

PROCEDURE Remove(VAR ParamList:TParam;VAR Params:INTEGER;Idx:INTEGER);

PROCEDURE ParsePath(VAR HParent:HWnd;VAR Dirs:String;VAR PInPath:PChar);
{PROCEDURE ManageFileBox;}
{PROCEDURE ClickDirBox(VAR Item:STRING);}
{PROCEDURE DblClickDirBox(SubDir:STRING);}
{FUNCTION  NewProb(HNewWnd: HWnd; Message, WParam: Word;
                 LParam: Longint): Bool; EXPORT;}
FUNCTION IsNPOpen(H : hWnd; L : LongInt) : Boolean; EXPORT;
FUNCTION IsNPOpened(H : HWnd; L : LongInt) : Boolean; EXPORT;
PROCEDURE OpenNewNotePad(NPath:STRING);
PROCEDURE OpenNotePad(Path,FileName:STRING);
PROCEDURE CloseNotePads;

IMPLEMENTATION

FUNCTION GetMxMetrics;{(MXName:STRING;VAR NosRows,NosCols:INTEGER):BOOLEAN;}

VAR MXHandle:MXFilID;
    Rows,Cols:LONGINT;

BEGIN NosRows:=0;NosCols:=0;
      GetMXMetrics:=FALSE;
      IF DoesFileExist(MXName)
      THEN BEGIN OpenMx(MXHandle,MXName,Rows,Cols);
                 IF MXResult = 0
                 THEN BEGIN NosRows:=INTEGER(Rows);
                            NosCols:=INTEGER(Cols);
                            CloseMX(MXHandle);
                            GetMxMetrics:=TRUE;
                      END
                 ELSE BEGIN IF MXResult=4
                            THEN MessageBox(HDlg,
                                 'MX File Not of Proper Format OR Empty','Error !',MB_ICONEXCLAMATION)
                            ELSE MessageBox(HDlg,
                                 'Could not open MX file','Error !',MB_ICONEXCLAMATION);

                            SetFocus(HEdWnd);
                      END;
           END
      ELSE BEGIN MessageBox(HDlg,
                 'MX File Not Found','Error !',MB_ICONEXCLAMATION);
                  SetFocus(HEdWnd);
           END;

END;


PROCEDURE CopyFile;{(Source,Dest:String);}

VAR SourceF,DestF:TEXT;
    St:String;
    PFile:PChar;

BEGIN {$I-}
      Assign(SourceF,Source);
      ReSet(SourceF);
      {$I+}
      FileExists:=(IOResult=0) AND (Source<>'');
      IF NOT FileExists THEN
      BEGIN GetMem(PFile,Succ(Length(Source))); 
            StrPCopy(PFile,Source);
            MessageBox(HDlg, PFile,' File Does Not Exist',MB_ICONEXCLAMATION);
            SetFocus(HEdWnd);
            Exit;
      END;
      {$I-}
      Assign(DestF,Dest );
      ReWrite(DestF);
      {$I+}
      FileExists:=(IOResult=0) AND (Dest<>'');
      IF NOT FileExists THEN
      BEGIN GetMem(PFile,Succ(Length(Dest))); 
            StrPCopy(PFile,Dest);
            MessageBox(HDlg, PFile,'Could Not Open File',MB_ICONEXCLAMATION);
            SetFocus(HEdWnd);
            Exit;
      END;  
      WHILE NOT EOF(SourceF)
      DO BEGIN ReadLn(SourceF,St);
               WriteLn(DestF,St);
         END;
      Close(SourceF);
      Close(DestF);
END;

FUNCTION BinaryCopyFile;

VAR HSource,HDest:INTEGER;
    PSOurce,PDest:PChar;
    Error:LONGINT;

BEGIN IF Source<>Dest
      THEN BEGIN GetMem(PSource,Succ(Length(Source)));
                 GetMem(PDest,Succ(Length(Dest)));
                 StrPCopy(PSource,Source);
                 StrPCopy(PDest,Dest);
                 HSource:=_lopen(PSource, of_Read);
                 HDest:=_lcreat(PDest,0);
                 Error:=CopyLZFile(HSource,HDest);
                 _lClose(HSource);
                 _lClose(HDest);
                 IF Error<0
                 THEN BinaryCopyFile:=FALSE
                 ELSE BinaryCopyFile:=TRUE;
           END
       ELSE BinaryCopyFile:=FALSE;
END;




FUNCTION DoesFileExist;{(FileName:String): BOOLEAN;}

VAR F:File;

BEGIN {$I-}
      Assign(F,FileName);
      ReSet(F);
      Close(F);
      {$I+}
      DoesFileExist:=(IOResult=0) AND (FileName<>'');
END;

FUNCTION FileNotEmpty;{(FileName:String): BOOLEAN;}

VAR F:File of byte;

BEGIN {$I-}
      Assign(F,FileName);
      ReSet(F);
      FileNotEmpty:=(FileSize(F)>0);
      {$I+}
END;


FUNCTION IsValid; {(FileName:STRING): BOOLEAN;}

VAR Dir: ARRAY [0..fsDirectory] OF CHAR;
    Name: ARRAY[0..fsFileName] OF CHAR;
    Extn: ARRAY [0..fsExtension] OF CHAR;
    PFileName:PChar;

BEGIN GetMem(PFileName,Succ(Length(FileName)));
      StrPCopy(PFileName,FileName);
      FileSplit(PFileName, Dir, Name, Extn);
      IF (Name[0] = #0) OR (StrScan(Name,'*') <> Nil) OR (StrScan(Name,'?')<> Nil)
      THEN BEGIN MessageBox(HDlg, PFileName,' Invalid File Name',MB_ICONEXCLAMATION);
                 IsValid:=FALSE;
           END
      ELSE IsValid:=TRUE;
      FreeMem(PFileName,Succ(Length(FileName)));
END;

FUNCTION IsValidPath; {(FileName:STRING): INTEGER;}

(*0=Good path & not blank*)
(*1=Bad Path*)
(*2= Blank Path*)

VAR PDir: ARRAY [0..fsDirectory] OF CHAR;
    Name: ARRAY[0..fsFileName] OF CHAR;
    Extn: ARRAY [0..fsExtension] OF CHAR;
    PFileName:PChar;
    Current,Dir:STRING;

BEGIN GetMem(PFileName,Succ(Length(FileName)));
      StrPCopy(PFileName,FileName);
      FileSplit(PFileName, PDir, Name, Extn);
      IF (Pos('\',FileName)=0) OR (Pos(':',FileName)=0)
      THEN IsValidPath:=2
      ELSE IF PDir[0] = #0
           THEN BEGIN IsValidPath:=1;
                      MessageBox(HDlg, PFileName,'Invalid Path',MB_ICONEXCLAMATION);
                END
           ELSE BEGIN GetDir(0,Current);
                      Dir:=StrPas(PDir);
                      Delete(Dir,Length(Dir),1);
                      {$I-}
                      IF Length(Dir)=2 THEN ChDir(Dir+'\') ELSE ChDir(Dir);
                      {$I+}
                      IF IOResult<>0
                      THEN BEGIN MessageBox(HDlg,PDir,'No Such Directory',MB_ICONEXCLAMATION);
                                 IsValidPath:=1
                           END
                      ELSE IsValidPath:=0;
                      ChDir(Current);
                END;
      FreeMem(PFileName,Succ(Length(FileName)));
END;


FUNCTION FindEndSlash(S:STRING):INTEGER;

VAR Tail : INTEGER;

BEGIN Tail:=Length(S);  
      WHILE S[Tail]<>'\'
      DO Tail:=Tail-1;
      FindEndSlash:=Tail;
END;




PROCEDURE Remove;

VAR Count:INTEGER;

BEGIN FOR Count:=Idx TO Params
      DO ParamList[Count]:=ParamList[Count+1];
      Params:=Params-1;
END;



PROCEDURE ParsePath;{(VAR HParent:HWnd;VAR Dirs:String;VAR PInPath:PChar);}

(*Returns New Path in Dirs and File Name In PInPath *)

VAR InPath,FileName:STRING;
    Start,Stop:INTEGER;

BEGIN InPath:=StrPas(PInPath);
      IF Pos('\',InPath)<>0
      THEN BEGIN Stop:=Length(InPath);
                 WHILE InPath[Stop]<>'\'
                 DO Stop:=Stop-1;
                 FileName:=Copy(InPath,Stop+1,Length(InPath));
                 Delete(InPath,Stop,Length(InPath));
           END
      ELSE BEGIN IF Pos(':',InPath)<>0
                 THEN BEGIN FileName:=Copy(InPath,3,Length(InPath));
                            Delete(InPath,3,Length(InPath));
                      END
                 ELSE BEGIN FileName:=Copy(InPath,1,Length(InPath));
                            Delete(InPath,1,Length(InPath));
                      END;
           END;
      GetMem(PInPath,Succ(Length(InPath)));
      StrPCopy(PInPath,InPath);
      SetCurDir(PInPath);
      IF DosError<>0
      THEN MessageBox(HParent,'Invalid Drive or Directory','Error !',MB_ICONEXCLAMATION);

      GetCurDir(PInPath,0);
      PinPath:=AnsiLower(PInPath);
      Dirs:=StrPas(PinPath);
      IF Length(Dirs)=3 THEN Delete(Dirs,3,1);
      IF Pos(Ext,FileName) = 0
      THEN BEGIN IF Pos('.',FileName) <> 0 THEN Delete(FileName,Pos('.',FileName),Length(FileName));
                 FileName:=FileName+Ext;
           END;
      IF FileName='' THEN FileName:=Filter;
      GetMem(PinPath,Succ(Length(FileName)));
      StrPCopy(PinPath,FileName);
END;      


{PROCEDURE ManageFileBox;

VAR PPath:PCHAR;

BEGIN GetDlgItemText(HDlg,EdWnd,PFName,BufferSize);
      ParsePath(HDlg,Path,PFName);
      SetDlgItemText(HDlg,EdWnd,PFName);
      SendMessage(HDirBox,LB_ResetContent,0,0);
      SendMessage(HDirBox,LB_Dir,WORD($C000),LONGINT(All));
      SendMessage(HDirBox,LB_Dir,WORD($8010),LONGINT(All));
      GetMem(PPath,Succ(Length(Path)));
      StrPCopy(PPath,Path);
      SetWindowText(HPathBox,PPath);
      IF (StrScan(PFName,'*') <> Nil) OR (StrScan(PFName,'?')<> Nil)
      THEN BEGIN {PFilter:=PFName;}
{                 SendMessage(HFileBox,LB_ResetContent,0,0);
                 SendMessage(HFileBox,LB_Dir,0,LONGINT(PFName));
                 SetFocus(HEdWnd);
           END
      ELSE PostQuitMessage(0);
END;
}

{PROCEDURE ClickDirBox;{(VAR Item:STRING);}

{VAR Idx:Longint;
    PDSF,PItem:PChar;
    DSF,Disk,SubDir:String;

BEGIN Idx:=SendMessage(HDirBox,Lb_GetCurSel,0,0);
      IF Idx=LB_Err
      THEN Exit;

      Item:=''; DSF:=''; Disk:='';SubDir:='';
      GetMem(PItem,BufferSize);
      SendMessage(HDirBox,LB_GetText,Idx,LONGINT(PItem));
      Item:=StrPas(AnsiLower(PItem));

      IF (Idx<NosOfDrives)
      THEN BEGIN Delete(Item,1,2);
                 Delete(Item,2,2);
                 Item:=Item+':';
                 Disk:=Item
           END
      ELSE BEGIN Delete(Item,1,1);
                 Delete(Item,Length(Item),1);
                 Item:=Item+'\';
                 SubDir:=Item;
           END;
      DSF:=Disk+SubDir+Filter;
      GetMem(PDSF,Succ(Length(DSF)));
      StrPCopy(PDSF,DSF);
      SetDlgItemText(HDlg,EdWnd,PDSF);
END;
}
{PROCEDURE DblClickDirBox;{(SubDir:STRING);}

{VAR Idx:Longint;
    DirSel:BOOLEAN;
    PPath,PDrive:PChar;
    Last:INTEGER;

BEGIN Idx:=SendMessage(HDirBox,Lb_GetCurSel,0,0);
      IF Idx=LB_Err
      THEN Exit;
      DirSel:=((Idx+1)>NosOfDrives);

      IF DirSel
      THEN BEGIN IF SubDir='..\'
                 THEN BEGIN Last:=Length(Path);
                            WHILE Path[Last]<>'\'
                            DO Last:=Last-1;
                            Delete(Path,Last,Length(Path));
                            IF Length(Path)=2
                            THEN ChDir(Path+'\')
                            ELSE ChDir(Path);
                      END
                 ELSE BEGIN Delete(SubDir,Length(SubDir),1);
                            Path:=Path+'\'+SubDir;
                            ChDir(Path);
                      END;
           END
      ELSE BEGIN GetMem(PDrive,Succ(Length(SubDir)));
                 StrPCopy(PDrive,SubDir);
                 SetDlgItemText(HDlg,EdWnd,PFilter);
                 SetCurDir(PDrive);
                 GetDir(Succ(Idx),Path);
                 IF Length(Path)=3 THEN Delete(Path,3,1);
                 GetMem(PPath,Succ(Length(Path)));
                 StrPCopy(PPath,Path);
                 PPath:=AnsiLower(PPath);
                 Path:=StrPas(PPath);
           END;
      SetDlgItemText(HDlg,EdWnd,PFilter);
      GetMem(PPath,Succ(Length(Path)));
      StrPCopy(PPath,Path);
      SetWindowText(HPathBox,AnsiLower(PPath));
      SendMessage(HFileBox,LB_ResetContent,0,0);
      SendMessage(HFileBox,LB_Dir,0,LONGINT(PFilter));
      SendMessage(HDirBox,LB_ResetContent,0,0);
      SendMessage(HDirBox,LB_Dir,WORD($C000),LONGINT(All));
      SendMessage(HDirBox,LB_Dir,WORD($8010),LONGINT(All));
END;
}
FUNCTION Mine(H:HWnd):BOOLEAN;

VAR NPName:ARRAY[0..23]OF CHAR;
    NP:STRING;
    Index:INTEGER;

BEGIN Mine:=FALSE;
      GetWindowText(H,NPName,23);
      NP:=Strpas(AnsiLower(NPName));
      Delete(NP,0,11);
      FOR Index:=1 TO NoofNotePads
      DO IF NP=NPads[Index]
         THEN Mine:=TRUE;
END;


PROCEDURE EnListHand(Hand:HWnd);

VAR Count:INTEGER;
    Old:BOOLEAN;

BEGIN Old:=FALSE;
      IF Hand<>0
      THEN BEGIN FOR Count:=1 TO 50
                 DO IF OldHandles[Count]=Hand
                    THEN Old:=TRUE; 
                    
                 IF NOT Old AND Mine(Hand)
                 THEN BEGIN FOR Count:=50 DOWNTO 2
                            DO OldHandles[Count]:=OldHandles[Count-1];
                            OldHandles[1]:=Hand;
                            Hands:=Succ(Hands);
                      END;
           END;
END;


FUNCTION IsNPOpened; {(H : HWnd; L : LongInt) : Boolean; }

VAR NewNPHandle,Result2:BOOLEAN;

BEGIN IsNPOpened := TRUE;
      GetWindowText(H,TaskName,23);
      IF (StrLIComp(TaskName, 'Notepad - ', 10) = 0) THEN  EnListHand(H);
END;

PROCEDURE CloseNotePads;

VAR NPInst:TFarProc;
    PTitleBar:ARRAY[0..23]OF CHAR;
    FileName:STRING;
    Index,Checked:INTEGER;
    Message:TMSg;

BEGIN FOR Index:=1 TO 50
      DO OldHandles[Index]:=0;
      Hands:=0;
      NPInst := MakeProcInstance(@IsNPOpened, hInstance);
      EnumWindows(NPInst, 0);  
      FreeProcInstance(NPInst);
      FOR Index:=1 to NoofNotePADS DO
      SendMessage(OldHandles[Index],WM_COMMAND,NotePadExitID,0);
END;



PROCEDURE Regenerate;

VAR Index:INTEGER;
    ActiveNP:ARRAY[0..23]OF CHAR;
    FileName:STRING;
    NPInst:TFarProc;

BEGIN FOR Index:=1 TO 50
      DO OldHandles[Index]:=0;
      Hands:=0;
      NPInst := MakeProcInstance(@IsNPOpened, hInstance);
      EnumWindows(NPInst, 0);  
      FreeProcInstance(NPInst);
      FOR Index:=1 TO NoofNotePads
      DO NPads[Index]:='';
      NoofNotePads:=Hands;

      FOR Index:=1 TO Hands
      DO BEGIN GetWindowText(OldHandles[Index],ActiveNP,22);
               FileName:=Strpas(AnsiLower(ActiveNP));
               Delete(FileName,0,11);
               NPads[Index]:=FileName;
         END;
END;


{Callback function to find if NotePad is loaded}

FUNCTION IsNPOpen; {(H : HWnd; L : LongInt) : Boolean; }

BEGIN IsNPOpen := FALSE;
      GetWindowText(H,TaskName,23);
      IF (StrLIComp(TaskName, NotePadFile, 23) = 0)
      THEN HNotePad := H
      ELSE IsNPOpen := TRUE; 
END;

PROCEDURE OpenNewNotePad;{(NPath:STRING);}

VAR PCmdName:PChar;
    PFileName:ARRAY[0..13]OF CHAR;
    Value:WORD;
    CmdName,FileName:STRING;

BEGIN IF NoofNotePads=MaxNotePads
      THEN Regenerate;          
      IF NoofNotePads<MaxNotePads
      THEN BEGIN FileName:=NPath;
                 Delete(FileName,0,Succ(FindEndSlash(FileName)));
                 CmdName:='NotePad '+NPath;
                 GetMem(PCmdName,Succ(Length(CmdName)));
                 StrPCopy(PCmdName,CmdName);
                 Value:=WinExec(PCmdName,Sw_ShowNormal);
                 FreeMem(PCmdName,Succ(Length(CmdName)));
                 IF Value<33
                 THEN MessageBox(0,'Could not open NotePad', 'ERROR', mb_Ok +mb_IconAsterisk)
                 ELSE BEGIN NoofNotePads:=Succ(NoofNotePads);
                            StrPCopy(PFileName,FileName);
                            NPads[NoofNotePads]:=StrPas(AnsiLower(PFileName));
                      END;      
           END
      ELSE MessageBox(0,'Too Many Problem Definitions Open', 'ERROR', mb_Ok +mb_IconAsterisk);    

END;

PROCEDURE OpenNotePad;{(Path,FileName:STRING);}

VAR NPInst:TFarProc;
    NPMenuBar,NPFileMenu:Hmenu;
    ExitID:WORD;

BEGIN StrPCopy(NotePadFile,'Notepad - '+FileName);
      NPInst := MakeProcInstance(@IsNPOpen, hInstance);
      HNotePad := 0;
      EnumWindows(NPInst, 0);  {Check if NP loaded}
      FreeProcInstance(NPInst);
      IF HNotePad = 0
      THEN OpenNewNotePad(Path+'\'+FileName)
      ELSE BEGIN IF IsIconic(HNotePad)
                 THEN ShowWindow(HNotePad, sw_ShowNormal);
                 BringWindowToTop(HNotePad);
           END;
END;




{FUNCTION NewProb;{(HNewWnd: HWnd; Message, WParam: Word;
                 LParam: Longint): Bool; EXPORT;}

{VAR PNewName,PCurPath:PChar;

BEGIN NewProb := TRUE;
      CASE Message OF

           wm_InitDialog: BEGIN NewPath:=Path+'\';
                                GetMem(PCurPath,Length(Path)+2);
                                StrPCopy(PCurPath,Path+'\');
                                SetDlgItemText(HNewWnd,NewEditWnd,PCurPath);
                                Exit;
                          END;

           wm_Command: CASE WParam OF
                        NewOKBtn : BEGIN  GetMem(PNewName,BufferSize);
                                          GetDlgItemText(HNewWnd,NewEditWnd,PNewName,BufferSize);
                                          ParsePath(HNewWnd,NewPath,PNewName);
                                          NewPath:=NewPath+'\'+StrPas(PNewName);

                                          IF DoesFileExist(NewPath)
                                          THEN MessageBox(HNewWnd,PNewName,'Files Already Exist',
                                                          MB_IconExclamation)
                                          ELSE BEGIN IF Pos('.',NewPath)<>0
                                                     THEN Delete(NewPath,Pos('.',NewPath),Length(NewPath));
                                                     EndDialog(HNewWnd,1);
                                               END;
                                          FreeMem(PNewName,StrLen(PNewName));
                                    END;
                        NewCancelBtn:  BEGIN NewPath:=''; EndDialog(HNewWnd,1); END;

                        NewCheck : Cross:=(1=IsDlgButtonChecked(HNewWnd,NewCheck));
                       END;
      END;
      NewProb := FALSE;
END;
}
PROCEDURE GetLocations;

VAR Ind,Count:INTEGER;

BEGIN HardDisk:=ParamStr(0);
      Delete(HardDisk,3,Length(HardDisk));
      GetMem(PHardDisk,Succ(Length(HardDisk)));
      StrPCopy(PHardDisk,HardDisk);
      PHardDisk:=AnsiLower(PHardDisk);
      HardDisk:=StrPas(PHardDisk);

      InstallPath:=ParamStr(0);
      Ind:=0;
      FOR Count:=1 TO 2
      DO REPEAT Ind:=Ind+1;
         UNTIL InstallPath[Ind]='\';
      Delete(InstallPath,Ind,Length(InstallPath));
      FOR Count:=1 TO Ind
      DO IF InstallPath[Count] IN ['A'..'Z'] THEN InstallPath[Count]:=CHR( 32 + ORD(InstallPath[Count] ) );

      OutPutDir := InstallPath+'\output';
      GetMem(POutPutDir,Succ(Length(OutPutDir)));
      StrPCopy(POutPutDir,OutPutDir);


END;

BEGIN Cross:=FALSE;
      NoofNotePads:=0;
      GetLocations;
END.
