/*****************************************************************************
 Project : Netflix Movies & TV Shows Analysis
 Program : 06_stats.sas
 Purpose : Four hypothesis tests (alpha = 0.05)
           T1  Is audience mix independent of type?        chi-square, Cramer's V
           T2  Are Indian movies longer than US movies?     t-test, Wilcoxon
           T3  Does movie duration differ by audience?      ANOVA + Tukey, Kruskal-Wallis
           T4  Are newer movies shorter?                    Pearson, Spearman
 Input   : NFX.NETFLIX
 Output  : NFX.STAT_TESTS, charts 16_india_vs_us_duration.png and
           17_duration_by_decade.png
 Author  : Monish Kumar R
*****************************************************************************/

%charts_on
footnote1 j=l h=8pt italic color=gray
  "Source: Netflix Movies and TV Shows (Kaggle, shivamb) - 8,807 titles, added up to Sep 2021";

/*===========================================================================
  T1  Audience mix vs type (Not Rated excluded)
===========================================================================*/
%lbl(3.1 T1 Audience mix vs type - chi-square)
title1 "T1: Is the audience mix independent of type (movie vs TV show)?";
title2 "Chi-square test of independence, Not Rated titles excluded";
proc freq data=nfx.netflix(where=(audience ne 'Not Rated'));
  tables aud_order*type / chisq norow nopercent;
  ods select CrossTabFreqs ChiSq;
  ods output ChiSq=work._t1;
run;

/*===========================================================================
  T2  India vs United States movie duration (primary country)
===========================================================================*/
data work._t2;
  set nfx.netflix(keep=type primary_country duration_min);
  where type = 'Movie' and primary_country in ('India', 'United States')
        and not missing(duration_min);
run;

%lbl(3.2 T2 India vs US movie duration - t-test)
title1 "T2: Are Indian movies longer than US movies?";
title2 "Two-sample t-test on movie duration by primary country (report Satterthwaite)";
proc ttest data=work._t2 plots=none;
  class primary_country;
  var duration_min;
  ods select Statistics TTests Equality;
  ods output Statistics=work._t2s TTests=work._t2t;
run;

%lbl(3.3 T2 Wilcoxon rank-sum test)
title2 "Wilcoxon rank-sum test (non-parametric check)";
proc npar1way data=work._t2 wilcoxon;
  class primary_country;
  var duration_min;
  ods select WilcoxonScores WilcoxonTest;
run;

%img(16_india_vs_us_duration)
%lbl(3.4 T2 Duration box plot India vs US)
title1 h=14pt "Movie duration: India vs United States";
title2 h=10pt "Primary (first listed) country; diamonds show the mean";
proc sgplot data=work._t2 noautolegend description="India vs US movie duration";
  vbox duration_min / category=primary_country fillattrs=(color=&movie_col)
       transparency=0.35 lineattrs=(color=&tv_col) whiskerattrs=(color=&tv_col)
       outlierattrs=(color=gray) meanattrs=(color=&tv_col symbol=diamondfilled size=9)
       medianattrs=(color=&tv_col thickness=2);
  xaxis display=(nolabel) valueattrs=(size=11pt);
  yaxis label="Duration (minutes)" grid;
run;

/*===========================================================================
  T3  Movie duration by audience (Not Rated excluded)
===========================================================================*/
data work._t3;
  set nfx.netflix(keep=type aud_order duration_min);
  where type = 'Movie' and aud_order < 5 and not missing(duration_min);
run;

%lbl(3.5 T3 Duration by audience - ANOVA)
title1 "T3: Does movie duration differ by audience group?";
title2 "One-way ANOVA with Tukey pairwise comparisons";
proc glm data=work._t3 plots=none;
  class aud_order;
  model duration_min = aud_order;
  means aud_order / tukey cldiff;
  ods select OverallANOVA FitStatistics CLDiffs;
  ods output OverallANOVA=work._t3a FitStatistics=work._t3f;
run;
quit;

%lbl(3.6 T3 Kruskal-Wallis test)
title2 "Kruskal-Wallis test (non-parametric check)";
proc npar1way data=work._t3 wilcoxon;
  class aud_order;
  var duration_min;
  ods select KruskalWallisTest;
run;

/*===========================================================================
  T4  Release year vs movie duration
===========================================================================*/
%lbl(3.7 T4 Release year vs duration - correlation)
title1 "T4: Are newer movies shorter?";
title2 "Pearson and Spearman correlation between release year and duration";
proc corr data=nfx.netflix(where=(type='Movie')) pearson spearman nosimple;
  var release_year duration_min;
  ods select PearsonCorr SpearmanCorr;
  ods output PearsonCorr=work._t4p SpearmanCorr=work._t4s;
run;

proc means data=nfx.netflix(where=(type='Movie' and release_year >= 1960)) noprint nway;
  class release_decade;
  var duration_min;
  output out=work._t4d(drop=_type_ _freq_) n=N mean=Mean lclm=LCL uclm=UCL;
run;

data work._t4d;
  set work._t4d;
  length decade $6;
  decade = cats(release_decade, 's');
run;

