libname perm 'E:\CorporateBondDataAnalysis2024\data';

data roundtripspread;
    set perm.roundtripspread;
run;

data rp;
    set roundtripspread;
    if riskLessPrincipal = 1;
run;

data nrp;
    set roundtripspread;
    if riskLessPrincipal = 0;
run;

/* Calculate frequency for rp */
proc freq data=rp;
    tables PairType / out=rpFreqOut (drop=percent);
run;

/* Calculate total count for rp */
proc sql noprint;
    select sum(count) into :total_count_rp
    from rpFreqOut;
quit;

/* Calculate percentage for rp */
data rpFreqOut;
    set rpFreqOut;
    TotalCount = &total_count_rp;
    Percentage = round((count / &total_count_rp) * 100, 0.01);
run;

data perm.rpReq;
    set rpFreqOut;
run;

/* Calculate frequency for nrp */
proc freq data=nrp;
    tables PairType / out=nrpFreqOut (drop=percent);
run;

/* Calculate total count for nrp */
proc sql noprint;
    select sum(count) into :total_count_nrp
    from nrpFreqOut;
quit;

/* Calculate percentage for nrp */
data nrpFreqOut;
    set nrpFreqOut;
    TotalCount = &total_count_nrp;
    Percentage = round((count / &total_count_nrp) * 100, 0.01);
run;

data perm.nrpReq;
    set nrpFreqOut;
run;

/* Export the results to Excel */
proc export data=perm.rpReq
    outfile='E:\CorporateBondDataAnalysis2024\output_rp.xlsx'
    dbms=xlsx
    replace;
    sheet='rp_PairType_Statistics';
run;

proc export data=perm.nrpReq
    outfile='E:\CorporateBondDataAnalysis2024\output_nrp.xlsx'
    dbms=xlsx
    replace;
    sheet='nrp_PairType_Statistics';
run;
