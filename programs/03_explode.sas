/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 03_explode.sas
 Purpose : Split the comma-separated columns (country, genre, director, cast)
           into long tables with one row per title per value.
 Input   : NFX.NETFLIX
 Output  : NFX.TITLE_COUNTRY, NFX.TITLE_GENRE, NFX.TITLE_DIRECTOR, NFX.TITLE_CAST
 Author  : Monish Kumar R
*****************************************************************************/

/*---------------------------------------------------------------------------
  %explode
    var=     comma-separated column in NFX.NETFLIX
    out=     output table
    newvar=  name of the single-value column
    len=     length of the new column
    unknown= Y keeps titles with a missing value as one "Unknown" row
---------------------------------------------------------------------------*/
%macro explode(var=, out=, newvar=, len=100, unknown=N, label=);
  %local nrows nvals;

  data &out(keep=show_id type title release_year &newvar
            label="One row per title per &var value");
    set nfx.netflix(keep=show_id type title release_year &var);
    length &newvar $&len;
    _n = countw(&var, ',');
    if _n = 0 then do;
      %if %upcase(&unknown) = Y %then %do;
        &newvar = 'Unknown';
        output;
      %end;
    end;
    else do _i = 1 to _n;
      &newvar = strip(scan(&var, _i, ','));
      if not missing(&newvar) then output;
    end;
    label &newvar = "&label";
  run;

  proc sql noprint;
    select count(*), count(distinct &newvar)
      into :nrows trimmed, :nvals trimmed
      from &out;
  quit;

  %put NOTE: [explode] &out: &nrows rows, &nvals distinct values of &newvar..;
%mend explode;

%explode(var=country,   out=nfx.title_country,  newvar=country_name,  len=60,  unknown=Y, label=Country)
%explode(var=listed_in, out=nfx.title_genre,    newvar=genre,         len=60,  label=Genre)
%explode(var=director,  out=nfx.title_director, newvar=director_name, len=100, label=Director)
%explode(var=cast,      out=nfx.title_cast,     newvar=actor,         len=100, label=Actor)
