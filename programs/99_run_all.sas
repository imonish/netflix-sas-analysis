/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 99_run_all.sas
 Purpose : Run the whole pipeline end to end and build the deliverables:
           PDF report (4 bookmarked sections) and an Excel workbook of the
           summary tables.
 Input   : programs 00-07, &root/data/netflix_titles.csv
 Output  : &root/output/Netflix_Analysis_Report.pdf
           &root/output/Netflix_Summary_Tables.xlsx
           &root/output/charts/*.png (19 charts)
 Author  : Monish Kumar R
*****************************************************************************/

%let root = ~/netflix_project;

/*---------------------------------------------------------------------------
  Setup, import, cleaning, explode, spotlight macro definition
---------------------------------------------------------------------------*/
%include "&root/programs/00_setup.sas";
%include "&root/programs/01_import.sas";
%include "&root/programs/02_clean.sas";
%include "&root/programs/03_explode.sas";
%include "&root/programs/07_country_spotlight.sas";

/*---------------------------------------------------------------------------
  Section page helper: new page + bookmark + heading
---------------------------------------------------------------------------*/
%macro section(label=, heading=, text=);
  ods pdf startpage=now;
  ods proclabel="&label";
  proc odstext;
    p "&heading" / style=[fontsize=20pt fontweight=bold color=&movie_col];
    p "&text"    / style=[fontsize=11pt];
  run;
%mend section;

/*---------------------------------------------------------------------------
  PDF report
---------------------------------------------------------------------------*/
ods escapechar = '^';
title;
footnote;

ods pdf file="&outdir/Netflix_Analysis_Report.pdf" style=pearl pdftoc=1
        startpage=no
        title="Netflix Movies & TV Shows Analysis"
        author="Monish Kumar R"
        subject="Exploratory and statistical analysis of the Netflix catalogue in SAS";

/* cover page */
ods text = "^{newline 6}";
ods text = "^{style[fontsize=30pt fontweight=bold color=&movie_col just=c]Netflix Movies & TV Shows Analysis}";
ods text = "^{style[fontsize=14pt just=c]An end-to-end SAS project by Monish Kumar R}";
ods text = "^{newline 2}";
ods text = "^{style[fontsize=11pt fontweight=bold]Data}";
ods text = "^{style[fontsize=11pt]Kaggle 'Netflix Movies and TV Shows' (shivamb/netflix-shows): 8,807 titles x 12 columns, titles added to Netflix up to September 2021.}";
ods text = "^{newline}";
ods text = "^{style[fontsize=11pt fontweight=bold]Business questions}";
ods text = "^{style[fontsize=11pt]1. What is the movie / TV split, and how fast did the catalogue grow?}";
ods text = "^{style[fontsize=11pt]2. Which countries, genres, directors and actors dominate?}";
ods text = "^{style[fontsize=11pt]3. Who is the content for (audience and maturity rating)?}";
ods text = "^{style[fontsize=11pt]4. How long are movies and TV shows, and how old is content when it is added?}";
ods text = "^{style[fontsize=11pt]5. Are the differences statistically significant (chi-square, t-test, ANOVA, correlation)?}";
ods text = "^{newline}";
ods text = "^{style[fontsize=11pt fontweight=bold]Pipeline}";
ods text = "^{style[fontsize=11pt]00 setup > 01 import (DATA step) > 02 clean and derive > 03 explode multi-value columns > 04 EDA tables > 05 charts > 06 statistical tests > 07 country spotlight macro > 99 run all (PDF + Excel)}";

%section(label=1. Data overview, heading=1. Data overview,
         text=%str(Catalogue size, growth, audience mix, ratings, durations, top-10 lists, the additions calendar and the release-to-Netflix gap.))
%include "&root/programs/04_eda.sas";

%section(label=2. Visual analysis, heading=2. Visual analysis,
         text=%str(Fifteen PROC SGPLOT charts. Movies are always shown in Netflix red and TV shows in black.))
%include "&root/programs/05_charts.sas";

%section(label=3. Statistical tests, heading=3. Statistical tests,
         text=%str(Four hypothesis tests at alpha = 0.05, each with a non-parametric or rank-based check.))
%include "&root/programs/06_stats.sas";

%section(label=4. Country spotlight: India, heading=4. Country spotlight: India,
         text=%str(Output of the reusable macro call country_spotlight(country=India, n=10).))
%country_spotlight(country=India, n=10)

ods pdf close;

/*---------------------------------------------------------------------------
  Excel workbook: one sheet per summary table
---------------------------------------------------------------------------*/
%macro to_xlsx;
  %local xf rc;
  %let xf = &outdir/Netflix_Summary_Tables.xlsx;
  %if %sysfunc(fileexist(&xf)) %then %do;
    filename _xf "&xf";
    %let rc = %sysfunc(fdelete(_xf));
    filename _xf clear;
  %end;

  libname xl xlsx "&xf";

  data xl.Overview;          set nfx.overview;         run;
  data xl.Missing_Profile;   set nfx.missing_profile;  run;
  data xl.Cleaning_Log;      set nfx.cleaning_log;     run;
  data xl.Added_By_Year;     set nfx.added_by_year;    run;
  data xl.By_Release_Year;   set nfx.by_release_year;  run;
  data xl.Audience_Mix;      set nfx.audience_mix(drop=aud_order); run;
  data xl.Rating_Counts;     set nfx.rating_counts;    run;
  data xl.Movie_Duration;
    length audience $11;
    set nfx.movie_dur_stats;
    if missing(aud_order) then audience = 'All movies';
    else audience = put(aud_order, audn.);
    drop aud_order;
  run;
  data xl.TV_Seasons;        set nfx.tv_seasons;       run;
  data xl.Top_Countries;     set nfx.top_countries;    run;
  data xl.Top_Movie_Genres;  set nfx.top_movie_genres; run;
  data xl.Top_TV_Genres;     set nfx.top_tv_genres;    run;
  data xl.Top_Directors;     set nfx.top_directors;    run;
  data xl.Top_Actors;        set nfx.top_actors;       run;
  data xl.Added_Year_Month;  set nfx.added_year_month; run;
  data xl.Release_Gap;       set nfx.lag_by_type(drop=lag_order); run;
  data xl.Release_Gap_Median; set nfx.lag_median;      run;
  data xl.Stat_Tests;        set nfx.stat_tests;       run;

  libname xl clear;

  /* the XLSX engine keeps a .bak copy of the workbook: remove it */
  %if %sysfunc(fileexist(&xf..bak)) %then %do;
    filename _xf "&xf..bak";
    %let rc = %sysfunc(fdelete(_xf));
    filename _xf clear;
  %end;
  %put NOTE: [99_run_all] Excel workbook written: &xf;
%mend to_xlsx;
%to_xlsx

%put NOTE: [99_run_all] Pipeline complete. Report: &outdir/Netflix_Analysis_Report.pdf;
