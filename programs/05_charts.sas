/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 05_charts.sas
 Purpose : 15 PROC SGPLOT charts (9in x 5in). A DATTRMAP keeps Movie red and
           TV Show black in every chart. Each chart is also saved as a PNG.
 Input   : NFX.NETFLIX and the summary tables from 04_eda.sas
 Output  : &outdir/charts/01_movies_vs_tv.png ... 15_top_actors.png
 Author  : Monish Kumar R
*****************************************************************************/

%charts_on

footnote1 j=l h=8pt italic color=gray
  "Source: Netflix Movies and TV Shows (Kaggle, shivamb) - 8,807 titles, added up to Sep 2021";

/*---------------------------------------------------------------------------
  Helper: turn a summary table with Movies / TV_Shows / Total columns into a
  long table for stacked bars (label_x carries the total on one row only).
---------------------------------------------------------------------------*/
%macro to_long(in=, out=, cat=, catfmt=);
  data &out(keep=category type count label_x);
    set &in;
    length category $20 type $10;
    category = strip(put(&cat, &catfmt));
    type = 'Movie';   count = Movies;   label_x = .;     output;
    type = 'TV Show'; count = TV_Shows; label_x = Total; output;
  run;
%mend to_long;

/*===========================================================================
  01  Movies vs TV shows
===========================================================================*/
proc sql;
  create table work._c01 as
    select type, count(*) as Titles,
           calculated Titles / (select count(*) from nfx.netflix)
             as Pct label='Share of titles' format=percent8.1
    from nfx.netflix
    group by type;
quit;

%img(01_movies_vs_tv)
%lbl(2.1 Movies vs TV shows)
title1 h=14pt "Movies vs TV shows";
title2 h=10pt "Share of the 8,807 titles in the catalogue";
proc sgplot data=work._c01 dattrmap=work.type_attr noautolegend
            description="Movies vs TV shows";
  vbarparm category=type response=Pct / group=type attrid=type barwidth=0.55;
  text x=type y=Pct text=Pct / position=top textattrs=(size=12pt weight=bold);
  xaxis display=(nolabel) valueattrs=(size=11pt);
  yaxis label="Share of titles" grid values=(0 to 0.8 by 0.2) offsetmax=0.05;
run;

/*===========================================================================
  02  Titles added per year (stacked by type)
===========================================================================*/
%to_long(in=nfx.added_by_year, out=work._c02, cat=year_added, catfmt=4.)

%img(02_added_per_year)
%lbl(2.2 Titles added per year)
title1 h=14pt "Titles added to Netflix per year";
title2 h=10pt "Additions peaked in 2019; 2021 covers January to September only";
proc sgplot data=work._c02 dattrmap=work.type_attr description="Titles added per year";
  vbarparm category=category response=count / group=type attrid=type
           groupdisplay=stack grouporder=ascending barwidth=0.75 name="bars";
  text x=category y=label_x text=label_x / position=top textattrs=(size=8pt);
  xaxis display=(nolabel);
  yaxis label="Titles added" grid offsetmax=0.08;
  keylegend "bars" / location=inside position=topleft across=1 title="";
run;

/*===========================================================================
  03  Release-year trend (1980+)
===========================================================================*/
data work._c03;
  set nfx.by_release_year(where=(release_year >= 1980));
  length type $10;
  type = 'Movie';   Titles = Movies;   output;
  type = 'TV Show'; Titles = TV_Shows; output;
  keep release_year type Titles;
run;

%img(03_release_year_trend)
%lbl(2.3 Release-year trend)
title1 h=14pt "Titles by release year, 1980 onward";
title2 h=10pt "The catalogue is dominated by recent releases (2021 is a partial year)";
proc sgplot data=work._c03 dattrmap=work.type_attr description="Release-year trend";
  series x=release_year y=Titles / group=type attrid=type lineattrs=(thickness=3)
         markers markerattrs=(symbol=circlefilled size=5);
  xaxis label="Release year" min=1980 max=2021 grid;
  yaxis label="Titles" grid;
  keylegend / location=inside position=topleft across=1 title="";
run;

