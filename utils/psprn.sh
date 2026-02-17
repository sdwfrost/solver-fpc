#!/bin/bash
#*****************************************************************************
#*                               SOLVER UTILITY                              *
#*                                  psprn                                    *
#*                                                                           *
#*  Assemble PS plot fragments into a page and optionally print              *
#*                                                                           *
#*  Usage: psprn.sh [-E] [-d<printer>] [-A4|-A3|-US|-UL] [-M]               *
#*         [-T "Title"] <plot1.ps> [plot2.ps ...]                            *
#*****************************************************************************

SCRIPTDIR="$(cd "$(dirname "$0")" && pwd)"
MKPG="$SCRIPTDIR/mkpg"
PSPLOT_EPS="$SCRIPTDIR/PsPlot.eps"

if [ ! -x "$MKPG" ]; then
  echo "Error: mkpg not found at $MKPG"
  echo "Build it first with: make utils"
  exit 1
fi

if [ ! -f "$PSPLOT_EPS" ]; then
  echo "Error: PsPlot.eps not found at $PSPLOT_EPS"
  exit 1
fi

PRINTER=""
MKPG_ARGS=""
KEEP=""

for arg in "$@"; do
  case "$arg" in
    -d*) PRINTER="${arg#-d}" ;;
    -E)  KEEP="-E"; MKPG_ARGS="$MKPG_ARGS $arg" ;;
    *)   MKPG_ARGS="$MKPG_ARGS $arg" ;;
  esac
done

if [ -z "$MKPG_ARGS" ]; then
  echo "Usage: psprn.sh [-E] [-d<printer>] [-A4|-A3|-US|-UL] [-M]"
  echo "       [-T \"Title\"] <plot1.ps> [plot2.ps ...]"
  exit 1
fi

$MKPG "$PSPLOT_EPS" $MKPG_ARGS

if [ -z "$KEEP" ] && [ -f page.epsf ] && [ -n "$PRINTER" ]; then
  lp -d "$PRINTER" page.epsf
  rm -f page.epsf
fi
