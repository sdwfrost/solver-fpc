#!/bin/bash
# Run all solver examples and generate PDF plots
# Usage: cd solver-fpc && bash run_all_examples.sh

set -e

SCRIPTDIR="$(cd "$(dirname "$0")" && pwd)"
SOLVSH="$SCRIPTDIR/solv.sh"
PLOTTER="$SCRIPTDIR/utils/plotter"
PLOTDIR="$SCRIPTDIR/plots"

mkdir -p "$PLOTDIR"

# Ensure units and plotter are built
echo "=== Building units and plotter ==="
cd "$SCRIPTDIR"
make all 2>&1 | tail -3

compile_and_run() {
  local dir="$1"
  local name="$2"
  local input="$3"
  local flags="${4:--f}"  # default: fixed timestep

  echo ""
  echo "=== $name ($dir) ==="
  cd "$SCRIPTDIR/$dir"

  # Compile only (don't launch)
  local SP="$SCRIPTDIR/toolsrc"
  local UNITDIR="$SCRIPTDIR/units"
  cp "$name.con" "$SP/solvcons.inc"
  cp "$name.def" "$SP/solvdefs.inc"

  local styp='fsv'
  local ityp='rk4'
  case "$flags" in
    *-a*) styp='asv' ;;
    *-s*) styp='swv' ;;
  esac
  case "$flags" in
    *-eul*) ityp='eul' ;;
    *-rk2*) ityp='rk2' ;;
  esac

  # Copy switch file for SWV
  if [ "$styp" = 'swv' ]; then
    if [ -r "$name.swt" ]; then
      cp "$name.swt" "$SP/solvswch.inc"
    else
      echo "  MISSING $name.swt - skipping"
      rm -f "$SP/solvcons.inc" "$SP/solvdefs.inc"
      return 1
    fi
  fi

  cp "$SP/solvint_$ityp.inc" "$SP/solvint.inc"

  local OTYAMLDIR="$UNITDIR/otyaml"
  if ! fpc -Fu"$UNITDIR" -Fu"$OTYAMLDIR" -Fi"$SP" -FE. -o"$name.solver" "$SP/solver_$styp.pas" > /dev/null 2>&1; then
    echo "  COMPILE FAILED - skipping"
    rm -f "$SP/solvcons.inc" "$SP/solvdefs.inc" "$SP/solvint.inc" "$SP/solvswch.inc"
    return 1
  fi
  rm -f "$SP/solvcons.inc" "$SP/solvdefs.inc" "$SP/solvint.inc" "$SP/solvswch.inc"
  rm -f ./*.o "$SP/solver_$styp.o"
  echo "  Compiled OK"

  # Remove existing output to avoid overwrite prompt
  rm -f "${name}_out.mx"

  # Run with scripted input
  printf '%s\n' "$input" | timeout 30 "./$name.solver" > /dev/null 2>&1 || true
  rm -f "$name.solver"

  if [ ! -f "${name}_out.mx" ]; then
    echo "  NO OUTPUT FILE - skipping plot"
    return 1
  fi
  echo "  Output: ${name}_out.mx"
  return 0
}

plot_result() {
  local dir="$1"
  local name="$2"
  local title="$3"
  local xcol="${4:-1}"
  local ycol="${5:-2}"
  local xlabel="${6:-time}"
  local ylabel="${7:-output}"
  local extra="${8}"

  local mxfile="$SCRIPTDIR/$dir/${name}_out.mx"
  local pdffile="$PLOTDIR/${name}.pdf"

  if [ ! -f "$mxfile" ]; then
    return 1
  fi

  $PLOTTER -x "$xcol" -y "$ycol" -t "$title" -xl "$xlabel" -yl "$ylabel" $extra -o "$pdffile" "$mxfile" 2>/dev/null
  if [ -f "$pdffile" ]; then
    echo "  Plot: $pdffile"
  fi
}

# ============================================================
# SOLVER EXAMPLES
# ============================================================

# --- exp: Exponential decay dS/dt = -C[1]*S[1] ---
# C[1]=0.5, S[1]=1.0, dt=0.1, t=0..10
compile_and_run "examples/solver" "exp" \
"exp_out.mx

0.1
0
0.1
10
0.5
1.0
T
0
1.2
n
n"
plot_result "examples/solver" "exp" "Exponential Decay" 1 2 "time" "S(1)"

# --- nich: Nicholson's blowflies (DDE) ---
# C[1]=1.0, C[2]=0.2, dt=0.1, t=0..500, ring buffer confirm (Enter)
compile_and_run "examples/solver" "nich" \
"nich_out.mx

0.1
0
1
500
1.0
0.2

T
0
2
n
n"
plot_result "examples/solver" "nich" "Nicholson's Blowflies" 1 2 "time" "N"

# --- kelp: Kelp growth with switching function (SWV) ---
# C[1]=0.5, S[1]=0.1, dt=0.01, t=0..50, ring buffer 500, 1 switch
compile_and_run "examples/solver" "kelp" \
"kelp_out.mx

0.01
0
0.1
50
0.5

0.1
T
0
3
n
n" "-s"
plot_result "examples/solver" "kelp" "Kelp (Switching)" 1 2 "time" "Biomass"

# ============================================================
# MODELS
# ============================================================

# --- logistic: dx/dt = r*x*(1-x/K) ---
# C[1]=1.0 (r), C[2]=100 (K), S[1]=1.0
compile_and_run "examples/models" "logistic" \
"logistic_out.mx

0.1
0
0.1
20
1.0
100
1.0
T
0
110
n
n"
plot_result "examples/models" "logistic" "Logistic Growth" 1 2 "time" "N"

# --- popmod1: dN/dt = (Beta - Delta)*N ---
# C[1]=0.5 (Beta), C[2]=0.2 (Delta), S[1]=1.0
compile_and_run "examples/models" "popmod1" \
"popmod1_out.mx

0.1
0
0.1
10
0.5
0.2
1.0
T
0
25
n
n"
plot_result "examples/models" "popmod1" "Birth-Death Model" 1 2 "time" "N"

# --- lv: Lotka-Volterra dF/dt=r*F-a*F*E, dE/dt=a*F*E-m*E ---
# C[1]=1.0 (r), C[2]=0.1 (a), C[3]=0.5 (m), S[1]=10 (F), S[2]=2 (E)
compile_and_run "examples/models" "lv" \
"lv_out.mx

0.05
0
0.1
50
1.0
0.1
0.5
10
2
T
0
25
n
n"
plot_result "examples/models" "lv" "Lotka-Volterra" 1 "2,3" "time" "F, E"

# --- lv-lp: Lotka-Volterra with logistic prey ---
# C[1]=1.0 (r), C[2]=50 (K), C[3]=0.1 (a), C[4]=0.5 (m), S[1]=20 (F), S[2]=5 (E)
compile_and_run "examples/models" "lv-lp" \
"lv-lp_out.mx

0.05
0
0.1
100
1.0
50
0.1
0.5
20
5
T
0
55
n
n"
plot_result "examples/models" "lv-lp" "Lotka-Volterra (Logistic Prey)" 1 "2,3" "time" "F, E"

# --- chemo: Chemostat dF/dt=D(Fr-F)-a*F*C, dC/dt=a*F*C-m*C ---
# C[1]=0.5 (D), C[2]=10 (Fr), C[3]=0.2 (a), C[4]=0.3 (m), S[1]=10 (F), S[2]=1 (C)
compile_and_run "examples/models" "chemo" \
"chemo_out.mx

0.05
0
0.1
50
0.5
10
0.2
0.3
10
1
T
0
15
n
n"
plot_result "examples/models" "chemo" "Chemostat Model" 1 "2,3" "time" "F, C"

# --- lake1: Lake pollution dP/dt = (R/V)*(Pr - P) ---
# C[1]=10 (R), C[2]=100 (V), C[3]=5 (Pr), S[1] set to 0 by Get_Initial_State
compile_and_run "examples/models" "lake1" \
"lake1_out.mx

0.1
0
0.5
50
10
100
5
T
0
6
n
n"
plot_result "examples/models" "lake1" "Lake Pollution (Simple)" 1 2 "time" "Pollution"

# --- lake2: Lake pollution dual flow ---
# C[1]=10 (Rp), C[2]=5 (Ru), C[3]=100 (V), C[4]=5 (Pr)
compile_and_run "examples/models" "lake2" \
"lake2_out.mx

0.1
0
0.5
50
10
5
100
5
T
0
6
n
n"
plot_result "examples/models" "lake2" "Lake Pollution (Dual Flow)" 1 2 "time" "Pollution"

# --- lake3: Lake pollution periodic forcing ---
# C[1]=0.5 (A), C[2]=10 (tau)
compile_and_run "examples/models" "lake3" \
"lake3_out.mx

0.1
0
0.2
50
0.5
10
T
0
2
n
n"
plot_result "examples/models" "lake3" "Lake Pollution (Periodic)" 1 2 "time" "Pollution"

# --- lf-mmp: Logistic prey + Type 1 predator ---
# C[1]=10 (K), C[2]=5 (Imax), C[3]=1.0 (m), S[1]=5 (F), S[2]=1 (E)
compile_and_run "examples/models" "lf-mmp" \
"lf-mmp_out.mx

0.01
0
0.05
20
10
5
1.0
5
1
T
0
15
n
n"
plot_result "examples/models" "lf-mmp" "Prey-Predator (Type I)" 1 "2,3" "time" "F, E"

# --- logmap: Logistic map x(n+1) = r*x*(1-x), using Euler dt=1 ---
# C[1]=3.5 (r), S[1]=0.4
compile_and_run "examples/models" "logmap" \
"logmap_out.mx

1
0
1
200
3.5
0.4
T
0
1.0
n
n" "-eul"
plot_result "examples/models" "logmap" "Logistic Map (r=3.5)" 1 2 "n" "x"

# --- del-log: Delay-logistic dx/dt = r*x*(1 - x(t-tau)/K) ---
# C[1]=0.5 (r), C[2]=10 (K), C[3]=5 (tau), S[1]=1.0, ring buffer confirm
compile_and_run "examples/models" "del-log" \
"del-log_out.mx

0.1
0
0.5
200
0.5
10
5

1.0
T
0
20
n
n"
plot_result "examples/models" "del-log" "Delay-Logistic" 1 2 "time" "N"

# --- phc: 3-level Lotka-Volterra ---
# C[1]=1.0(r), C[2]=50(K), C[3]=0.1(a), C[4]=0.05(b), C[5]=0.3(m)
# S[1]=20(P), S[2]=5(H), S[3]=2(C)
compile_and_run "examples/models" "phc" \
"phc_out.mx

0.05
0
0.2
200
1.0
50
0.1
0.05
0.3
20
5
2
T
0
55
n
n"
plot_result "examples/models" "phc" "Plant-Herbivore-Carnivore" 1 "2,3,4" "time" "P, H, C"

# ============================================================
# ADVMODS
# ============================================================

# --- logslv: Simple logistic ---
# C[1]=1.0 (r), C[2]=100 (K), S[1]=1.0
compile_and_run "examples/advmods" "logslv" \
"logslv_out.mx

0.1
0
0.1
15
1.0
100
1.0
T
0
110
n
n"
plot_result "examples/advmods" "logslv" "Logistic (Advanced)" 1 2 "time" "N"

# --- coslv: Cohort survival dN/da = -Delta(a)*N ---
# C[1]=5.0 (a0), C[2]=3 (power), S[1] set to 1.0
compile_and_run "examples/advmods" "coslv" \
"coslv_out.mx

0.01
0
0.1
10
5.0
3
T
0
1.2
n
n"
plot_result "examples/advmods" "coslv" "Cohort Survival" 1 2 "age" "Survivorship"

# --- corep: Cohort survival + reproduction ---
# C[1]=5.0 (a0), C[2]=2.0 (aM), C[3]=1.0 (Beta), S[1]=1.0, S[2]=0.0
compile_and_run "examples/advmods" "corep" \
"corep_out.mx

0.01
0
0.1
10
5.0
2.0
1.0
T
0
1.2
n
n"
plot_result "examples/advmods" "corep" "Cohort Survival & Reproduction" 1 "2,3" "age" "N, Births"

# --- forcf: Holling disc with constant food ---
# C[1]=1.0 (TauE), C[2]=2.0 (F), S[1]=1.0
compile_and_run "examples/advmods" "forcf" \
"forcf_out.mx

0.01
0
0.05
5
1.0
2.0
T
0
1.2
n
n"
plot_result "examples/advmods" "forcf" "Foraging (Constant Food)" 1 2 "time" "p (searchers)"

# --- foreq1: Holling disc equilibrium ---
# C[1]=1.0 (TauE), C[2]=1.0 (Vs), S[1]=1.0
compile_and_run "examples/advmods" "foreq1" \
"foreq1_out.mx

0.01
0
0.05
5
1.0
1.0
T
0
1.2
n
n"
plot_result "examples/advmods" "foreq1" "Foraging Equilibrium" 1 2 "time" "p*"

# --- foreq2: Holling disc with 2 food types ---
# C[1]=1.0 (TauE), C[2]=0.5 (sigma), C[3]=2.0 (B2), S[1]=1.0
compile_and_run "examples/advmods" "foreq2" \
"foreq2_out.mx

0.01
0
0.05
5
1.0
0.5
2.0
T
0
1.2
n
n"
plot_result "examples/advmods" "foreq2" "Foraging (Two Food Types)" 1 2 "time" "p*"

# --- forvf: Holling disc with variable food ---
# C[1]=1.0 (TauE), C[2]=4.0 (Amp), C[3]=5.0 (Tcycle), S[1]=1.0
compile_and_run "examples/advmods" "forvf" \
"forvf_out.mx

0.01
0
0.05
20
1.0
4.0
5.0
T
0
1.2
n
n"
plot_result "examples/advmods" "forvf" "Foraging (Variable Food)" 1 2 "time" "p (searchers)"

# --- igm1: Individual growth model (linear assimilation) ---
# C[1]=2.0 (F/Fh), S[1]=0.01
compile_and_run "examples/advmods" "igm1" \
"igm1_out.mx

0.01
0
0.1
10
2.0
T
0
1.2
n
n"
plot_result "examples/advmods" "igm1" "Growth Model (Linear)" 1 2 "time" "Weight"

# --- igm2: Individual growth model (square assimilation) ---
# C[1]=2.0 (F/Fh), S[1]=0.01
compile_and_run "examples/advmods" "igm2" \
"igm2_out.mx

0.01
0
0.1
10
2.0
T
0
1.2
n
n"
plot_result "examples/advmods" "igm2" "Growth Model (Square)" 1 2 "time" "Weight"

# --- igm3: Individual growth model (cubic assimilation) ---
# C[1]=2.0 (F/Fh), S[1]=0.01
compile_and_run "examples/advmods" "igm3" \
"igm3_out.mx

0.01
0
0.1
10
2.0
T
0
1.2
n
n"
plot_result "examples/advmods" "igm3" "Growth Model (Cubic)" 1 2 "time" "Weight"

# --- igkm: Kooijman-Metz individual model ---
# C[1]=2.0 (F/Fh), C[2]=0.8 (kappa), S[1]=0.01, S[2]=0.0
compile_and_run "examples/advmods" "igkm" \
"igkm_out.mx

0.01
0
0.1
10
2.0
0.8
T
0
1.2
n
n"
plot_result "examples/advmods" "igkm" "Kooijman-Metz Growth" 1 "2,3" "time" "Body, Gonad"

# --- igkms: Kooijman-Metz with survival ---
# C[1]=2.0 (F/Fh), C[2]=0.8 (kappa)
compile_and_run "examples/advmods" "igkms" \
"igkms_out.mx

0.01
0
0.1
10
2.0
0.8
T
0
1.2
n
n"
plot_result "examples/advmods" "igkms" "Kooijman-Metz with Survival" 1 "2,3" "time" "Body, Gonad"

# ============================================================
# ECODYN EXAMPLES
# ============================================================

# --- chap2/logpop: Logistic population ---
# C[1]=1.0 (r), C[2]=100 (K), S[1]=1.0
compile_and_run "examples/ecodyn/chap2" "logpop" \
"logpop_out.mx

0.1
0
0.1
15
1.0
100
1.0
T
0
110
n
n"
plot_result "examples/ecodyn/chap2" "logpop" "Logistic Population (Ch.2)" 1 2 "time" "N"

# --- chap3/ctpp: Logistic prey + Type II predator ---
# C[1]=0.1 (delta), C[2]=4.0 (K), S set by Get_Initial_State
compile_and_run "examples/ecodyn/chap3" "ctpp" \
"ctpp_out.mx

0.05
0
0.2
200
0.1
4.0
T
0
5
n
n"
plot_result "examples/ecodyn/chap3" "ctpp" "Prey-Predator Type II (Ch.3)" 1 "2,3" "time" "F, C"

# --- chap4/foragd: Holling disc model ---
# C[1]=5.0 (food density), S[1]=1
compile_and_run "examples/ecodyn/chap4" "foragd" \
"foragd_out.mx

0.01
0
0.05
3
5.0
T
0
1.2
n
n"
plot_result "examples/ecodyn/chap4" "foragd" "Holling Disc (Ch.4)" 1 2 "time" "Searchers"

# --- chap4/dafind: Growth-reproduction model ---
# C[1]=0.5 (thetaA), C[2]=2.0 (ro/roh), S set by Get_Initial_State
compile_and_run "examples/ecodyn/chap4" "dafind" \
"dafind_out.mx

0.01
0
0.1
10
0.5
2.0
T
0
2
n
n"
plot_result "examples/ecodyn/chap4" "dafind" "Growth-Reproduction (Ch.4)" 1 "2,3" "time" "Body, Gonad"

# --- chap4/emtox: Growth-toxicant model ---
# C[1]=0.5 (k1), S set by Get_Initial_State
compile_and_run "examples/ecodyn/chap4" "emtox" \
"emtox_out.mx

0.01
0
0.1
20
0.5
T
0
400
n
n"
plot_result "examples/ecodyn/chap4" "emtox" "Growth-Toxicant (Ch.4)" 1 2 "time" "Length"

# --- chap5/lindde: Linear DDE ---
# C[1]=2.0 (tau), S[1]=1, ring buffer confirm
compile_and_run "examples/ecodyn/chap5" "lindde" \
"lindde_out.mx

0.01
0
0.1
50
2.0

T
0
5
n
n"
plot_result "examples/ecodyn/chap5" "lindde" "Linear DDE (Ch.5)" 1 2 "time" "N"

# --- chap6/lv: Simple Lotka-Volterra ---
# C[1]=1.0 (r), S[1]=5 (F), S[2]=1 (C)
compile_and_run "examples/ecodyn/chap6" "lv" \
"lv_out.mx

0.05
0
0.1
50
1.0
5
1
T
0
10
n
n"
plot_result "examples/ecodyn/chap6" "lv" "Lotka-Volterra (Ch.6)" 1 "2,3" "time" "F, C"

# --- chap6/dlv: Logistic prey + linear predator ---
# C[1]=10 (K), S[1]=5 (F), S[2]=1 (C)
compile_and_run "examples/ecodyn/chap6" "dlv" \
"dlv_out.mx

0.05
0
0.1
100
10
5
1
T
0
12
n
n"
plot_result "examples/ecodyn/chap6" "dlv" "Damped Lotka-Volterra (Ch.6)" 1 "2,3" "time" "F, C"

# --- chap6/roma: Logistic prey + Type II predator ---
# C[1]=10 (K), S[1]=5 (F), S[2]=1 (C)
compile_and_run "examples/ecodyn/chap6" "roma" \
"roma_out.mx

0.05
0
0.2
200
10
5
1
T
0
12
n
n"
plot_result "examples/ecodyn/chap6" "roma" "Rosenzweig-MacArthur (Ch.6)" 1 "2,3" "time" "F, C"

# --- chap6/cive: Competition in varying environment ---
# C[1]=5.0 (ThetaHat), C[2]=0.5 (tau)
compile_and_run "examples/ecodyn/chap6" "cive" \
"cive_out.mx

0.01
0
0.1
50
5.0
0.5
T
0
3
n
n"
plot_result "examples/ecodyn/chap6" "cive" "Competition (Varying Env, Ch.6)" 1 "2,3" "time" "A, B"

# --- chap7/nc-t2h: Nutrient cycling ---
# C[1]=10 (S), C[2]=0.2 (dh), S[1]=5 (P), S[2]=1 (H)
compile_and_run "examples/ecodyn/chap7" "nc-t2h" \
"nc-t2h_out.mx

0.05
0
0.2
100
10
0.2
5
1
T
0
12
n
n"
plot_result "examples/ecodyn/chap7" "nc-t2h" "Nutrient Cycling (Ch.7)" 1 "2,3" "time" "P, H"

# --- chap7/cpfc-hfr: 3-level foodchain ---
# C[1]=5.0 (Phi), C[2]=0.2 (dc), S[1]=5 (P), S[2]=2 (H), S[3]=1 (C)
compile_and_run "examples/ecodyn/chap7" "cpfc-hfr" \
"cpfc-hfr_out.mx

0.05
0
0.2
200
5.0
0.2
5
2
1
T
0
10
n
n"
plot_result "examples/ecodyn/chap7" "cpfc-hfr" "Three-Level Foodchain (Ch.7)" 1 "2,3,4" "time" "P, H, C"

# --- chap7/stream1: Stream foodchain ---
# C[1]=5.0 (Phi), C[2]=0.1 (I), C[3]=0.5 (dp), C[4]=1.0 (ah)
# S[1]=5 (P), S[2]=1 (H)
compile_and_run "examples/ecodyn/chap7" "stream1" \
"stream1_out.mx

0.05
0
0.2
100
5.0
0.1
0.5
1.0
5
1
T
0
10
n
n"
plot_result "examples/ecodyn/chap7" "stream1" "Stream Foodchain 1 (Ch.7)" 1 "2,3" "time" "P, H"

# --- chap7/stream2: Stream foodchain with logistic production ---
# C[1]=5.0 (Phi), C[2]=20 (K), C[3]=0.1 (I), C[4]=0.5 (dp), C[5]=1.0 (ah)
# S[1]=5 (P), S[2]=1 (H)
compile_and_run "examples/ecodyn/chap7" "stream2" \
"stream2_out.mx

0.05
0
0.2
100
5.0
20
0.1
0.5
1.0
5
1
T
0
25
n
n"
plot_result "examples/ecodyn/chap7" "stream2" "Stream Foodchain 2 (Ch.7)" 1 "2,3" "time" "P, H"

# --- chap8/ebt1: Cohort-based population (151 state vars, auto-initialized) ---
# C[1]=5.0 (aM)
compile_and_run "examples/ecodyn/chap8" "ebt1" \
"ebt1_out.mx

0.01
0
0.1
50
5.0
T
0
10
n
n"
plot_result "examples/ecodyn/chap8" "ebt1" "Cohort Population (Ch.8)" 1 2 "time" "Total Pop"

# --- chap8/larcom: Larval competition (DDE) ---
# C[1]=5.0 (Beta), C[2]=1.0 (DeltaL), C[3]=0.5 (DeltaA), C[4]=0.1 (perturbation)
# Ring buffer confirm (Enter)
compile_and_run "examples/ecodyn/chap8" "larcom" \
"larcom_out.mx

0.01
0
0.2
100
5.0
1.0
0.5
0.1

T
0
10
n
n"
plot_result "examples/ecodyn/chap8" "larcom" "Larval Competition (Ch.8)" 1 "2,3" "time" "Juvenile, Adult"

# --- chap9/lv2p: 2-linked-patch Lotka-Volterra ---
# C[1]=1.0 (AlphaA), C[2]=1.0 (AlphaB), C[3]=0.1 (sigma)
# S[1]=5 (Fa), S[2]=1 (Ca), S[3]=5 (Fb), S[4]=1 (Cb)
compile_and_run "examples/ecodyn/chap9" "lv2p" \
"lv2p_out.mx

0.05
0
0.2
200
1.0
1.0
0.1
5
1
5
1
T
0
10
n
n"
plot_result "examples/ecodyn/chap9" "lv2p" "Two-Patch Lotka-Volterra (Ch.9)" 1 "2,3,4,5" "time" "Fa, Ca, Fb, Cb"

# ============================================================
# SUMMARY
# ============================================================

echo ""
echo "=== COMPLETE ==="
echo ""
NPLOTS=$(ls "$PLOTDIR"/*.pdf 2>/dev/null | wc -l | tr -d ' ')
echo "Generated $NPLOTS PDF plots in $PLOTDIR/"
echo ""
ls -1 "$PLOTDIR"/*.pdf 2>/dev/null
