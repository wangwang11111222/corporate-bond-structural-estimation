%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
%   Title: MLEUNIFORM_RPT
%   Author: Evan Dudley
%   Date: 16/05/2024
%
%   Description: This file imports mat file with cleaned data including
%   normalized eigenvector. It then estimates the model parameters
%   incorporating riskless principal trades (RPT)
%
%   Input: spreads_all_eigenvector_rev.mat
%   Output: para_RPT.mat, output_RPT.mat
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Find starting values with simulated annealing on random sample
clear
load spreads_all_eigenvector_rev.mat;

rawpar = matfile('para_GRIDSEARCH_RPT.mat');

% Draw without replacement
% rng(101)
% T3 = datasample(Eigen, 500000);

% Full sample
T3 = Eigen;

clear y x other0;
nobs = size(T3,1);

other0 = [ones(nobs,1) T3.alpha T3.theta T3.beta T3.def];
y = T3.Spread;
centrality = T3.evector*100;
dealervolume = log(T3.DealerVolume / 1000);
tradecount = T3.TradeCountPre30Days;
x = [ (T3.q/1000000) T3.MatNum T3.OfferAmt T3.TradeCountDecile centrality T3.SDaysTraded T3.SDaysInv T3.CoreDealer T3.ratingscore T3.DecDealerVolume dealervolume tradecount];
rptMatlab = double(T3.rpt);

% Define index functions
SellToDealer = T3.SellToDealer;
indexD2D = find(T3.SellToDealer==1);
indexD2C = find(T3.SellToDealer==0);
holding = T3.holding;

% Parametrization 0
%paratest = [5.770921	-1.900365	-2.598226	-3.76432	-5.1598	-8.224016	-4.346482	-1.489207	0.00545	-5.924226	-11.223351	-0.029237	8.292369	2.283765]';

% Parametrization 1
%paratest = [5.770921	-2.598226	-3.76432	-5.1598	-8.224016	-4.346482	0.00545	 -11.223351	-0.029237	8.292369	2.283765 0.5]';
%paratest = [6.758286	-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';
%paratest = [0.75	-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';

% Parametrization 2
%paratest = [	-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';

% Parametrization 3
%paratest = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.01	-9.157649]';

% Parametrization 4
%paratest = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	-0.009134	10.083574	-9.157649]';

% Parametrization 5
%paratest = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	10.083574	-9.157649]';

% Parametrization 6
%paratest = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	0.000001	-9.157649]';

% Parametrization 7
%paratest = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	-8  0.0001 0.0001	 ]';

% Parametrization 8
%paratest = [-1.900365 -5.020177	-3.298353	-3.701023	-4.180143	0.012216	5 0.01  0.0001 1 ]';

% Use parameter from grid search program GRIDSEARCH_RPT
paratest = rawpar.para_GRIDSEARCH_RPT;

% Test MLE function:
N = size(T3,1);
effsol = zeros(N,2);
vtilsol = zeros(N,2);

% Analytical solution (benchmark)
% startTime = tic;
% [fv,eff,F,vu,gamma,mom1,mom2,s,sigma,k,Vq,d,vtil,vl,surplusClientBuy,bid,ask,pd,sprd2c,sprd2d,h,pD2C,pD2D,vb,surplusClientSell] = custnloglfuniq_rpt_a(paratest,other0,y,x,indexD2D,indexD2C,rptMatlab);
% effsol(:,1) = eff;
% vtilsol(:,1) = vtil;
% time_fsearch_sequential = toc(startTime);
% fprintf('Analytical solution takes %g seconds.\n',time_fsearch_sequential);

% Iterative method with grid search
startTime = tic;
[fv,eff,F,vu,gamma,mom1,mom2,s,sigma,k,Vq,d,vtil,vl,surplusClientBuy,bid,ask,pd,sprd2c,sprd2d,h,pD2C,pD2D,vb,surplusClientSell]=custnloglfuniq_rpt(paratest,other0,y,x,indexD2C,indexD2D,rptMatlab);
effsol(:,2) = eff;
vtilsol(:,2) = vtil;
time_fsearch_sequential = toc(startTime);
fprintf('Iterative solution takes %g seconds.\n',time_fsearch_sequential);

% Print out results
fprintf('Effort: Analytical   Iterative    \n');
effsol(1:10,:)
fprintf('Vtil: Analytical     Iterative   \n');
vtilsol(1:10,:)

% Compare observed with estimated roundtrip spreads
% Observed spread
meany = mean(y);
fprintf('Mean observed spread (bps): %g \n',meany*10000);

% Expected spread
sprd = pD2C.*sprd2c + pD2D.*sprd2d;
mnsprd = mean(sprd);
fprintf('Mean estimated spread (bps): %g \n',mnsprd*10000);


%% Set up bounds on optimization

