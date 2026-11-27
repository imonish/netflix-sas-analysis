/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 04_eda.sas
 Purpose : Exploratory summary tables (catalogue overview, trends, audience,
           ratings, durations, seasons, top-N lists, additions calendar,
           release-to-Netflix gap). Defines the %topn macro.
 Input   : NFX.NETFLIX, NFX.TITLE_COUNTRY, NFX.TITLE_GENRE,
           NFX.TITLE_DIRECTOR, NFX.TITLE_CAST
 Output  : NFX.OVERVIEW, NFX.ADDED_BY_YEAR, NFX.BY_RELEASE_YEAR,
           NFX.AUDIENCE_MIX, NFX.RATING_COUNTS, NFX.MOVIE_DUR_STATS,
           NFX.TV_SEASONS, NFX.TOP_COUNTRIES, NFX.TOP_MOVIE_GENRES,
           NFX.TOP_TV_GENRES, NFX.TOP_DIRECTORS, NFX.TOP_ACTORS (+ _LONG),
           NFX.ADDED_YEAR_MONTH, NFX.LAG_BY_TYPE, NFX.LAG_MEDIAN
 Author  : Monish Kumar R
*****************************************************************************/

/*---------------------------------------------------------------------------
  %topn: top-N values of a column with Titles / Movies / TV_Shows counts
         plus a long (value x type) version &out._long for stacked bars.
         Ranking is done with a DATA step (OBS=) so PROC SQL OUTOBS=
         never writes a warning.
---------------------------------------------------------------------------*/
%macro topn(in=, var=, n=10, where=1, out=, label=Value);
  proc sql;
    create table work._tn_all as
      select &var                as value    length=100 label="&label",
             count(*)            as Titles   label="Titles",
             sum(type='Movie')   as Movies   label="Movies",
             sum(type='TV Show') as TV_Shows label="TV shows"
      from &in
      where &where
      group by &var
      order by Titles desc, value;
  quit;

  data &out(label="Top &n by &label");
    set work._tn_all(obs=&n);
    rank = _n_;
    label rank = 'Rank';
  run;

  data &out._long(keep=rank value type count titles label_x);
    set &out;
    length type $10;
    type = 'Movie';   count = Movies;   label_x = .;      output;
    type = 'TV Show'; count = TV_Shows; label_x = Titles; output;
    label count = 'Titles' label_x = 'Total titles';
  run;

  proc datasets lib=work nolist;
    delete _tn_all;
  quit;
%mend topn;

/*===========================================================================
  1. Catalogue overview
===========================================================================*/
proc sql noprint;
  select count(*), sum(type='Movie'), sum(type='TV Show'),
         min(date_added) format=best12., max(date_added) format=best12., min(release_year), max(release_year)
    into :o_all trimmed, :o_mov trimmed, :o_tv trimmed,
         :o_dmin trimmed, :o_dmax trimmed, :o_rmin trimmed, :o_rmax trimmed
    from nfx.netflix;
  select count(distinct country_name) into :o_ctry trimmed
    from nfx.title_country where country_name ne 'Unknown';
  select count(distinct genre)         into :o_gen trimmed from nfx.title_genre;
  select count(distinct director_name) into :o_dir trimmed from nfx.title_director;
  select count(distinct actor)         into :o_act trimmed from nfx.title_cast;
quit;

data nfx.overview(label="Catalogue overview");
  length Metric $40 Value $40;
  Metric = 'Titles';               Value = strip(put(&o_all, comma9.)); output;
  Metric = 'Movies';               Value = catx(' ', put(&o_mov, comma9.),
                                         cats('(', put(&o_mov / &o_all, percent8.1), ')')); output;
  Metric = 'TV shows';             Value = catx(' ', put(&o_tv, comma9.),
                                         cats('(', put(&o_tv / &o_all, percent8.1), ')')); output;
  Metric = 'Countries';            Value = strip(put(&o_ctry, comma9.)); output;
  Metric = 'Genres';               Value = strip(put(&o_gen, comma9.));  output;
  Metric = 'Directors';            Value = strip(put(&o_dir, comma9.));  output;
  Metric = 'Actors';               Value = strip(put(&o_act, comma9.));  output;
  Metric = 'Release years';        Value = catx(' to ', "&o_rmin", "&o_rmax"); output;
  Metric = 'Added to Netflix';     Value = catx(' to ', put(&o_dmin, date9.),
                                                         put(&o_dmax, date9.)); output;
