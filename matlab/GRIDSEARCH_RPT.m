%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
%   Title: GRIDSEARCH_RPT
%   Author: Evan Dudley
%   Date: 16/05/2024
%
%   Description: This file imports mat file with cleaned data including
%   normalized eigenvector. It then estimates the model parameters
%   incorporating riskless principal trades (RPT) by running a grid search
%   on fmincon
%
%   Input: spreads_all_eigenvector_rev.mat
%   Output: para_RPT.mat, output_RPT.mat
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Find starting values with simulated annealing on random sample
clear
load spreads_all_eigenvector_rev.mat;

% Draw without replacement
rng(101)
T3 = datasample(Eigen, 5000);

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

%% Parametrization 7

% Parametrization 7
para_0 = [-5.020177	-3.298353	-3.701023	-4.180143	0.012216	0.0001 0.0001  0.0001 1 ]';

% Parametrization 8
%para_0 = [-0.000001 -5.020177	-3.298353	-3.701023	-4.180143	0.012216	5 0.01  0.0001 1 ]';

% Specify bounds on parameters
lb = -20*ones(1,size(para_0,1));
ub = 20*ones(1,size(para_0,1));

ub(1) = 0; % The marginal return to effort is positive;
%lb(8) = -1.975; % Level: Bargaining power must be at least 50%;
lb(9) = 0; % Slope: Higher dealer volume implies greater bargaining power;

startTime = tic;
options = optimset('Display','final','PlotFcns',@optimplotfval,'MaxFunEvals',10000,'MaxIter',10000,'TolFun',0.000001,'TolX',0.000001);

% Grid search on bargaining power parameters
gridSize = 5;

% Grid over d and sigma
% level = linspace(-1.975, 20, gridSize);
% dist = linspace(0, 10, gridSize);
% [Mlev,Ndist] = meshgrid(level,dist);

% Grid over search and bargaining parameters
% search = linspace(-10,0,gridSize);
% level = linspace(-1.975, 1.975, gridSize);
% slope = linspace(1, 20, gridSize);
% [Nsrc,Mlev,Nslo] = meshgrid(search,level,slope);

% Grid over level and slope of bargaining power
level = linspace(-1.975, 1.975, gridSize);
slope = linspace(1, 20, gridSize);
[Mlev,Nslo] = meshgrid(level,slope);

% Grid over credit score, level and slope of bargaining power
%crscore = linspace(-2.5,2.5, gridSize);
%center = linspace(0.0001,1, gridSize);
%[Mlev,Nslo,Ncrs] = meshgrid(level,slope,crscore);

% Grid over past days traded, level and slope of bargaining power
% level = linspace(-1.975, 1.975, gridSize);
% slope = linspace(1, 20, gridSize);
% dayst = linspace(-10, 0, gridSize);
% [Mlev,Nslo,Ndyt] = meshgrid(level,slope,dayst);

fval = zeros(numel(Mlev),1);
parasearch = zeros(numel(para_0),numel(Mlev));
% Use parallel computing to run parameter sweep
parfor ii = 1:numel(Mlev)
   parastart = para_0;
   %parastart(1) = Nsrc(ii);
   parastart(8) = Mlev(ii);
   parastart(9) = Nslo(ii);
   
   % Used constrained minimization
   [paraii, fvalii, exitflagii]=fmincon('custnloglfuniq_rpt',parastart,[],[],[],[],lb,ub,[],options,other0,y,x,indexD2C,indexD2D,rptMatlab);
   fprintf('Constrained minimizatiom (fmincon) \n');
   exitflagii
   
   % Use simulated annealing
   % ObjectiveFunction = @(w) custnloglfuniq_rpt(w,other0,y,x,indexD2C,indexD2D,rptMatlab);
   % options1 = optimoptions(@simulannealbnd,'MaxFunEvals',15000,'MaxIter',15000,'TolFun',0.0001); 
   % [paraii, fvalii, exitflag]=simulannealbnd(ObjectiveFunction,parastart,lb,ub,options1);
   % fprintf('Simulated Annealing \n');
   % exitflag

   parasearch(:,ii) = paraii;
   fval(ii) = fvalii;
