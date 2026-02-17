{**************************************************************************}
{*                                                                        *}
{*                             ADDER.PAS                                  *}
{*                                                                        *}
{**************************************************************************}

program adder;

var FirstNumber,SecondNumber,Sum:real;

begin write('First Number  = ');  
      readln(FirstNumber);
      write('Second Number = ');
      readln(SecondNumber);
      Sum := FirstNumber+SecondNumber;
      writeln('Sum = ',Sum:10:6);
      writeln;
      writeln;
end.
