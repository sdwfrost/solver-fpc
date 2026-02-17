# Makefile for SOLVER - Free Pascal Console Mode Port
#
# Usage:
#   make units      - compile all units
#   make utils      - compile utility programs
#   make all        - compile everything
#   make clean      - remove compiled files

FPC = fpc
OTYAMLDIR = units/otyaml
FPCFLAGS = -Fu./units -Fu./$(OTYAMLDIR) -FE./units -O2
UTILFLAGS = -Fu./units -O2

UNITDIR = units
UTILDIR = utils
TOOLDIR = toolsrc

.PHONY: all units utils clean

all: units utils

units: $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu $(UNITDIR)/matrixunit.ppu $(UNITDIR)/consoleui.ppu $(UNITDIR)/psplot.ppu $(UNITDIR)/pdfplot.ppu $(UNITDIR)/yamlinput.ppu

$(UNITDIR)/turbop.ppu: $(UNITDIR)/turbop.pas
	$(FPC) $(FPCFLAGS) $(UNITDIR)/turbop.pas

$(UNITDIR)/mxfiler.ppu: $(UNITDIR)/mxfiler.pas $(UNITDIR)/turbop.ppu
	$(FPC) $(FPCFLAGS) $(UNITDIR)/mxfiler.pas

$(UNITDIR)/matrixunit.ppu: $(UNITDIR)/matrixunit.pas
	$(FPC) $(FPCFLAGS) $(UNITDIR)/matrixunit.pas

$(UNITDIR)/consoleui.ppu: $(UNITDIR)/consoleui.pas $(UNITDIR)/turbop.ppu
	$(FPC) $(FPCFLAGS) $(UNITDIR)/consoleui.pas

$(UNITDIR)/psplot.ppu: $(UNITDIR)/psplot.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/consoleui.ppu
	$(FPC) $(FPCFLAGS) $(UNITDIR)/psplot.pas

$(UNITDIR)/pdfplot.ppu: $(UNITDIR)/pdfplot.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/consoleui.ppu
	$(FPC) $(FPCFLAGS) $(UNITDIR)/pdfplot.pas

$(UNITDIR)/yamlinput.ppu: $(UNITDIR)/yamlinput.pas $(wildcard $(OTYAMLDIR)/*.pas)
	$(FPC) $(FPCFLAGS) $(UNITDIR)/yamlinput.pas

utils: units $(UTILDIR)/mxtx $(UTILDIR)/txmx $(UTILDIR)/joinmx $(UTILDIR)/plotter $(UTILDIR)/mkpg $(UTILDIR)/mx2csv

$(UTILDIR)/mxtx: $(UTILDIR)/mxtx.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/mxtx.pas

$(UTILDIR)/txmx: $(UTILDIR)/txmx.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/txmx.pas

$(UTILDIR)/joinmx: $(UTILDIR)/joinmx.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/joinmx.pas

$(UTILDIR)/plotter: $(UTILDIR)/plotter.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu $(UNITDIR)/consoleui.ppu $(UNITDIR)/psplot.ppu $(UNITDIR)/pdfplot.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/plotter.pas

$(UTILDIR)/mkpg: $(UTILDIR)/mkpg.pas $(UNITDIR)/turbop.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/mkpg.pas

$(UTILDIR)/mx2csv: $(UTILDIR)/mx2csv.pas $(UNITDIR)/turbop.ppu $(UNITDIR)/mxfiler.ppu
	$(FPC) $(UTILFLAGS) -FE$(UTILDIR) $(UTILDIR)/mx2csv.pas

clean:
	rm -f $(UNITDIR)/*.ppu $(UNITDIR)/*.o $(UNITDIR)/*.or
	rm -f $(OTYAMLDIR)/*.ppu $(OTYAMLDIR)/*.o $(OTYAMLDIR)/*.or
	rm -f $(UTILDIR)/mxtx $(UTILDIR)/txmx $(UTILDIR)/joinmx $(UTILDIR)/plotter $(UTILDIR)/mkpg $(UTILDIR)/mx2csv
	rm -f $(UTILDIR)/*.o $(UTILDIR)/*.or
	rm -f $(TOOLDIR)/*.o $(TOOLDIR)/*.or
	rm -f $(TOOLDIR)/solvcons.inc $(TOOLDIR)/solvdefs.inc $(TOOLDIR)/solvint.inc
