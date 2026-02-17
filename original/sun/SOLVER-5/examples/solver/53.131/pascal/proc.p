{**************************************************************************}
{*                                                                        *}
{*                              PROC.PAS                                  *}
{*                                                                        *}
{**************************************************************************}

program proc;
 
   type STRING = varying[80] of char;  
 
   procedure WriteCentered( S:STRING );

   var PadLength:integer; Pad,OutputString:STRING;

   begin PadLength:=40 - round( length(S)/2 );
         Pad:='';
         while length(Pad)<PadLength do Pad:=Pad+' ';
         OutputString:=Pad+S;
         writeln(OutputString);
   end;

begin writeln;
      WriteCentered( 'now is the time for all good men');
      WriteCentered('to come to the aid of the party');
      writeln;
      WriteCentered('the quick brown fox');
      WriteCentered('jumped over the lazy dog');
      writeln;
end.
