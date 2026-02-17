#
# Makefile for Solver 5.04
#
# Last Update: 01/08/96
#

catch:
	@echo
	@echo 'Please give make a target operating system, choose from:'
	@echo 'sunos solaris osf1'
	@echo 'eg: make solaris'
	@echo
	@echo 'Also supports:'
	@echo 'make clean:	removes any unneeded object files after build.'
	@echo 'make distclean:	cleans right back to distribution.'
	@echo 'make floppy:	make a distribution floppy of current release.'
	@echo 'make tarfile:	make a tarfile of current release.'

# CONFIGURATION:
# Set this to your Solver Installation Directory (SSD):
#
SSD = /opt/local/pkg/solver

# These might need adjusting
#
osf1	:= SYS_X11_LIBDIR = 
sunos	:= SYS_X11_LIBDIR = -L/usr/openwin/lib
solaris	:= SYS_X11_LIBDIR = -L/usr/openwin/lib

# END CONFIGURATION

# SOLVER RELEASE NUMBER - DON'T CHANGE!
#
SYS_SOLVER_VER	 = 5.04

# These replace markers in the solver scripts
#
SYS_MODULES_PATH = $(SSD)/modules
SYS_TOOLSRC_PATH = $(SSD)/toolsrc

# source files
#
SCRIPTS = cont iter lock map psprn solv
MAKEFILE1 = utilsrc/Makefile
MAKEFILE1_IN = utilsrc/Makefile.in
MAKEFILES = $(MAKEFILE1)
MAKEFILES_IN = $(MAKEFILE1_IN)
VERSIONFILE	= modules/Version.h
VERSIONFILE_IN	= modules/Version.h.in

# source directories to process
#
SUBDIRS = modules utilsrc toolsrc

# script directory
#
SCRIPTDIR = scripts


# For tar:
#
FLOPPY   = /dev/fd0c
OTHER	 = Makefile INSTALL
EXAMPLES = examples
MODULES	 = modules/Makefile $(VERSIONFILE_IN) modules/*.p modules/*.def \
		modules/*.eps
TOOLSRC  = toolsrc
UTILSRC  = $(MAKEFILES_IN) utilsrc/*.p
TARFILES = $(EXAMPLES) $(MODULES) $(SCRIPTDIR) $(TOOLSRC) $(UTILSRC) $(OTHER)
ARCHIVE	 = ./solver-$(SYS_SOLVER_VER).tar


osf1	:= TARGET = osf1 
sunos	:= TARGET = sunos
solaris := TARGET = solaris

osf1: all

sunos: all

solaris: all

all:	$(VERSIONFILE) $(MAKEFILES)
	@for i in $(SUBDIRS) ;\
	do \
		(cd $$i; echo "Making all in ./$$i..."; \
			$(MAKE) $(MFLAGS) $(TARGET)); \
	done
	@for i in $(SCRIPTS) ;\
	do \
		sed -e "s%SYS_MODULES_PATH%$(SYS_MODULES_PATH)%" \
		    -e "s%SYS_TOOLSRC_PATH%$(SYS_TOOLSRC_PATH)%" \
		    -e "s%SYS_X11_LIBDIR%$(SYS_X11_LIBDIR)%" \
		    -e "s%SYS_SOLVER_VER%$(SYS_SOLVER_VER)%" \
		    $(SCRIPTDIR)/$$i.in > $$i ;\
		chmod 755 $$i ;\
		echo "Processed script $$i" ;\
	done
	@echo "Compilation of Solver successful."

# Lower level Makefiles are processed like this so
# that people can use them in that directory.
#
$(MAKEFILES): $(MAKEFILES_IN)

$(MAKEFILE1): $(MAKEFILE1_IN)
	sed -e "s%SYS_X11_LIBDIR%$(SYS_X11_LIBDIR)%" \
		$(MAKEFILE1_IN) > $(MAKEFILE1) ;
	chmod 644 $(MAKEFILE1);
	@echo "Processed makefile $(MAKEFILE1)"

$(VERSIONFILE): $(VERSIONFILE_IN)
	sed -e "s%SYS_SOLVER_VER%$(SYS_SOLVER_VER)%" \
			$(VERSIONFILE_IN) > $(VERSIONFILE)
	chmod 644 $(VERSIONFILE)
	@echo "Processed version file $(VERSIONFILE)."


# remove un-needed object files, etc
#
clean:
	-@for i in $(SUBDIRS) ;\
	do \
		(cd $$i ; echo "cleaning in ./$$i..."; \
			$(MAKE) $(MFLAGS) clean); \
	done
	-rm -f $(VERSIONFILE)

# remove all made objects, etc.
#
distclean: clean
	-@for i in $(SUBDIRS) ;\
	do \
		(cd $$i ; echo "distcleaning in ./$$i..."; \
			$(MAKE) $(MFLAGS) distclean); \
	done
	@echo "distcleaning in ./"
	-for i in $(SCRIPTS) ;\
	do \
		rm -f $$i ;\
	done
	-for i in $(MAKEFILES) ;\
	do \
		rm -f $$i ;\
	done
	-rm -f $(ARCHIVE)

floppy:
	tar chvf $(FLOPPY) $(TARFILES)
	@echo "Solver $(SYS_SOLVER_VER) distribution created."
	@echo "Distribution can be extracted with:"
	@echo "tar xvf $(FLOPPY)"

tar:=	FLOPPY = $(ARCHIVE)

tar:	floppy