/*===========================================================================
  Stacked horizontal top-10 chart (countries, directors, actors)
===========================================================================*/
%macro top_stacked(ds=, name=, num=, ttl=, sub=, note=);
  %img(&name)
  %lbl(&num &ttl)
  title1 h=14pt "&ttl";
  title2 h=10pt "&sub";
  %if %length(&note) %then %do;
    footnote2 j=l h=8pt italic color=gray "&note";
  %end;
  proc sgplot data=&ds dattrmap=work.type_attr description="&ttl";
    hbarparm category=value response=count / group=type attrid=type
             groupdisplay=stack grouporder=ascending barwidth=0.7 name="bars";
    text y=value x=label_x text=label_x / position=right textattrs=(size=9pt);
    yaxis display=(nolabel) discreteorder=data;
    xaxis label="Titles" grid offsetmax=0.06;
    keylegend "bars" / location=inside position=bottomright across=1 title="";
  run;
  footnote2;
%mend top_stacked;

/*===========================================================================
  04  Top 10 countries
===========================================================================*/
%top_stacked(ds=nfx.top_countries_long, name=04_top_countries, num=2.4,
             ttl=Top 10 countries,
             sub=%str(Titles produced in each country, split by type),
             note=%str(Co-productions are counted once for each country listed.))

/*===========================================================================
  05-06  Top 10 movie genres / TV genres
===========================================================================*/
%macro top_single(ds=, name=, num=, ttl=, sub=, col=);
  %img(&name)
  %lbl(&num &ttl)
  title1 h=14pt "&ttl";
  title2 h=10pt "&sub";
  proc sgplot data=&ds noautolegend description="&ttl";
    hbarparm category=value response=Titles / fillattrs=(color=&col) barwidth=0.7
             datalabel datalabelattrs=(size=9pt);
    yaxis display=(nolabel) discreteorder=data;
    xaxis label="Titles" grid offsetmax=0.06;
  run;
%mend top_single;

%top_single(ds=nfx.top_movie_genres, name=05_top_movie_genres, num=2.5,
            ttl=Top 10 movie genres,
            sub=%str(A title can be listed in up to three genres), col=&movie_col)
%top_single(ds=nfx.top_tv_genres, name=06_top_tv_genres, num=2.6,
            ttl=Top 10 TV genres,
            sub=%str(A title can be listed in up to three genres), col=&tv_col)

/*===========================================================================
  07  Audience mix within each type
===========================================================================*/
%img(07_audience_mix)
%lbl(2.7 Audience mix within each type)
title1 h=14pt "Audience mix within each type";
title2 h=10pt "Adults are the largest audience for both movies and TV shows";
proc sgplot data=nfx.audience_mix dattrmap=work.type_attr description="Audience mix";
  vbarparm category=aud_order response=Pct / group=type attrid=type
           groupdisplay=cluster grouporder=ascending barwidth=0.8
           datalabel datalabelattrs=(size=8pt);
  xaxis display=(nolabel) discreteorder=unformatted;
  yaxis label="% of titles within type" grid offsetmax=0.06;
  keylegend / location=inside position=topleft across=1 title="";
run;

/*===========================================================================
  08  Titles by maturity rating
===========================================================================*/
%img(08_ratings)
%lbl(2.8 Titles by maturity rating)
title1 h=14pt "Titles by maturity rating";
title2 h=10pt "TV-MA and TV-14 account for over half of the catalogue";
proc sgplot data=nfx.netflix(where=(not missing(rating))) dattrmap=work.type_attr
            description="Titles by maturity rating";
  vbar rating / group=type attrid=type groupdisplay=stack grouporder=ascending
       categoryorder=respdesc
       barwidth=0.75;
  xaxis display=(nolabel);
  yaxis label="Titles" grid;
  keylegend / location=inside position=topright across=1 title="";
run;

/*===========================================================================
  09  Movie-duration histogram with kernel density
===========================================================================*/
proc means data=nfx.netflix(where=(type='Movie')) noprint;
  var duration_min;
  output out=work._med median=med;
run;
data _null_;
  set work._med;
  call symputx('med_dur', med);
run;