end

% PRINT TOTAL SEARCH TIME
time_fsearch_sequential = toc(startTime);
fprintf('Grid search takes %g seconds.\n',time_fsearch_sequential);

% Find starting values with highest likelihood
[~,l] = min(fval);
para = parasearch(:,l);


%% Report parameters, std errors and likelihood function

% Compute standard errors
[stderror] = standarderror_rpt(para,y,x,other0,T3.SellToDealer,rptMatlab);

fprintf('GMM Parameter estimates - Parametrization 8 : \n');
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

% % Save optimal parameters
para_GRIDSEARCH_RPT = para;
save('para_GRIDSEARCH_RPT.mat','para_GRIDSEARCH_RPT','-v7.3');

%% Summary statistics

% Define variable array of interest
raw = [dealervolume centrality d sigma y*10000 sprd*10000 holding h eff*10000 vtil vb];

% Table 1: Summary statistics
fprintf('Table 1: Summary statistics - All trades \n');
tabraw = array2table(raw,'VariableNames',{'dealervolume','centrality','d','sigma','spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw);
t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
t2=rows2vars(t1)

% Core vs periphery
fprintf('Table 2: Summary statistics - Core dealer trades \n');
core = double((T3.evector>prctile(Eigen.evector,90)));
tabrawcore = raw(core==1,:);
tabrawcore = array2table(tabrawcore,'VariableNames',{'dealervolume','centrality','d','sigma','spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
tcore = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabrawcore);
tcore.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
tcore.Properties.VariableNames = extractAfter(tcore.Properties.VariableNames,'Fun_');
tcorerport=rows2vars(tcore)

fprintf('Table 2: Summary statistics - Peripheral dealer trades \n');
tabrawperiph = raw(core==0,:);
tabrawperiph = array2table(tabrawperiph,'VariableNames',{'dealervolume','centrality','d','sigma','spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
tperiph = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabrawperiph);
tperiph.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
tperiph.Properties.VariableNames = extractAfter(tperiph.Properties.VariableNames,'Fun_');
tperiphrport=rows2vars(tperiph)


% % Table 2: Intraday trades
% fprintf('Table 2: Intraday trades \n');
% raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
% raw_intraday = raw(holding<1,:);
% tabraw_intraday = array2table(raw_intraday,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
% t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_intraday);
% t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
% t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
% t2=rows2vars(t1)
% 
% % Table 3: Multiday trades
% fprintf('Table 3: Multiday trades \n');
% raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
% raw_multiday = raw(holding>=1,:);
% tabraw_multiday = array2table(raw_multiday,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
% t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_multiday);
% t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
% t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
% t2=rows2vars(t1)
% 
% % Table 4: RPTs
% fprintf('Table 4: Riskless principal trades \n');
% raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
% raw_rpt = raw(rptMatlab==1,:);
% tabraw_rpt = array2table(raw_rpt,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
% t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_rpt);
% t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
% t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
% t2=rows2vars(t1)
% 
% % Table 5: Non-RPTs
% fprintf('Table 5: Principal trades excluding RPTs \n');
% raw = [y*10000 sprd*10000 holding h eff*10000 vtil vb];
% raw_rpt = raw(rptMatlab==0,:);
% tabraw_rpt = array2table(raw_rpt,'VariableNames',{'spread(bps)','E(spread(bps))','Holding(days)','E(holding(days))','e*','vtil','vb'});
% t1 = varfun(@(x) [mean(x,'omitnan'); median(x,'omitnan'); std(x,'omitnan'); min(x); max(x); size(x,1)],tabraw_rpt);
% t1.Properties.RowNames = {'mean' 'median' 'std' 'min' 'max' 'n'};
% t1.Properties.VariableNames = extractAfter(t1.Properties.VariableNames,'Fun_');
% t2=rows2vars(t1)
% 

