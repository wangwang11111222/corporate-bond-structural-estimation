%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
%   Title: spreads_all_eigenvector_rev
%   Author: Evan Dudley
%   Date: 2/27/2024
%
%   Description: This file imports roundtrip spreads as well as normalized
%   eigenvector. It formats and filters the file and saves it as mat file
%   for structural estimation.
%
%   Input: roundtripspreads_fisd.csv, centrality_raw.mat
%   Output: spreads_all_eigenvector_rev.mat
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Import processed TRACE data with roundtrip spreads
clear all

% Read in revised roundtrip data table
T0 = readtable('roundtripspreads_fisd.csv');
T0 = renamevars(T0,{'DecileBrokerDealerTradingVolume'},{'DecDealerVolume'});
T0 = removevars(T0,{'closeness'});

BuyDate = num2str(T0.BuyTransactionDate, '%d');
T0.TranDate = datetime(BuyDate,'InputFormat','yyyyMMdd');
T0.TranDateYear = year(T0.TranDate);
T0.TranDateQuarter = quarter(T0.TranDate);

% Read in measures of centrality by dealer and quarter
load centrality_raw.mat
D1 = removevars(centralitydata,{'quarter'});

%% Perform left join
[T1] = outerjoin(T0,D1,'Keys',{'RPTG_PARTY_ID','TranDateYear','TranDateQuarter'},'Type','Left');
T1 = rmmissing(T1,'DataVariables',{'evector'});

% Clean up and rename variables created from left join
T1 = removevars(T1,{'RPTG_PARTY_ID_D1','TranDateQuarter_D1','TranDateYear_D1'});
T1 = renamevars(T1,{'RPTG_PARTY_ID_T0','TranDateQuarter_T0','TranDateYear_T0'},{'RPTG_PARTY_ID','TranDateQuarter','TranDateYear'});
%clear T1;

%% Define time variables

% Transaction buy date
% BuyDate = num2str(T1.BuyTransactionDate, '%d');
% T1.TranDate = datetime(BuyDate,'InputFormat','yyyyMMdd');
% clear BuyDate;

T1.TranDate.Format = 'yyyy-MM-dd HH:mm:ss';
T1.TranDateTime = T1.TranDate + T1.TRD_EXCTN_TM;
T1.TranDateTime.Format = "yyyy-MM-dd HH:mm:ss";
%T1 = removevars(T1, {'TranDate'});

T1.TranDateMonth = month(T1.TranDateTime);
% T1.TranDateYear = year(T1.TranDateTime);
% T1.TranDateQuarter = quarter(T1.TranDateTime);

% Transaction sell date
SellDate = num2str(T1.STRD_EXCTN_DT, '%d');
T1.SellTranDate = datetime(SellDate,'InputFormat','yyyyMMdd');
clear SellDate;

T1.SellTranDate.Format = 'yyyy-MM-dd HH:mm:ss';
T1.SellTranDateTime = T1.SellTranDate + T1.STRD_EXCTN_TM;
T1.SellTranDateTime.Format = "yyyy-MM-dd HH:mm:ss";
T1 = removevars(T1, {'SellTranDate'});

%% Identify Riskless Principal Trades (RPT)

% Note: buyer and seller ID comparison takes into account whether reporting
% ID is the buyer or seller.
timediff = T1.SellTranDateTime - T1.TranDateTime;
timediffmin = minutes(timediff);
abstimediff = abs(timediffmin);
d_equal = (string(T1.RPTG_PARTY_ID) == string(T1.Sseller) & string(T1.RPT_SIDE_CD) == 'B') | (string(T1.CNTRA_PARTY_ID) == string(T1.Sseller) & string(T1.RPT_SIDE_CD) == 'S');
rptMatlab = (abstimediff <= 1 & T1.SENTRD_VOL_QT == T1.ENTRD_VOL_QT & d_equal==1);

T1.timediff = timediff;
T1.rptMatlab = rptMatlab;
T1.d_equal = d_equal;

