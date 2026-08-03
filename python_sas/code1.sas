filename csvFile 'E:\CorporateBondDataAnalysis2024\data\RoundtripSpread20100101-20121031.csv';
libname perm 'E:\CorporateBondDataAnalysis2024\data';

proc import datafile=csvFile
    out=perm.roundtripspread
    dbms=csv
    replace;
    guessingrows=1000;
run;


data perm.roundtripspread;
set perm.roundtripspread;
riskLessPrincipal=0;
if BuyTransactionDate=STRD_EXCTN_DT && SENTRD_VOL_QT=ENTRD_VOL_QT and abs(TRD_EXCTN_TM-STRD_EXCTN_TM)<120 then
riskLessPrincipal=1;
run;


data perm.RisklessPrincipal;
set perm.roundtripspread;
keep FirstId SFirstId riskLessPrincipal;
run; 

proc export data=perm.RisklessPrincipal
    outfile='E:\CorporateBondDataAnalysis2024\data\risklessprincipal.csv'
    dbms=csv
    replace;
run;
