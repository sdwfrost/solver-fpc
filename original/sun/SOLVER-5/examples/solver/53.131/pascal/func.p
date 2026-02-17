{**************************************************************************}
{*                                                                        *}
{*                              FUNC.PAS                                  *}
{*                                                                        *}
{**************************************************************************}

program func;

   function Sum( FirstNumber, SecondNumber:real):real;

   begin Sum := FirstNumber + SecondNumber;
   end;

begin writeln;
      writeln( Sum(1,2) );
      writeln( Sum(3.456, 1.2536)  );
      writeln( Sum(1.2E3, 5.6e2)  );
      writeln( Sum( Sum(3,4), Sum(10,9))  );
      writeln;
end.