% Check RPTs determination
check_RPT = table(rptMatlab,T1.RPTG_PARTY_ID, T1.CNTRA_PARTY_ID, T1.Sseller, T1.SENTRD_VOL_QT, T1.ENTRD_VOL_QT, timediff, timediffmin, abstimediff, d_equal);


%% Define maturity date variable

% Define date variables
intdate = num2str(T1.maturity, '%d');
T1.MatDate = datetime(intdate,'InputFormat','yyyyMMdd');
clear intdate;


%% Read in measures of centrality by dealer and quarter
% load centrality_raw.mat
% D1 = removevars(centralitydata,{'quarter'});
% 
% % Perform left join
% [T1,ileft,iright] = outerjoin(T0,D1,'Type','left');
% 
% %clear T0 D1 centralitydata;
% 
% % Remove rows with missing values of evector
% T2 = rmmissing(T1,'DataVariables',{'evector'});
% 
% % Clean up and rename variables created from left join
% T2 = removevars(T2,{'RPTG_PARTY_ID_D1','TranDateQuarter_D1','TranDateYear_D1'});
% T2 = renamevars(T2,{'RPTG_PARTY_ID_T0','TranDateQuarter_T0','TranDateYear_T0'},{'RPTG_PARTY_ID','TranDateQuarter','TranDateYear'});
% %clear T1;

%% Use amount outstanding at issue to scale search function
T1.OfferAmt = T1.offering_amt / 1000000;
T1.AmountOut = T1.HAMOUT / 1000000;
T1.DealerVolume = T1.TVolume / 1000000;

T1 = removevars(T1,{'AMOUNT_OUTSTANDING','offering_amt','EFFECTIVE_DATE','neffective_date','HAMOUT','InventoryCumulative'});

T1.MatNum = days(T1.MatDate - T1.TranDate)/365;
T1.SellToDealer = strcmp( T1.SellSource, 'SellToDealer');

% Remove anomalous obserations and bonds maturing in less than 1 months;
T1 = T1(~isnan(T1.MatNum),:); % Remove missing maturities;

% Remove observations with missing default rate;
T1 = T1(~isnan(T1.yearlydefaultrate),:); % Remove missing default rate;

% Remove maturity less than 1 month
T1 = T1(T1.MatNum> 1/12,:); % Matuirty must be at least one month;

% Drop missing coupons
T1 = T1(~isnan(T1.theta),:); % Remove missing coupons;

% Keep only buy from customer
T1.BuyFromCustomer = strcmp(T1.BuySource, 'BuyFromCustom');
T1 = T1(T1.BuyFromCustomer == 1,:);

% Drop negative round-trip spreads;
%T0 = T0(T0.spread >= 0,:);

% Pick Jan 2010 to Oct 2012
T1 = T1(T1.TranDate >= datetime(2010,1,1,0,0,0) & T1.TranDate <= datetime(2012,10,31,0,0,0), :);

% Remove top 0.5% spreads
spread_p005 = prctile( T1.spread , 0.5 );
spread_p995 = prctile( T1.spread , 99.5 );
T1 = T1(T1.spread <= spread_p995,:); % Multiply by 100 to convert to basis points
T = T1(T1.spread >=  spread_p005,:); % Multiply by 100 to convert to basis points

%clear T1 spread_p995 spread_p005;


%% Descriptive statistics
% Mean transaction size
medq = median(T.q);
% Min maturity
minmat = min(T.MatNum);
% Mean coupon rate
meancoupon = mean(T.coupon_rate);
% Mean annual default rate
meandefault = mean(T.yearlydefaultrate);

fprintf('Median transaction size: %f \n',medq);
fprintf('Minimum maturity: %g \n',minmat);
fprintf('Mean coupon rate: %g \n',meancoupon);
fprintf('Mean default rate: %g \n',meandefault);
clear intdate intdate2;

% Define data for computing moment conditions
indexD2D = find(T.SellToDealer==1);
indexD2C = find(T.SellToDealer==0);
SellToDealer = T.SellToDealer;

% Date
date = T.TranDate;
holding = T.holding;

% Amount outstanding
mamt = median(T.OfferAmt);
fprintf('Median amount outstanding ($M): %g \n', mamt);

