/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 02_clean.sas
 Purpose : Missing-value profile, cleaning and feature derivation,
           duplicate check and a cleaning log.
 Input   : NFX.NETFLIX_RAW
 Output  : NFX.MISSING_PROFILE, NFX.NETFLIX, NFX.DUPLICATES, NFX.CLEANING_LOG
 Author  : Monish Kumar R
*****************************************************************************/

/*---------------------------------------------------------------------------
  1. Missing-value profile of the raw data
---------------------------------------------------------------------------*/
data nfx.missing_profile(keep=field n_missing pct_missing
                         label="Missing-value profile of the raw data");
  set nfx.netflix_raw end=eof;
  length field $32;
  array c{*} $ show_id type title director cast country date_added_c
               rating duration_c listed_in description;
  array nm{11} _temporary_ (11*0);
  retain n_ry 0;

  do _i = 1 to dim(c);
    if missing(c{_i}) then nm{_i} + 1;
  end;
  if missing(release_year) then n_ry + 1;

  if eof then do;
    do _i = 1 to dim(c);
      field       = prxchange('s/_c$//', 1, trim(vname(c{_i})));
      n_missing   = nm{_i};
      pct_missing = nm{_i} / _n_;
      output;
      if field = 'date_added' then do;      /* keep column order of the CSV */
        field = 'release_year'; n_missing = n_ry; pct_missing = n_ry / _n_; output;
      end;
    end;
  end;

  format pct_missing percent8.1;
  label field = 'Field' n_missing = 'N missing' pct_missing = '% missing';
run;

title "Missing-value profile (raw data)";
proc print data=nfx.missing_profile noobs label;
run;
title;

/*---------------------------------------------------------------------------
  2. Clean and derive
---------------------------------------------------------------------------*/
data nfx.netflix(label="Netflix titles - cleaned, one row per title");
  set nfx.netflix_raw;

  length date_added year_added month_added 8 month_name $9 content_lag 8
         duration_min seasons 8 audience $11 aud_order 8
         primary_country primary_genre $60
         n_countries n_genres n_cast 8
         has_director has_cast has_country 8
         release_decade 8 rating_fixed 8;

  /* trim and collapse repeated blanks in every text field */
  array tx{*} $ show_id type title director cast country date_added_c
                rating duration_c listed_in description;
  do _i = 1 to dim(tx);
    tx{_i} = compbl(strip(tx{_i}));
  end;

  /* 3 rows have the duration ("74 min") shifted into RATING: move it back */
  rating_fixed = 0;
  if missing(duration_c) and prxmatch('/^\d+ min$/', strip(rating)) then do;
    duration_c   = rating;
    rating       = ' ';
    rating_fixed = 1;
  end;

  /* "September 25, 2021" -> SAS date */
  date_added = .;
  if not missing(date_added_c) then do;
    _mpos = index('JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC',
                  upcase(substr(scan(date_added_c, 1, ' ,'), 1, 3)));
    _day  = input(scan(date_added_c, 2, ' ,'), ?? 8.);
    _year = input(scan(date_added_c, 3, ' ,'), ?? 8.);
    if _mpos > 0 and nmiss(_day, _year) = 0 then
      date_added = mdy((_mpos + 2) / 3, _day, _year);
  end;

  if not missing(date_added) then do;
    year_added  = year(date_added);
    month_added = month(date_added);
    month_name  = strip(put(date_added, monname9.));
    content_lag = year_added - release_year;
  end;

  /* duration: minutes for movies, seasons for TV shows */
  if type = 'Movie' then
    duration_min = input(scan(duration_c, 1, ' '), ?? 8.);
  else if type = 'TV Show' then
    seasons = input(scan(duration_c, 1, ' '), ?? 8.);

  /* audience groups from the maturity rating */
  select (rating);
    when ('TV-Y', 'TV-G', 'G')                     audience = 'Little Kids';
    when ('TV-Y7', 'TV-Y7-FV', 'PG', 'TV-PG')       audience = 'Older Kids';
    when ('PG-13', 'TV-14')                        audience = 'Teens';
    when ('R', 'NC-17', 'TV-MA')                   audience = 'Adults';
    otherwise                                      audience = 'Not Rated';
  end;
  aud_order = input(put(audience, $audord.), 8.);

  /* country, genre and cast features */
  primary_country = strip(scan(country, 1, ','));
  if missing(primary_country) then primary_country = 'Unknown';
  primary_genre   = strip(scan(listed_in, 1, ','));

  n_countries = countw(country,   ',');
  n_genres    = countw(listed_in, ',');
  n_cast      = countw(cast,      ',');

  has_director = not missing(director);
  has_cast     = not missing(cast);
  has_country  = not missing(country);

  release_decade = floor(release_year / 10) * 10;

  format date_added date9. aud_order audn. content_lag 8.;

  label date_added      = 'Date added to Netflix'
        year_added      = 'Year added'
        month_added     = 'Month added (number)'
        month_name      = 'Month added'
        content_lag     = 'Years from release to Netflix'
        duration_min    = 'Movie duration (min)'
        seasons         = 'TV seasons'
        audience        = 'Audience group'
        aud_order       = 'Audience group (ordered)'
        primary_country = 'Primary (first listed) country'
        primary_genre   = 'Primary (first listed) genre'
        n_countries     = 'Number of countries'
        n_genres        = 'Number of genres'
        n_cast          = 'Number of cast members'
        has_director    = 'Has director (1/0)'
        has_cast        = 'Has cast (1/0)'
        has_country     = 'Has country (1/0)'
        release_decade  = 'Release decade'
        rating_fixed    = 'Rating/duration shift fixed (1/0)';

  drop _: ;