%img(17_duration_by_decade)
%lbl(3.8 T4 Mean duration by decade)
title1 h=14pt "Mean movie duration by release decade (1960 onward)";
title2 h=10pt "Error bars show 95% confidence intervals; 2020s cover 2020-2021 only";
proc sgplot data=work._t4d noautolegend description="Mean movie duration by decade";
  series x=decade y=Mean / lineattrs=(color=&movie_col thickness=3);
  scatter x=decade y=Mean / yerrorlower=LCL yerrorupper=UCL
          markerattrs=(symbol=circlefilled color=&movie_col size=10)
          errorbarattrs=(color=&tv_col thickness=2)
          datalabel=N datalabelattrs=(size=8pt color=gray);
  xaxis display=(nolabel) discreteorder=data;
  yaxis label="Mean duration (minutes)" grid;
run;
footnote;

/*===========================================================================
  Results summary table
===========================================================================*/
proc sql noprint;
  select Value, Prob format=best12. into :t1_chi trimmed, :t1_p trimmed
    from work._t1 where Statistic = 'Chi-Square';
  select DF into :t1_df trimmed from work._t1 where Statistic = 'Chi-Square';
  select Value into :t1_v trimmed from work._t1 where Statistic like 'Cramer%';

  select Mean into :t2_in trimmed from work._t2s where Class = 'India';
  select Mean into :t2_us trimmed from work._t2s where Class = 'United States';
  select tValue, DF, Probt format=best12. into :t2_t trimmed, :t2_df trimmed, :t2_p trimmed
    from work._t2t where Method = 'Satterthwaite';

  select FValue, ProbF format=best12. into :t3_f trimmed, :t3_p trimmed
    from work._t3a where Source = 'Model';
  select DF into :t3_df1 trimmed from work._t3a where Source = 'Model';
  select DF into :t3_df2 trimmed from work._t3a where Source = 'Error';
  select RSquare into :t3_r2 trimmed from work._t3f;

  select duration_min, Pduration_min format=best12. into :t4_r trimmed, :t4_rp trimmed
    from work._t4p where Variable = 'release_year';
  select duration_min, Pduration_min format=best12. into :t4_s trimmed, :t4_sp trimmed
    from work._t4s where Variable = 'release_year';
quit;

data nfx.stat_tests(label="Hypothesis test results (alpha = 0.05)");
  length Test $4 Question $50 Method $55 Statistic $45 P_value $10 Effect $40
         Decision $20;
  Test = 'T1'; Question = 'Is audience mix independent of type?';
    Method = "Chi-square test of independence";
    Statistic = 'Chi-sq = ' || strip(put(&t1_chi, 8.1)) || ', df = ' || "&t1_df";
    P_value = put(&t1_p, pvalue6.4);
    Effect = "Cramer's V = " || strip(put(&t1_v, 6.3));
    Decision = ifc(&t1_p < 0.05, 'Reject H0', 'Do not reject H0'); output;
  Test = 'T2'; Question = 'Are Indian movies longer than US movies?';
    Method = "Welch t-test (Satterthwaite) + Wilcoxon rank-sum";
    Statistic = 't = ' || strip(put(&t2_t, 8.2)) || ', df = ' || strip(put(&t2_df, 8.1));
    P_value = put(&t2_p, pvalue6.4);
    Effect = catx(' ', 'India', put(&t2_in, 6.1), 'vs US', put(&t2_us, 6.1), 'min');
    Decision = ifc(&t2_p < 0.05, 'Reject H0', 'Do not reject H0'); output;
  Test = 'T3'; Question = 'Does movie duration differ by audience?';
    Method = "One-way ANOVA + Tukey; Kruskal-Wallis";
    Statistic = 'F(' || "&t3_df1" || ', ' || "&t3_df2" || ') = ' || strip(put(&t3_f, 8.1));
    P_value = put(&t3_p, pvalue6.4);
    Effect = 'R-square = ' || strip(put(&t3_r2, 6.3));
    Decision = ifc(&t3_p < 0.05, 'Reject H0', 'Do not reject H0'); output;
  Test = 'T4'; Question = 'Are newer movies shorter?';
    Method = "Pearson and Spearman correlation";
    Statistic = 'r = ' || strip(put(&t4_r, 6.3)) || ', rho = ' || strip(put(&t4_s, 6.3));
    P_value = put(max(&t4_rp, &t4_sp), pvalue6.4);
    Effect = 'Weak negative association';
    Decision = ifc(max(&t4_rp, &t4_sp) < 0.05, 'Reject H0', 'Do not reject H0'); output;
  label Question = 'Question' Method = 'Method' Statistic = 'Test statistic'
        P_value = 'p-value' Effect = 'Effect / estimate' Decision = 'Decision (alpha = 0.05)';
run;

%lbl(3.9 Summary of test results)
title1 "Summary of hypothesis tests (alpha = 0.05)";
title2;
proc print data=nfx.stat_tests noobs label;
run;
title;

%charts_off

proc datasets lib=work nolist;
  delete _t1 _t2 _t2s _t2t _t3 _t3a _t3f _t4p _t4s _t4d;
quit;
