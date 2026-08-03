% Define moment conditions
function [fv,eff,F,vu,gamma,mom1,mom2,s,sigma,k,Vq,d,vtil,vl,surplusClientBuy,bid,ask,pd,sprd2c,sprd2d,h,pD2C,pD2D,vb,surplusClientSell,mom3D2C,mom3D2D]=custnloglfuniq_rpt(para,other,Y,X,index1,index2,rpt)

q = X(:,1);
mat = X(:,2);
amt =X(:,3);
%trcnt = X(:,4); % Decile of trade count previous 30 days (Decile 1 - lowest count);
centrality = X(:,5);
tdays = X(:,6);
%idays = X(:,7);
%rscore = X(:,9);
%decdealervol = X(:,10);
dealervol = X(:,11);
trcnt = X(:,12); % Log of trade count(days);
qscale = q./amt;
alpha = other(:,2);
theta = other(:,3);
beta = other(:,4);

% Create vectors of independent variables
N = size(X,1);

% Create vector of parameters
param= para'.*ones(N,size(para,1));

% Parametrization 1: Baseline model
% gamma0 = exp(param(:,1)); 
% gammae = param(:,2) ;
% vu = exp(param(:,3) + param(:,7).*mat ); 
% vl = -exp(param(:,4) + param(:,9).*mat );
% k = (1-rpt).*( exp(param(:,5)) + exp(param(:,6)).*q + exp(param(:,8)).*trcnt + exp(param(:,12)).*rscore );
% d = exp(-param(:,10).*centrality);
% sigma = normcdf(param(:,11));

% Parametrization 2: Well-identified model
% gamma0 = 1; 
% gammae = param(:,1) ;
% vu = exp(param(:,2) + param(:,6).*mat); 
% vl = - exp(param(:,3) + param(:,8).*mat); 
% k = (1-rpt).*(exp(param(:,4)) + exp(param(:,5)).*q + exp(param(:,7)).*trcnt + exp(param(:,11)).*rscore );
% d = exp(-param(:,9).*centrality);
% sigma = normcdf(param(:,10));

% Parametrization 3: Parsimonious
% gamma0 = 1; 
% gammae = param(:,1) ;
% vu = exp(param(:,2) + param(:,5).*mat); 
% vl = - exp(param(:,3) + param(:,7).*mat); 
% k = (1-rpt).*(exp(param(:,4)).*q + exp(param(:,6)).*trcnt + exp(param(:,10)).*rscore );
% d = exp(-param(:,8).*centrality);
% sigma = normcdf(param(:,9).*centrality);

% Parametrization 4: Bargaining power set to 87%
% gamma0 = 1; 
% gammae = param(:,1) ;
% vu = exp(param(:,2) + param(:,5).*mat); 
% vl = - exp(param(:,3) + param(:,7).*mat); 
% k = (1-rpt).*(exp(param(:,4)).*q + exp(param(:,6)).*trcnt + exp(param(:,9)).*rscore );
% d = exp(-param(:,8).*centrality*);
% sigma = 0.500001;

% Parametrization 5: maturity effect is the same
% gamma0 = 1; 
% gammae = param(:,1) ;
% vu = exp(param(:,2) + param(:,5).*mat); 
% vl = - exp(param(:,3) + param(:,5).*mat); 
% k = (1-rpt).*(exp(param(:,4)).*q + exp(param(:,6)).*trcnt + exp(param(:,8)).*rscore );
% d = exp(-param(:,7).*centrality);
% sigma = 0.500001;

% Parametrization 6: centrality affects bargaining power
% gamma0 = 1; 
% gammae = param(:,1) ;
% vu = exp(param(:,2) + param(:,5).*mat); 
% vl = - exp(param(:,3) + param(:,5).*mat); 
% k = (1-rpt).*(exp(param(:,4)).*q + exp(param(:,6)).*trcnt + exp(param(:,8)).*rscore );
% d = max(1-centrality,0.000001);
% sigma = normcdf(param(:,7).*centrality);

% Parametrization 7: dealer volume bargaining power
gamma0 = 1; 
gammae = param(:,1) ;
vu = exp(param(:,2) + param(:,5).*mat); 
vl = - exp(param(:,3) + param(:,7).*mat); 
k = (1-rpt).*( exp(param(:,4)).*q + exp( param(:,6).*trcnt ) );
sigma = 0.5 + 0.5*normcdf(param(:,8) + param(:,9).*dealervol);
d = max(1-centrality,0.000001);

% Parametrization 8: dealer volume bargaining power
% gamma0 = exp(param(:,1).*tdays); 
% gammae = param(:,2) ;
% vu = exp(param(:,3) + param(:,6).*mat); 
% vl = - exp(param(:,4) + param(:,8).*mat); 
% k = (1-rpt).*( exp(param(:,5)).*q + exp( param(:,7).*trcnt ) );
% sigma = 0.5 + 0.5*normcdf(param(:,9) + param(:,10).*dealervol);
% d = max(1-centrality,0.000001);

% D2D bargaining power
sigmad2d = 0.50;

% Note: the "d" in this code does not correspond to "d" in the draft
% manuscript;

