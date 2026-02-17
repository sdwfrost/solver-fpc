#
# Makefile for modules
#
# Last Update: 06/10/95
#	- set permissions on libsolv.a & *.o for people with restrictive umasks
#

catch:
	@echo 'Please give make a target operating system, choose from:'
	@echo 'osf1 sunos solaris'
	@echo 'eg: make solaris'

# conditional macro assignments
#
osf1:= RTCHECK = -C all  -nowarn
solaris:= RTCHECK = -C -w
sunos:= RTCHECK = -C -w

osf1:= DEFINES = -DOSF1
solaris:= DEFINES = -DSOLARIS
sunos:= DEFINES = -DSUNOS

osf1:= RANLIB = @echo
solaris:= RANLIB = @echo
sunos:= RANLIB = ranlib

PFLAGS = -g $(DEFINES) $(EXTRADEFINES) $(RTCHECK) 
ARFLAGS = rv

SRCS	= Matrix.p MxFiler.p PlotLib.p PsPlot.p TurboP.p WinLib.p
OBJS	= Matrix.o MxFiler.o PlotLib.o PsPlot.o TurboP.o WinLib.o
HDRS	= Matrix.def MxFiler.def PlotLib.def PsPlot.def TurboP.def WinLib.def
DEFS	= UnixIO.def XBinding.def
SLIB	= libsolv.a
VERS	= Version.h
VERS_IN	= $(VERS).in
OTHER	= Makefile

# Catch for someone trying to do a make in this directory
# before version.h has been created.
#
$(VERS): $(VERS_IN)
	@echo "Sorry, can't process version information file at this"
	@echo "level - yet.  Please do a make from the top-level first."
	$(VERS)


osf1: $(SLIB)

solaris: $(SLIB)

sunos: $(SLIB)


$(SLIB): $(VERS) $(OBJS)
	-rm -f $(SLIB)
	$(AR) $(ARFLAGS) $(SLIB) $(OBJS)
	$(RANLIB) $(SLIB)
	chmod 644 $(SLIB)
	chmod 644 $(OBJS)

clean:
	-rm -f $(OBJS)

distclean: clean
	-rm -f $(SLIB)


# DO NOT DELETE THIS LINE -- make depend depends on it.

Matrix.o: TurboP.def Matrix.def
MxFiler.o: TurboP.def UnixIO.def MxFiler.def
PlotLib.o: TurboP.def WinLib.def XBinding.def PlotLib.def
PsPlot.o: TurboP.def WinLib.def PlotLib.def PsPlot.def
TurboP.o: TurboP.def
WinLib.o: TurboP.def WinLib.def XBinding.def