%img(09_duration_histogram)
%lbl(2.9 Movie duration distribution)
title1 h=14pt "How long are Netflix movies?";
title2 h=10pt "Distribution of movie duration with kernel density; median &med_dur minutes";
proc sgplot data=nfx.netflix(where=(type='Movie')) noautolegend
            description="Movie duration histogram";
  histogram duration_min / binwidth=10 binstart=5 fillattrs=(color=&movie_col)
            transparency=0.15;
  density duration_min / type=kernel lineattrs=(color=&tv_col thickness=2);
  refline &med_dur / axis=x lineattrs=(pattern=dash color=&tv_col);
  inset "Median = &med_dur min (dashed line)" / position=topright border;
  xaxis label="Duration (minutes)" values=(0 to 320 by 20);
  yaxis label="Percent of movies" grid;
run;

/*===========================================================================
  10  Movie duration by audience (box plots)
===========================================================================*/
%img(10_duration_by_audience)
%lbl(2.10 Movie duration by audience)
title1 h=14pt "Movie duration by audience group";
title2 h=10pt "Little Kids movies are the shortest; Teens movies run the longest";
proc sgplot data=nfx.netflix(where=(type='Movie')) noautolegend
            description="Movie duration by audience";
  vbox duration_min / category=aud_order fillattrs=(color=&movie_col) transparency=0.35
       lineattrs=(color=&tv_col) whiskerattrs=(color=&tv_col)
       outlierattrs=(color=gray) meanattrs=(color=&tv_col)
       medianattrs=(color=&tv_col thickness=2);
  xaxis display=(nolabel) discreteorder=unformatted;
  yaxis label="Duration (minutes)" grid;
run;

/*===========================================================================
  11  TV seasons distribution
===========================================================================*/
%img(11_tv_seasons)
%lbl(2.11 TV seasons distribution)
title1 h=14pt "How many seasons do Netflix TV shows have?";
title2 h=10pt "Two in three TV shows have a single season";
proc sgplot data=nfx.tv_seasons noautolegend description="TV seasons distribution";
  vbarparm category=season_band response=Pct / fillattrs=(color=&tv_col) barwidth=0.6
           datalabel datalabelattrs=(size=11pt weight=bold);
  xaxis label="Number of seasons";
  yaxis label="% of TV shows" grid offsetmax=0.06;
run;

/*===========================================================================
  12  Heat map: titles added, year x month
===========================================================================*/
%img(12_added_heatmap)
%lbl(2.12 Additions heat map)
title1 h=14pt "When are titles added? Year x month, 2015 onward";
title2 h=10pt "Number of titles added in each month";
proc sgplot data=nfx.added_year_month description="Additions heat map";
  heatmapparm x=month_added y=year_added colorresponse=Titles /
              colormodel=(CXFFF1F1 CXF28C90 &movie_col) outline
              outlineattrs=(color=white thickness=2);
  text x=month_added y=year_added text=Titles / textattrs=(size=8pt color=black);
  xaxis display=(nolabel) values=(1 to 12 by 1)
        valuesdisplay=('Jan' 'Feb' 'Mar' 'Apr' 'May' 'Jun' 'Jul' 'Aug' 'Sep' 'Oct' 'Nov' 'Dec');
  yaxis display=(nolabel) values=(2015 to 2021 by 1) reverse;
  gradlegend / title="Titles";
run;

/*===========================================================================
  13  Release-to-Netflix gap
===========================================================================*/
%img(13_release_gap)
%lbl(2.13 Release-to-Netflix gap)
title1 h=14pt "How long after release do titles reach Netflix?";
title2 h=10pt "Years between release and Netflix addition, % within type";
proc sgplot data=nfx.lag_by_type dattrmap=work.type_attr description="Release-to-Netflix gap";
  vbarparm category=lag_band response=Pct / group=type attrid=type
           groupdisplay=cluster grouporder=ascending barwidth=0.8
           datalabel datalabelattrs=(size=7pt);
  xaxis display=(nolabel) discreteorder=data fitpolicy=split;
  yaxis label="% of titles within type" grid offsetmax=0.06;
  keylegend / location=inside position=topright across=1 title="";
run;

/*===========================================================================
  14-15  Top 10 directors and actors
===========================================================================*/
%top_stacked(ds=nfx.top_directors_long, name=14_top_directors, num=2.14,
             ttl=Top 10 directors, sub=%str(Titles directed, split by type))
%top_stacked(ds=nfx.top_actors_long, name=15_top_actors, num=2.15,
             ttl=Top 10 actors, sub=%str(Titles with the actor in the cast, split by type))

title;
footnote;
%charts_off

proc datasets lib=work nolist;
  delete _c0: _med;
quit;