y = (T.sellprice - T.buyprice) / 100; % Spread between Sell and Buy price in decimal;
sprd = T.spread/100;
meansprd = mean(sprd);
meany = mean(y);
meantdays = mean(T.DealerTradedDaysPreviousY);
meanidays = mean(T.DealerInventoryDaysPreviousY);

fprintf('Mean spread (computed) (decimal): %.8f \n',meany);
fprintf('Mean spread (reported) (decimal): %.8f \n',meansprd);
fprintf('Mean traded days: %.8f \n',meantdays);
fprintf('Mean inventory days: %.8f \n',meanidays);

% Use trade count decile
kk = size(T,1);

% Use trade count decile
%Scale days traded and days in inventory
T.ScaledDaysTraded = T.DealerTradedDaysPreviousY/252;
T.ScaledDaysInventory = T.DealerInventoryDaysPreviousY/252;

T.def = T.yearlydefaultrate/365;
T.alpha = (1-T.yearlydefaultrate).^(1/365); % Survival rate assuming 365 calendar days;
T.theta = (T.coupon_rate/100) ./ 360;

T.beta = ones(kk,1)*0.9999;

% Count number of rpts
T_RPT = T(T.rptMatlab==1,1);
N_RPT = size(T_RPT,1);
fprintf('Number of RPTs: %g \n', N_RPT);

%% Save workspace variables

Eigen = table;
Eigen.CUSIP = T.CUSIP_ID;
Eigen.DealerID = T.RPTG_PARTY_ID;
Eigen.CNTRAID = T.CNTRA_PARTY_ID;
Eigen.RPT_SIDE_CD = T.RPT_SIDE_CD;
Eigen.Date = T.TranDateTime;
Eigen.Month = T.TranDateMonth;
Eigen.Quarter = T.TranDateQuarter;
Eigen.Year = T.TranDateYear;
Eigen.SellDate = T.SellTranDateTime;
Eigen.timediff = T.timediff; % Time difference between buy and sell transactions;
Eigen.Spread = y;
Eigen.def = T.def;
Eigen.alpha = T.alpha;
Eigen.theta = T.theta;
Eigen.beta = T.beta;
Eigen.q = T.q;
Eigen.OfferAmt = T.OfferAmt;
Eigen.AmountOut = T.AmountOut;
Eigen.MatNum = T.MatNum;
Eigen.TradeCountDecile = T.TradeCountDecile;
Eigen.TradeCountPre30Days = T.TradeCountPre30Days;

Eigen.CoreDealer = T.CoreDealer;
Eigen.CoreDealerEigen = T.coredealer_eigen;
Eigen.CoreDealerFull = T.coredealer_full; % This is the corrected identifier based on the top 5% of the corrected eigenvector measure;

Eigen.SDaysTraded = T.ScaledDaysTraded;
Eigen.SDaysInv = T.ScaledDaysInventory;
Eigen.SellToDealer = T.SellToDealer;
Eigen.holding = T.holding;

Eigen.evector = T.evector; % Based on the top 5% of the eigenvector measure;
Eigen.betweenness = T.betweenness;
%Eigen.closeness = T.closeness;

Eigen.wevector = T.wevector;
Eigen.wbetweenness = T.wbetweenness;
Eigen.wcloseness = T.wcloseness;

Eigen.rpt = T.rptMatlab; % Dummy variable for riskless principal trades;
Eigen.ratingscore = T.ratingScore; % Credit rating
Eigen.DecDealerVolume = T.DecDealerVolume;
Eigen.DealerVolume = T.DealerVolume;

other0 = [ones(kk,1) T.alpha T.theta T.beta T.def];
x = [ (T.q/1000000) T.MatNum T.OfferAmt T.TradeCountDecile T.evector T.ScaledDaysTraded T.ScaledDaysInventory T.coredealer_full T.ratingScore T.DecDealerVolume T.DealerVolume];

save('spreads_all_eigenvector_rev.mat','Eigen','x','other0');

%% Output to text file for regression analysis
%writetable(T,'spreads_all_eigenvector_rev.csv')




