/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 01_import.sas
 Purpose : Read netflix_titles.csv with a DATA step (explicit lengths, dates
           and durations kept as text) and run basic import checks.
           Downloads a public copy of the CSV if it is not in data/.
 Input   : &root/data/netflix_titles.csv
 Output  : NFX.NETFLIX_RAW
 Author  : Monish Kumar R
*****************************************************************************/

/*---------------------------------------------------------------------------
  Get the raw file if it has not been uploaded
---------------------------------------------------------------------------*/
%macro get_raw;
  %if %sysfunc(fileexist(&rawfile)) = 0 %then %do;
    %put NOTE: [01_import] &rawfile not found - downloading public copy.;
    filename _raw "&rawfile";
    proc http
      url="https://huggingface.co/datasets/hugginglearners/netflix-shows/resolve/main/netflix_titles.csv"
      method="GET" out=_raw;
    run;
    %put NOTE: [01_import] PROC HTTP status code = &SYS_PROCHTTP_STATUS_CODE;
    filename _raw clear;
  %end;
  %else %put NOTE: [01_import] Using existing file &rawfile;
%mend get_raw;
%get_raw

/*---------------------------------------------------------------------------
  Import
---------------------------------------------------------------------------*/
data nfx.netflix_raw(label="Netflix titles - raw import");
  infile "&rawfile" dsd firstobs=2 truncover lrecl=32767 encoding="utf-8";

  length show_id      $8
         type         $10
         title        $150
         director     $300
         cast         $1000
         country      $200
         date_added_c $30
         release_year 8
         rating       $10
         duration_c   $12
         listed_in    $100
         description  $400;

  input show_id type title director cast country date_added_c
        release_year rating duration_c listed_in description;

  /* the file has CRLF line ends: remove the carriage return from the last field */
  description = compress(description, '0D'x);

  label show_id      = 'Show ID'
        type         = 'Type'
        title        = 'Title'
        director     = 'Director(s)'
        cast         = 'Cast'
        country      = 'Country(ies)'
        date_added_c = 'Date added to Netflix (text)'
        release_year = 'Release year'
        rating       = 'Maturity rating'
        duration_c   = 'Duration (text)'
        listed_in    = 'Genres (listed in)'
        description  = 'Description';
run;

/*---------------------------------------------------------------------------
  Import checks
---------------------------------------------------------------------------*/
proc sql noprint;
  select count(*), count(distinct show_id)
    into :n_rows trimmed, :n_ids trimmed
    from nfx.netflix_raw;
quit;

%put NOTE: [01_import] Rows read = &n_rows (expected 8807). Distinct show_id = &n_ids..;

title "Import check: titles by type";
proc freq data=nfx.netflix_raw;
  tables type / nocum;
run;

title "Import check: variables in NFX.NETFLIX_RAW";
proc contents data=nfx.netflix_raw varnum;
  ods select position;
run;
title;