run;

%lbl(1.1 Catalogue overview)
title "Catalogue overview";
proc print data=nfx.overview noobs label;
run;

/*===========================================================================
  2. Titles added per year by type
===========================================================================*/
proc sql;
  create table nfx.added_by_year(label="Titles added to Netflix per year") as
    select year_added,
           sum(type='Movie')   as Movies   label='Movies',
           sum(type='TV Show') as TV_Shows label='TV shows',
           count(*)            as Total    label='Total'
    from nfx.netflix
    where not missing(year_added)
    group by year_added
    order by year_added;
quit;

%lbl(1.2 Titles added per year)
title "Titles added to Netflix per year";
proc print data=nfx.added_by_year noobs label;
  sum Movies TV_Shows Total;
run;

/*===========================================================================
  3. Titles by release year (table printed by decade)
===========================================================================*/
proc sql;
  create table nfx.by_release_year(label="Titles by release year") as
    select release_year,
           sum(type='Movie')   as Movies   label='Movies',
           sum(type='TV Show') as TV_Shows label='TV shows',
           count(*)            as Total    label='Total'
    from nfx.netflix
    group by release_year
    order by release_year;

  create table work.by_decade as
    select release_decade,
           sum(type='Movie')   as Movies   label='Movies',
           sum(type='TV Show') as TV_Shows label='TV shows',
           count(*)            as Total    label='Total',
           calculated Total / &o_all as Share label='Share of catalogue' format=percent8.1
    from nfx.netflix
    group by release_decade
    order by release_decade;
quit;

%lbl(1.3 Titles by release decade)
title "Titles by release decade";
proc print data=work.by_decade noobs label;
run;

/*===========================================================================
  4. Audience mix within each type (%)
===========================================================================*/
proc sql;
  create table nfx.audience_mix(label="Audience mix within each type") as
    select a.type, a.aud_order, a.audience,
           count(*) as Titles label='Titles',
           calculated Titles / b.n as Pct label='% of type' format=percent8.1
    from nfx.netflix as a
         inner join
         (select type, count(*) as n from nfx.netflix group by type) as b
         on a.type = b.type
    group by a.type, a.aud_order, a.audience, b.n
    order by a.aud_order, a.type;
quit;

%lbl(1.4 Audience mix within each type)
title "Audience mix within each type";
proc tabulate data=nfx.netflix;
  class type aud_order;
  table aud_order='Audience' all='Total',
        type=''*(n='Titles'*f=comma8. colpctn='% of type'*f=8.1);
run;

/*===========================================================================
  5. Counts by maturity rating
===========================================================================*/
proc sql;
  create table nfx.rating_counts(label="Titles by maturity rating") as
    select case when missing(rating) then '(missing)' else rating end as rating_grp
             length=10 label='Rating',
           sum(type='Movie')   as Movies   label='Movies',
           sum(type='TV Show') as TV_Shows label='TV shows',
           count(*)            as Total    label='Total'
    from nfx.netflix
    group by calculated rating_grp
    order by Total desc, rating_grp;
quit;

%lbl(1.5 Titles by maturity rating)
title "Titles by maturity rating";
proc print data=nfx.rating_counts noobs label;
run;

/*===========================================================================
  6. Movie duration by audience (PROC MEANS)
===========================================================================*/
%lbl(1.6 Movie duration by audience)
title "Movie duration (minutes) by audience group";
proc means data=nfx.netflix(where=(type='Movie')) n mean std q1 median q3 min max
           maxdec=1 nonobs;
  class aud_order;
  var duration_min;
  output out=nfx.movie_dur_stats(drop=_type_ _freq_ label="Movie duration by audience")
         n=N mean=Mean std=SD q1=Q1 median=Median q3=Q3 min=Min max=Max;
run;