% Run parameter sweep to find effort and vtilde
gridSize = 4;
effort = linspace(0, 1, gridSize);
vtilde = linspace(-0.5, 0.5, gridSize);
[Me,Nv] = meshgrid(effort,vtilde);

fval = zeros(numel(Nv),1);
%miter = zeros(numel(Nv),1);
niter = 20; % Set number of interations
% Use parallel computing to run parameter sweep
parfor ii = 1:numel(Nv)
    [wii, fvalii, ~, ~, ~] = root2dmleuniiter3q_rpt(alpha,beta,theta,gamma0,vu,vl,sigma,k,d,q,amt,niter,gammae,Me(ii),Nv(ii),rpt);   
    vt(:,ii) = wii(:,1);
    et(:,ii) = wii(:,2);
    fval(ii) = fvalii;
    %miter(ii) = miterii;
end

% Find starting values with smallest iteration error
[~,l] = min(fval);
vtil = vt(:,l);
eff = et(:,l);
%iter = miter(l);
%fprintf('Nb of iterations: %d \n', iter);

% Solve for vtilde and effort iteratively with starting point (v,e) = (0,1)
%[val] = root2dmleuniiter3q_eigen(alpha,beta,theta,gamma0,vu,vl,sigma,k,d,q,amt,50,gammae);

% Quadratic in e search costs
s = d.*(eff).^2;

% Altenate F function;
gamma = gamma0.*exp(gammae.*eff);
F = 1 - exp(-gamma.*qscale);

% In terms of theta/(1-alphaxbeta);
Vq = (1./(alpha.*beta)).*(vtil+theta./(1-alpha.*beta)+alpha.*k./q);
vb = Vq-theta./(1-alpha.*beta);

% Likelihood terms assuming uniform distribution for v
eta1 = Y + ( (1-sigma).*(1./(alpha.*beta)-1).*(vtil+theta./(1-alpha.*beta))+(1-sigma).*k./(beta.*q) );
eta2 = Y + ( vtil.*((1-sigma)./(alpha.*beta)-0.5)+(theta./(1-alpha.*beta)).*(1-sigma).*(1./(alpha.*beta) -1)+(1-sigma).*k./(beta.*q));

% Conditional likelihoods
% D2C market
l1 = (eta1 + sigma.*(vb-vtil)).*(eta1>=sigma.*(vtil-vb)).*(eta1<=sigma.*(vu-vb))./((sigma.^2).*(vu-vtil).*(vb-vl));
l2 = (sigma.*(vu-vl)-eta1).*(eta1>=sigma.*(vtil-vl)).*(eta1<=sigma.*(vu-vl))./((sigma.^2).*(vu-vtil).*(vb-vl));
l3 = l1(index1) + l2(index1);
in1 = l3>0;
lf1 = l3(in1);
ll1 = sum(log(lf1),'omitnan');

% D2D market
l5 = (eta2 + sigma.*vb-0.5.*vtil).*(eta2>=0.5.*vtil-sigma.*vb).*(eta2<=0.5.*vu-sigma.*vb)./(0.5*sigma.*(vu-vtil).*(vb-vl));
l6 = (0.5*vu-sigma.*vl-eta2).*(eta2>=0.5*vtil-sigma.*vl).*(eta2<=0.5*vu-sigma.*vl)./(0.5*sigma.*(vu-vtil).*(vb-vl));
l7 = l5(index2) + l6(index2);
in2 = l7>0;
lf2 = l7(in2);
ll2 = sum(log(lf2),'omitnan');

% Minus log likelihood
fv = -(real(ll1) + real(ll2));

% Moments
mom1 = eta1(index1);
mom2 = eta2(index2);

% Check Fee is positive
%mom3t = qscale.*(gammae.^2).*exp(-gamma.*qscale).*gamma.*(1-qscale.*gamma);
mom3t = (1./qscale)-gamma;
m1 = mom3t(index1);
mom3D2C = m1(in1);
m3 = mom3t(index2);
mom3D2D = m3(in2);

% Surplus, bid, ask, spread and holding period in days
% Surplus: dealer selling to client in D2C market
surplusClientBuy = 10000* (((vu+vtil))/2+theta./(1-alpha.*beta)-alpha.*(beta.*Vq-k./q) ); %

% Surplus: client selling to dealer
%surplusClientSell = vtil + (theta./(1-alpha.*beta)).*(1./(alpha.*beta)-1)-(vl+vtil)/2+k./q;
surplusClientSell = 10000*(Vq - (vl+vb)/2 - theta./(1-alpha.*beta)); 

bid = (1-sigma).*Vq+sigma.*(theta./(1-alpha.*beta))+sigma.*(vb+vl)./2;
ask = sigma.*(vu+vtil)./2+sigma.*theta./(1-alpha.*beta)+(1-sigma).*(alpha).*(beta.*Vq-k./q);
pd = sigmad2d.*(vu+vtil)./2+sigmad2d.*theta./(1-alpha.*beta)+(1-sigmad2d).*(alpha).*(beta.*Vq-k./q);
sprd2c = ask-bid;
sprd2d = pd - bid;
h = (vu-vl)./(vu-vtil);

% Probability of trade in D2C
pD2C = (1-F).*(vu-vtil  )./(vu-vl);
% Probability of trade in D2D;
pD2D = F.*(vu-vtil)./(vu-vl);