run;

/*---------------------------------------------------------------------------
  3. Duplicate check on type + title + release year
---------------------------------------------------------------------------*/
proc sort data=nfx.netflix out=work._nodup nodupkey dupout=nfx.duplicates;
  by type title release_year;
run;

/*---------------------------------------------------------------------------
  4. Cleaning log
---------------------------------------------------------------------------*/
proc sql noprint;
  select count(*) into :c_raw   trimmed from nfx.netflix_raw;
  select count(*) into :c_final trimmed from nfx.netflix;
  select sum(rating_fixed),
         sum(not missing(date_added)),  sum(missing(date_added)),
         sum(not missing(duration_min)), sum(not missing(seasons)),
         sum(audience = 'Not Rated'),   sum(primary_country = 'Unknown')
    into :c_shift trimmed, :c_date trimmed, :c_nodate trimmed,
         :c_dur trimmed,   :c_seas trimmed, :c_nr trimmed, :c_unk trimmed
    from nfx.netflix;
  select count(*) into :c_dups  trimmed from nfx.duplicates;
quit;

data nfx.cleaning_log(label="Cleaning log");
  length step 8 action $45 detail $95 rows 8;
  step = 1; action = 'Import CSV';
    detail = 'DATA step read, explicit lengths, UTF-8, CR stripped from last field';
    rows = &c_raw;  output;
  step = 2; action = 'Trim and collapse blanks';
    detail = 'STRIP + COMPBL on all 11 text fields (leading, trailing and double spaces)';
    rows = &c_raw;  output;
  step = 3; action = 'Fix rating/duration shift';
    detail = 'Duration found in RATING moved back to DURATION, rating blanked, flag set';
    rows = &c_shift; output;
  step = 4; action = 'Parse date_added';
    detail = "Text to SAS date with SCAN/INDEX + MDY (&c_nodate rows have no date)";
    rows = &c_date; output;
  step = 5; action = 'Movie duration in minutes';
    detail = 'INPUT(?? ) on the number before "min"';
    rows = &c_dur;  output;
  step = 6; action = 'TV seasons';
    detail = 'INPUT(?? ) on the number before "Season(s)"';
    rows = &c_seas; output;
  step = 7; action = 'Audience group from rating';
    detail = "Little Kids / Older Kids / Teens / Adults; &c_nr rows Not Rated";
    rows = &c_final; output;
  step = 8; action = 'Primary country';
    detail = 'First listed country; "Unknown" when country is missing';
    rows = &c_unk;  output;
  step = 9; action = 'Duplicate check';
    detail = 'NODUPKEY on type + title + release_year (DUPOUT=NFX.DUPLICATES)';
    rows = &c_dups; output;
  step = 10; action = 'Final cleaned table';
    detail = 'NFX.NETFLIX - one row per title';
    rows = &c_final; output;
  format rows comma9.;
  label step = 'Step' action = 'Action' detail = 'Detail' rows = 'Rows';
run;

title "Cleaning log";
proc print data=nfx.cleaning_log noobs label;
run;
title;

proc datasets lib=work nolist;
  delete _nodup;
quit;

%put NOTE: [02_clean] Rows=&c_final  rating shifts fixed=&c_shift  dates parsed=&c_date  duplicates=&c_dups;