% Specify bounds on parameters
lb = -20*ones(1,size(paratest,1));
ub = 20*ones(1,size(paratest,1));

% Parametrization 0
% ub(3) = 0; % The marginal return to effort is positive;
% lb(13) = 0; % Distance to core less than 1;
% lb(14) = 0; % Bargaining power must be at least 50%;

% Parametrization 1
% ub(2) = 0; % The marginal return to effort is positive;
% lb(10) = 0; % Distance to core less than 1;
% lb(11) = 0; % Bargaining power must be at least 50%;

% Parametrization 2
% ub(1) = 0; % The marginal return to effort is positive;
% lb(9) = 0; % Distance to core less than 1;
% lb(10) = 0; % Bargaining power must be at least 50%;

% Parametrization 3
% ub(1) = 0; % The marginal return to effort is positive;
% lb(8) = 0; % Distance to core less than 1;
% lb(9) = 0; % Bargaining power must be at least 50%;

% Parametrization 4
% ub(1) = 0; % The marginal return to effort is positive;
% lb(8) = 0; % Distance to core less than 1;

% Parametrization 5
% ub(1) = 0; % The marginal return to effort is positive;
% lb(7) = 0; % Distance to core less than 1;

% Parametrization 6
% ub(1) = 0; % The marginal return to effort is positive;
% lb(7) = 0; % Bargaining power must be at least 50%;

% Parametrization 7
ub(1) = 0; % The marginal return to effort is positive;
%lb(8) = -1.975; % Level: Bargaining power must be at least 50%;
lb(9) = 0; % Slope: Higher dealer volume implies greater bargaining power;

% Parametrization 8
% ub(1) = 0; % Past days traded increases search;
% ub(2) = 0; % The marginal return to effort is positive;
% lb(9) = -1.975; % Level: Bargaining power must be at least 50%;
% lb(10) = 1; % Slope: Higher dealer volume implies greater bargaining power;

% npar = size(paratest,1);
% A = zeros(npar, npar);
% A(1,7) = 1;
% A(1,9) = 1;
% A(2,7) = -1;
% A(2,9) = -1;
% b = zeros(npar,1);
% b(7) = 1;
% b(9) = -0.5;

%% Using simulated annealing (simulannealbnd) (parsweep solution)
% Set starting values
%para_0 = [5.689503	-2.195893	-2.388684	-3.600729	-5.010269	-8.030637	-4.337533	-1.479462	0.004852	-5.933969	-11.309867	0.003351	8.250437	2.5]';

% Parametrization 1
%para_0 = [5.689503	-2.388684	-3.600729	-5.010269	-8.030637	-4.337533	0.004852	-11.309867	0.003351	8.250437	2.5  5]';
%para_0 = [0.75	-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';

% Parametrization 2
%para_0 = [-2.388684	-0.004852 0.001 -11.309867 -0.2429 8.250437]';

% Parametrization 5
%para_0 = [	-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	10.083574	-9.157649]';

% Parametrization 6
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	0.000001	-9.157649]';

% Parametrization 7
% para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	0.0001	-9.157649 0.0001]';
% 
% startTime = tic;
% rng default % For reproducibility
% ObjectiveFunction = @(w) custnloglfuniq_rpt(w,other0,y,x,indexD2C,indexD2D,rptMatlab);
% options1 = optimoptions(@simulannealbnd,'PlotFcn','saplotbestf','MaxFunEvals',15000,'MaxIter',15000,'TolFun',0.001); 
% [para, fval, exitflag]=simulannealbnd(ObjectiveFunction,para_0,lb,ub,options1);
% fprintf('Simulated Annealing \n');
% exitflag
% 
% % PRINT SEARCH TIME
% time_fsearch_sequential = toc(startTime);
% fprintf('Serial optimization (simulated annealing) takes %g seconds.\n',time_fsearch_sequential);

%% Using fmincon (parsweep solution)

% Parametrization 1
%para_0 = [5.689503	-2.388684	-3.600729	-5.010269	-8.030637	-4.337533	0.004852	-11.309867	0.003351	8.250437	2.5  5]';
%para_0 = [0.75	-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';

% Parametrization 2
%para_0 = [-5.020177	-3.298353	-3.701023	-12.829665	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.000145	-9.157649]';

% Parametrization 3
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	-0.009134	10.083574	0.01	-9.157649]';

% Parametrization 4
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	-0.009134	10.083574	-9.157649]';

% Parametrization 5
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	10.083574	-9.157649]';

% Parametrization 6
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	0.000001	-9.157649]';
 
% Parametrization 7
%para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	-15.786876	0.001	-8 5]';

para_0 = paratest;

