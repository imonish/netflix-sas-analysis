/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 00_setup.sas
 Purpose : Global options, project folders, libraries, formats, colours and
           the chart attribute map used by every other program.
 Input   : none
 Output  : folders under &root, library NFX, formats in NFX.FORMATS,
           WORK.TYPE_ATTR (DATTRMAP), global macro variables
 Author  : Monish Kumar R
*****************************************************************************/

options nodate nonumber validvarname=v7 dlcreatedir mprint orientation=landscape;

/*---------------------------------------------------------------------------
  Project root. 99_run_all.sas sets ROOT before including this program,
  so only default it when it is still empty.
---------------------------------------------------------------------------*/
%global root rawfile outdir movie_col tv_col;

%macro set_root;
  %if %length(&root) = 0 %then %let root = ~/netflix_project;
%mend set_root;
%set_root

/* Create the folder tree (DLCREATEDIR creates a missing folder on LIBNAME) */
libname _mk "&root";          libname _mk clear;
libname _mk "&root/data";     libname _mk clear;
libname _mk "&root/programs"; libname _mk clear;
libname _mk "&root/output";   libname _mk clear;
libname _mk "&root/output/charts"; libname _mk clear;

libname nfx "&root/sasdata";

%let rawfile = &root/data/netflix_titles.csv;
%let outdir  = &root/output;

/* Brand colours: Movie = Netflix red, TV Show = Netflix black */
%let movie_col = CXE50914;
%let tv_col    = CX221F1F;

/*---------------------------------------------------------------------------
  Formats (stored in NFX so the saved tables open correctly in a new session)
---------------------------------------------------------------------------*/
options fmtsearch=(nfx work);

proc format lib=nfx;
  /* audience group -> sort order */
  value $audord
    'Little Kids' = '1'
    'Older Kids'  = '2'
    'Teens'       = '3'
    'Adults'      = '4'
    'Not Rated'   = '5';

  /* sort order -> audience label (keeps charts and tables in age order) */
  value audn
    1 = 'Little Kids'
    2 = 'Older Kids'
    3 = 'Teens'
    4 = 'Adults'
    5 = 'Not Rated';

  /* years between release and Netflix addition */
  value lagf
    low -< 0  = 'Added before release'
    0         = 'Same year'
    1  - 2    = '1-2 years'
    3  - 5    = '3-5 years'
    6  - 10   = '6-10 years'
    11 - 20   = '11-20 years'
    21 - high = '20+ years';

  /* movie length bands (minutes) */
  value durf
    low -< 60  = 'Under 60 min'
    60  -< 90  = '60-89 min'
    90  -< 120 = '90-119 min'
    120 -< 150 = '120-149 min'
    150 - high = '150+ min';

  value monf
    1='Jan' 2='Feb' 3='Mar' 4='Apr'  5='May'  6='Jun'
    7='Jul' 8='Aug' 9='Sep' 10='Oct' 11='Nov' 12='Dec';
run;

/*---------------------------------------------------------------------------
  DATTRMAP: Movie always red, TV Show always black in every chart
---------------------------------------------------------------------------*/
data work.type_attr;
  length id $8 value $10 fillcolor linecolor markercolor textcolor $8;
  id = 'type';
  value = 'Movie';   fillcolor = "&movie_col"; linecolor = "&movie_col";
                     markercolor = "&movie_col"; textcolor = "&movie_col"; output;
  value = 'TV Show'; fillcolor = "&tv_col";    linecolor = "&tv_col";
                     markercolor = "&tv_col";    textcolor = "&tv_col";    output;
run;

%put NOTE: [00_setup] root=&root  rawfile=&rawfile  outdir=&outdir;

/*---------------------------------------------------------------------------
  %lbl: bookmark text for the next procedure in the PDF report
---------------------------------------------------------------------------*/
%macro lbl(text);
  ods proclabel="&text";
%mend lbl;

/*---------------------------------------------------------------------------
  Chart helpers
    %charts_on  - also write every graph as a PNG to output/charts
    %img(name)  - file name (no extension) for the next graph
    %charts_off - close the PNG destination
---------------------------------------------------------------------------*/
%macro charts_on;
  ods listing gpath="&outdir/charts" style=pearl image_dpi=100;
  ods graphics on / reset width=9in height=5in imagefmt=png noborder;
%mend charts_on;

%macro img(name);
  ods graphics / reset=index imagename="&name";
%mend img;

%macro charts_off;
  ods listing close;
%mend charts_off;
