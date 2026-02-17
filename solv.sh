#!/bin/sh
#############################################################################
#                                                                           #
#                                   SOLV.SH                                 #
#                                                                           #
#        Prepare, compile and run macro for SOLVER (Free Pascal port)       #
#                                                                           #
#############################################################################

echo
echo '*************************** SOLV (FPC) *****************************'
echo

# Locate script and project directories
SCRIPTDIR="$(cd "$(dirname "$0")" && pwd)"
SP="$SCRIPTDIR/toolsrc"
UNITDIR="$SCRIPTDIR/units"

# Defaults
styp='fsv'
ityp='rk4'
pname='NULLFILE'

# Parse command line
while [ $# -gt 0 ]
do case $1 in
      -a)   styp='asv'  ;;
      -f)   styp='fsv'  ;;
      -s)   styp='swv'  ;;
      -eul) ityp='eul'  ;;
      -rk2) ityp='rk2'  ;;
      -rk4) ityp='rk4'  ;;
      -*)               ;;
       *)   pname=$1    ;;
   esac
   shift
done

if [ "$pname" = 'NULLFILE' ]
then
     echo 'Usage:     solv.sh [switches] <probname>'
     echo
     echo 'Switches: -f   --> Use fixed timestep version        {default}'
     echo '          -a   --> Use adaptive timestep version'
     echo '          -s   --> Use switching function version'
     echo '          -eul --> Use Euler integration'
     echo '          -rk2 --> Use RK2 integration'
     echo '          -rk4 --> Use RK4 integration               {default}'
     echo
     echo 'Run from the directory containing <probname>.con and <probname>.def'
else
     echo "Set-up  : Problem    = $pname"
     echo "          Method     = $styp"
     echo "          Integrator = $ityp"
     echo

     # Check solver template exists
     SolStat='Good'
     if [ ! -r "$SP/solver_$styp.pas" ]; then
       echo "ERROR: Cannot find solver template: $SP/solver_$styp.pas"
       SolStat='NoSolver'
     fi

     # Check integrator exists
     IntStat='Good'
     if [ ! -r "$SP/solvint_$ityp.inc" ]; then
       echo "ERROR: Cannot find integrator: $SP/solvint_$ityp.inc"
       IntStat='NoInt'
     fi

     # Check problem files
     ConStat='Good'
     if [ -r "$pname.con" ]; then
       echo "Copying:  $pname.con ----> $SP/solvcons.inc"
       cp "$pname.con" "$SP/solvcons.inc"
     else
       echo "ERROR: Cannot find $pname.con"
       ConStat='NoCons'
     fi

     DefStat='Good'
     if [ -r "$pname.def" ]; then
       echo "          $pname.def ----> $SP/solvdefs.inc"
       cp "$pname.def" "$SP/solvdefs.inc"
     else
       echo "ERROR: Cannot find $pname.def"
       DefStat='NoDef'
     fi

     # Check switch file (SWV only)
     SwtStat='Good'
     if [ "$styp" = 'swv' ]; then
       if [ -r "$pname.swt" ]; then
         echo "          $pname.swt ----> $SP/solvswch.inc"
         cp "$pname.swt" "$SP/solvswch.inc"
       else
         echo "ERROR: Cannot find $pname.swt"
         SwtStat='NoSwt'
       fi
     fi

     # Copy integrator
     echo "          solvint_$ityp.inc ----> $SP/solvint.inc"
     cp "$SP/solvint_$ityp.inc" "$SP/solvint.inc"

     # Compile
     if [ "$SolStat$IntStat$DefStat$ConStat$SwtStat" = 'GoodGoodGoodGoodGood' ]; then
       echo
       echo 'Compiling....'
       echo
       OTYAMLDIR="$UNITDIR/otyaml"
       if fpc -Fu"$UNITDIR" -Fu"$OTYAMLDIR" -Fi"$SP" -FE. -o"$pname.solver" "$SP/solver_$styp.pas"; then
         echo 'Compile and Link OK'
         Launch='Go'
       else
         echo
         echo 'TERMINATING - compiler errors'
         Launch='NoGo'
       fi
     else
       echo
       echo 'TERMINATING - Missing files'
       Launch='NoGo'
     fi

     # Clean up
     echo
     echo 'Clean-up: removing temp files'
     rm -f "$SP/solvcons.inc" "$SP/solvdefs.inc" "$SP/solvint.inc" "$SP/solvswch.inc"
     rm -f "$SP/solver_$styp.o"
     rm -f ./*.o

     # Launch
     if [ "$Launch" = 'Go' ]; then
       echo
       echo "Launching $pname.solver"
       echo
       "./$pname.solver"
     fi
fi

echo
echo '**********************************************************************'
echo