startTime = tic;
options = optimset('Display','final','PlotFcns',@optimplotfval,'MaxFunEvals',10000,'MaxIter',10000,'TolFun',0.000001,'TolX',0.000001);
[para fval exitflag]=fmincon('custnloglfuniq_rpt',para_0,[],[],[],[],lb,ub,[],options,other0,y,x,indexD2C,indexD2D,rptMatlab);
fprintf('Constrained minimizatiom (fmincon) \n');
exitflag

% PRINT SEARCH TIME
time_fsearch_sequential = toc(startTime);
fprintf('Serial optimization (fimincon) takes %g seconds.\n',time_fsearch_sequential);


%% Report parameters, std errors and likelihood function

% Compute standard errors
startTime = tic;
[stderror] = standarderror_rpt(para,y,x,other0,T3.SellToDealer,rptMatlab);
time_stderror = toc(startTime);
fprintf('Std error estimation takes %g seconds. \n', time_stderror);

fprintf('GMM Parameter estimates - Parametrization 7 : \n');
fprintf('Starting values: \n');
dispn(para_0,4)

fprintf('Lower bounds: \n');
dispn(lb,4);
fprintf('Upper bounds: \n');
dispn(ub,4);

fprintf('nloglf: %g \n',fval);

fprintf('Parameter estimates \n');
mm = [para, stderror];
dispn(mm,6)

%% Calculate effort, threshold, spreads with estimated parameters

[fv,eff,F,vu,gamma,mom1,mom2,s,sigma,k,Vq,d,vtil,vl,surplusClientBuy,bid,ask,pd,sprd2c,sprd2d,h,pD2C,pD2D,vb,surplusClientSell,mom3D2C,mom3D2D] = custnloglfuniq_rpt(para,other0,y,x,indexD2D,indexD2C,rptMatlab);

% Compare observed with estimated roundtrip spreads
% Observed spread
meany = mean(y);
fprintf('Mean observed spread (bps): %g \n',meany*10000);

% Expected spread
%sprd = sprd2c.*(1-T3.SellToDealer)+sprd2d.*(T3.SellToDealer);
sprd = pD2C.*sprd2c + pD2D.*sprd2d;
mnsprd = mean(sprd);
fprintf('Mean estimated spread (bps): %g \n',mnsprd*10000);

% Intraday spreads
m_y_intra = mean(y(holding<1));
m_sprd_intra = mean(sprd(holding<1));
fprintf('Mean observed spread - intraday (bps): %g \n',m_y_intra*10000);
fprintf('Mean estimated spread - intraday (bps): %g \n',m_sprd_intra*10000);

% Multiday srpeads
m_y_multi = mean(y(holding>=1));
m_sprd_multi = mean(sprd(holding>=1));
fprintf('Mean observed spread - multiday (bps): %g \n',m_y_multi*10000);
fprintf('Mean estimated spread - multiday (bps): %g \n',m_sprd_multi*10000);

% RPT spreads
m_y_rpt = mean(y(rptMatlab==1));
m_sprd_rpt = mean(sprd(rptMatlab==1));
fprintf('Mean observed spread - RPT (bps): %g \n',m_y_rpt*10000);
fprintf('Mean estimated spread - RPT (bps): %g \n',m_sprd_rpt*10000);


fprintf('******** End of command ******** \n');


%% Observed vs estimated moments

% Pricing moments
mom_pricing = (pD2C.*sprd2c + pD2D.*sprd2d)-y;
mean_m1 = mean(mom_pricing(indexD2C))*10000;
mean_m2 = mean(mom_pricing(indexD2D))*10000;
mean_pricing = mean(mom_pricing)*10000;

% Fee moment
mean_m3D2C = mean(mom3D2C>=0);
mean_m3D2D = mean(mom3D2D>=0);
mean_Fee = mean([mom3D2C;mom3D2D]>=0);

% Holding period moments
mean_m5 = mean( h(indexD2C) - T3.holding(indexD2C) );
mean_m6 = mean( h(indexD2D) - T3.holding(indexD2D) );
mean_holding = mean([mean_m5;mean_m6]);

moments = [mean_pricing mean_m1 mean_m2 mean_Fee mean_m3D2C mean_m3D2D mean_holding mean_m5 mean_m6]';
nbobs = [size(y,1) size(indexD2C,1) size(indexD2D,1) size(y,1) size(indexD2C,1) size(indexD2D,1) size(y,1) size(indexD2C,1) size(indexD2D,1) ]';
tabmoments = table(moments,nbobs,'VariableNames',{'Moment','N'},'RowNames',{'Pricing(bps)','Pricing(D2C)','Pricing(D2D)','Pr(Fee>=0)','Pr(Fee(D2C)>=0)','Pr(Fee(D2D)>=0)','Holding(days)','Holding(D2C)','Holding(D2D)'});

fprintf('Moments \n');
format short
tabmoments


%% Average model implied parameters
msigma = mean(sigma);
fprintf('Dealer bargaining power in D2C (sigma):  %g \n',msigma);

