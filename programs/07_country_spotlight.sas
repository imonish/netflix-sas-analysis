/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 07_country_spotlight.sas
 Purpose : %country_spotlight(country=, n=) - a one-country profile:
           summary, top genres chart, top actors and directors, and titles
           added per year chart. Uses %topn from 04_eda.sas.
 Input   : NFX.NETFLIX, NFX.TITLE_COUNTRY, NFX.TITLE_GENRE,
           NFX.TITLE_DIRECTOR, NFX.TITLE_CAST
 Output  : printed tables; charts 18_<country>_top_genres.png and
           19_<country>_added_per_year.png
 Author  : Monish Kumar R
 Usage   : %country_spotlight(country=India, n=10)
*****************************************************************************/

%macro country_spotlight(country=India, n=10);
  %local cnt slug;

  /* titles listing this country anywhere in their country field */
  proc sql noprint;
    create table work._cs_titles as
      select *
      from nfx.netflix
      where show_id in (select show_id from nfx.title_country
                        where upcase(country_name) = upcase("&country"));
    select count(*) into :cnt trimmed from work._cs_titles;
  quit;

  %if &cnt = 0 %then %do;
    %put WARNING: [country_spotlight] No titles found for country=&country - nothing produced.;
    proc datasets lib=work nolist; delete _cs_titles; quit;
    %return;
  %end;

  %let slug = %sysfunc(prxchange(s/[^a-z0-9]+/_/, -1, %lowcase(&country)));
  %put NOTE: [country_spotlight] &country: &cnt titles.;

  /*-----------------------------------------------------------------------
    Summary
  -----------------------------------------------------------------------*/
  proc means data=work._cs_titles noprint;
    var release_year;
    output out=work._cs_med(keep=med_ry) median=med_ry;
  run;

  proc sql noprint;
    create table work._cs_summary as
      select count(*)                         as titles,
             sum(type = 'Movie')              as movies,
             sum(type = 'TV Show')            as tv_shows,
             mean(case when type = 'Movie' then duration_min end) as avg_len,
             min(year_added)                  as first_added,
             max(year_added)                  as last_added
      from work._cs_titles;
  quit;

  data work._cs_overview;
    merge work._cs_summary work._cs_med;
    length Metric $40 Value $30;
    Metric = 'Titles';                   Value = strip(put(titles, comma9.));       output;
    Metric = 'Movies';                   Value = catx(' ', put(movies, comma9.),
                                           cats('(', put(movies / titles, percent8.1), ')')); output;
    Metric = 'TV shows';                 Value = catx(' ', put(tv_shows, comma9.),
                                           cats('(', put(tv_shows / titles, percent8.1), ')')); output;
    Metric = 'Average movie length';     Value = catx(' ', put(avg_len, 8.1), 'min');   output;
    Metric = 'Median release year';      Value = strip(put(med_ry, 8.));                output;
    Metric = 'Years titles were added';  Value = catx(' to ', first_added, last_added); output;
    keep Metric Value;
  run;

  %lbl(4.1 &country - summary)
  title1 "Country spotlight: &country";
  title2 "Titles that list &country as a production country (co-productions included)";
  proc print data=work._cs_overview noobs label;
  run;

  /*-----------------------------------------------------------------------
    Top genres
  -----------------------------------------------------------------------*/
  proc sql;
    create table work._cs_genre as
      select g.* from nfx.title_genre as g
      where g.show_id in (select show_id from work._cs_titles);
    create table work._cs_dir as
      select d.* from nfx.title_director as d
      where d.show_id in (select show_id from work._cs_titles);
    create table work._cs_cast as
      select c.* from nfx.title_cast as c
      where c.show_id in (select show_id from work._cs_titles);
  quit;

  %topn(in=work._cs_genre, var=genre,         n=&n, out=work._cs_topgenre, label=Genre)
  %topn(in=work._cs_cast,  var=actor,         n=&n, out=work._cs_topactor, label=Actor)
  %topn(in=work._cs_dir,   var=director_name, n=&n, out=work._cs_topdir,   label=Director)

  %charts_on
  footnote1 j=l h=8pt italic color=gray
    "Source: Netflix Movies and TV Shows (Kaggle, shivamb) - titles added up to Sep 2021";

  %img(18_&slug._top_genres)
  %lbl(4.2 &country - top genres)
  title1 h=14pt "&country: top &n genres";
  title2 h=10pt "Titles in each genre, split by type";
  proc sgplot data=work._cs_topgenre_long dattrmap=work.type_attr
              description="&country top genres";
    hbarparm category=value response=count / group=type attrid=type
             groupdisplay=stack grouporder=ascending barwidth=0.7 name="bars";
    text y=value x=label_x text=label_x / position=right textattrs=(size=9pt);
    yaxis display=(nolabel) discreteorder=data;
    xaxis label="Titles" grid offsetmax=0.06;
    keylegend "bars" / location=inside position=bottomright across=1 title="";
  run;

  /*-----------------------------------------------------------------------
    Top actors and directors
  -----------------------------------------------------------------------*/
  %lbl(4.3 &country - top actors)
  title1 "&country: top &n actors";
  title2;
  proc print data=work._cs_topactor noobs label;
    var rank value Titles Movies TV_Shows;
  run;

  %lbl(4.4 &country - top directors)
  title1 "&country: top &n directors";
  proc print data=work._cs_topdir noobs label;
    var rank value Titles Movies TV_Shows;
  run;

  /*-----------------------------------------------------------------------
    Titles added per year
  -----------------------------------------------------------------------*/
  %img(19_&slug._added_per_year)
  %lbl(4.5 &country - titles added per year)
  title1 h=14pt "&country: titles added to Netflix per year";
  title2 h=10pt "Stacked by type";
  proc sgplot data=work._cs_titles(where=(not missing(year_added)))
              dattrmap=work.type_attr description="&country titles added per year";
    vbar year_added / group=type attrid=type groupdisplay=stack grouporder=ascending
         barwidth=0.75;
    xaxis display=(nolabel);
    yaxis label="Titles added" grid;
    keylegend / location=inside position=topleft across=1 title="";
  run;

  title;
  footnote;
  %charts_off

  /* clean up */
  proc datasets lib=work nolist;
    delete _cs_: ;
  quit;
%mend country_spotlight;
