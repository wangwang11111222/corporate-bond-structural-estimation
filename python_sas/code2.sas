libname perm 'E:\CorporateBondDataAnalysis2024\data';

proc sql;
    create table summary as
    select riskLessPrincipal,
           mean(spread) as Mean_Spread,
           median(spread) as Median_Spread
    from perm.roundtripspread
    group by riskLessPrincipal;
quit;

/* Export the summary table to Excel */
proc export data=summary
    outfile="E:\CorporateBondDataAnalysis2024\data\spread_summary.xlsx"
    dbms=xlsx
    replace;
run;

proc sort data=perm.roundtripspread;
by riskLessPrincipal;
run;



proc univariate data=perm.roundtripspread;
    var spread;
    by riskLessPrincipal;  /* Ensuring that the statistics are calculated for each group */
    output out=summary2 pctlpre=P_ pctlpts=25 50 75 100;  /* Percentiles */
run;

/* Export the summary table to Excel */
proc export data=summary2
    outfile="E:\CorporateBondDataAnalysis2024\data\spread_summary2.xlsx"
    dbms=xlsx
    replace;
run;