% msigmad2d = mean(sigmad2d);
% fprintf('Dealer bargaining power in D2D (sigma):  %g \n',msigmad2d);

mvu = mean(vu);
fprintf('Upper bound on v (vu):  %g \n',mvu);

mvl = mean(vl);
fprintf('Lower bound on v (vl):  %g \n',mvl);

mvtil = mean(vtil);
fprintf('Cutoff in D2C on v (vtil):  %g \n',mvtil);

printra = h.^(-1);
mprintra = mean(printra);
sdprintra = std(printra);
fprintf('Average Pr(intra):  %g \n',mprintra);
fprintf('SD Pr(intra):  %g \n',sdprintra);

mgamma = mean(gamma);
fprintf('Average gamma:  %g \n',mgamma);
sdgamma = std(gamma);
fprintf('SD gamma (bps): %g \n',sdgamma);

mk = mean(k./x(:,1));
fprintf('Average inventory cost k (bps): %g \n',mk*10000);
sdk = std(k./x(:,1))*10000;
fprintf('SD inventory cost k (bps): %g \n',sdk);

meff = mean(eff*10000,'omitnan');
fprintf('Mean effort level is: %g bps \n',meff);
sdeff = std(eff*10000,'omitnan');
fprintf('SD effort level is: %g bps \n',sdeff);

% Percentiles of effort
Yp = prctile(eff*10000,[5 25 50 75 95],'all');
fprintf('Percentiles of effort level (bps): \n');
dispn(Yp,6);

mVq = mean(Vq);
fprintf('Mean V per transaction unit (bps): %g  \n',mVq*10000);
sdVq = std(Vq);
fprintf('SD V (bps): %g  \n',sdVq*100);

mscost = mean(s./x(:,1),'omitnan')*10000;
fprintf('Mean search costs (bps): %g \n',mscost);
sdscost = std(s./x(:,1),'omitnan')*10000;
fprintf('SD search costs (bps): %g \n',sdscost);

% Percentiles of search costs
Yps = prctile((s./x(:,1))*10000,[25 50 75],'all');
fprintf('Percentiles of search costs (bps): \n');
dispn(Yps,6);

md = mean(d);
fprintf('Average distance to core: %g \n',md);

msigma = mean(sigma);
fprintf('Bargaining power: %g \n',msigma);

mh = mean(h,'omitnan');
sdh = std(h,'omitnan');
fprintf('Average holding period (days): %g \n', mh);
fprintf('SD holding period (days): %g \n',sdh);

totalSurplus = surplusClientBuy + surplusClientSell;
msurplus = mean(totalSurplus);
sdsurplus = std(totalSurplus);
fprintf('Average surplus (bps): %g \n',msurplus);
fprintf('SD surplus (bps): %g \n',sdsurplus);

% Histogram of search intensity
hist = histogram(eff);

% Histogram of distance to core
%hist = histogram(d);

% Save optimal parameters
para_MLEUNIFORM_RPT = para;
save('para_MLEUNIFORM_RPT.mat','para_MLEUNIFORM_RPT','-v7.3');

% Save workspace variables
save('MLEUNIFORM_RPT.mat','Eigen','x','y','other0','holding','centrality','dealervolume','SellToDealer','indexD2C','indexD2D','rptMatlab','stderror');

%% Summary statistics

% Table 1: Summary statistics
fprintf('Table 1: Summary statistics - All trades \n');
raw = [dealervolume centrality d sigma y*10000 sprd*10000 holding h eff*10000 vtil vb];
tabraw = array2table(raw,'VariableNames',{'dealervolume','centrality','d','sigma','spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); std(x,'omitnan'); prctile(x,25); median(x,'omitnan'); prctile(x,75); min(x); max(x); size(x,1)],tabraw);
t1.Properties.RowNames = {'mean' 'std' 'p25' 'median' 'p75' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

% Table 2: Intraday trades
fprintf('Table 2: Intraday trades \n');
raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
raw_intraday = raw(holding<1,:);
tabraw_intraday = array2table(raw_intraday,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_intraday);
t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

% Table 3: Multiday trades
fprintf('Table 3: Multiday trades \n');
raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
raw_multiday = raw(holding>=1,:);
tabraw_multiday = array2table(raw_multiday,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_multiday);
t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

% Table 4: RPTs
fprintf('Table 4: Riskless principal trades \n');
raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
raw_rpt = raw(rptMatlab==1,:);
tabraw_rpt = array2table(raw_rpt,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_rpt);
t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

% Table 5: Non-RPTs
fprintf('Table 5: Principal trades excluding RPTs \n');
raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
raw_rpt = raw(rptMatlab==0,:);
tabraw_rpt = array2table(raw_rpt,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_rpt);
t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