/*===========================================================================
  7. TV seasons distribution
===========================================================================*/
proc sql;
  create table nfx.tv_seasons(label="TV shows by number of seasons") as
    select case when seasons >= 5 then '5+' else strip(put(seasons, 1.)) end
             as season_band length=3 label='Seasons',
           count(*) as Titles label='TV shows',
           calculated Titles / (select count(*) from nfx.netflix where type='TV Show')
             as Pct label='% of TV shows' format=percent8.1
    from nfx.netflix
    where type = 'TV Show' and not missing(seasons)
    group by calculated season_band
    order by season_band;
quit;

%lbl(1.7 TV seasons distribution)
title "TV shows by number of seasons";
proc print data=nfx.tv_seasons noobs label;
run;

/*===========================================================================
  8. Top-10 lists
===========================================================================*/
%topn(in=nfx.title_country, var=country_name, where=%str(country_name ne 'Unknown'),
      out=nfx.top_countries, label=Country)
%topn(in=nfx.title_genre, var=genre, where=%str(type='Movie'),
      out=nfx.top_movie_genres, label=Movie genre)
%topn(in=nfx.title_genre, var=genre, where=%str(type='TV Show'),
      out=nfx.top_tv_genres, label=TV genre)
%topn(in=nfx.title_director, var=director_name, out=nfx.top_directors, label=Director)
%topn(in=nfx.title_cast, var=actor, out=nfx.top_actors, label=Actor)

%macro print_top(ds=, ttl=, num=);
  %lbl(&num &ttl)
  title "&ttl";
  proc print data=&ds noobs label;
    var rank value Titles Movies TV_Shows;
  run;
%mend print_top;

%print_top(ds=nfx.top_countries,    ttl=Top 10 countries,    num=1.8)
%print_top(ds=nfx.top_movie_genres, ttl=Top 10 movie genres, num=1.9)
%print_top(ds=nfx.top_tv_genres,    ttl=Top 10 TV genres,    num=1.10)
%print_top(ds=nfx.top_directors,    ttl=Top 10 directors,    num=1.11)
%print_top(ds=nfx.top_actors,       ttl=Top 10 actors,       num=1.12)

/*===========================================================================
  9. Additions calendar: year x month (2015+)
===========================================================================*/
proc sql;
  create table nfx.added_year_month(label="Titles added by year and month, 2015+") as
    select year_added, month_added format=monf., count(*) as Titles label='Titles'
    from nfx.netflix
    where year_added >= 2015
    group by year_added, month_added
    order by year_added, month_added;
quit;

%lbl(1.13 Titles added by year and month)
title "Titles added by year and month (2015 onward)";
proc tabulate data=nfx.netflix(where=(year_added >= 2015));
  class year_added month_added;
  format month_added monf.;
  table year_added='Year', month_added='Month'*n=''*f=5. all='Total'*n=''*f=6.
        / misstext='0';
run;

/*===========================================================================
  10. Release-to-Netflix gap by type
===========================================================================*/
proc sql;
  create table nfx.lag_by_type(label="Years from release to Netflix, by type") as
    select a.type,
           min(a.content_lag) as lag_order label='Band order',
           put(a.content_lag, lagf.) as lag_band length=20 label='Years from release to Netflix',
           count(*) as Titles label='Titles',
           calculated Titles / b.n as Pct label='% of type' format=percent8.1
    from nfx.netflix as a
         inner join
         (select type, count(*) as n from nfx.netflix
            where not missing(content_lag) group by type) as b
         on a.type = b.type
    where not missing(a.content_lag)
    group by a.type, calculated lag_band, b.n
    order by lag_order, a.type;
quit;

proc means data=nfx.netflix noprint nway;
  class type;
  var content_lag;
  output out=nfx.lag_median(drop=_type_ _freq_ label="Release-to-Netflix gap summary")
         n=N mean=Mean median=Median;
run;

%lbl(1.14 Release-to-Netflix gap)
title "Years between release and Netflix addition, by type";
proc tabulate data=nfx.netflix(where=(not missing(content_lag)));
  class type content_lag;
  format content_lag lagf.;
  table content_lag='Years from release to Netflix' all='Total',
        type=''*(n='Titles'*f=comma8. colpctn='% of type'*f=8.1)
        / misstext='0';
run;

%lbl(1.15 Release-to-Netflix gap - median by type)
title "Release-to-Netflix gap: median years by type";
proc print data=nfx.lag_median noobs label;
  format Mean 8.1;
run;
title;
