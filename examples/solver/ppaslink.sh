#!/bin/sh
DoExitAsm ()
{ echo "An error occurred while assembling $1"; exit 1; }
DoExitLink ()
{ echo "An error occurred while linking $1"; exit 1; }
OFS=$IFS
IFS="
"
/Library/Developer/CommandLineTools/usr/bin/ld        -x  -order_file ./symbol_order.fpc -multiply_defined suppress -L. -o ./exp.solver `cat ./link38372.res` -filelist ./linkfiles38372.res
if [ $? != 0 ]; then DoExitLink ; fi
IFS=$OFS
