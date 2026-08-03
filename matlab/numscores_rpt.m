function [ll] = numscores_rpt(pars,other0,y,x,index1,index2,rpt)

% Wrapper function to estimate MLE standard errors
%global x other0 indexD2C indexD2D

% bargain = 0: set sigma to 0.87
% bargain =1: use MLE estimates for sigma

% Compute vtil, vu, vl, vb
q = x(:,1);
mat = x(:,2);
amt =x(:,3);
%trcnt = x(:,4); % Decile of trade count previous 30 days (Decile 1 - lowest count);
centrality = x(:,5);
tdays = x(:,6);
%idays = x(:,7);
%rscore = x(:,9);
%decdealervol = x(:,10);
dealervol = x(:,11);
trcnt = x(:,12); % Log of trade count(days);
%qscale = q./amt;
alpha = other0(:,2);
theta = other0(:,3);
beta = other0(:,4);

% Create vectors of independent variables
%N = size(x,1);

% Parametrization 0
% d = exp(-pars(13).*centrality);
% gamma0 = exp(pars(1) + pars(2).*tdays ); 
% gammae = pars(3) ;
% vu = exp(pars(4) + pars(9).*mat ); 
% vl = -exp(pars(5) + pars(12).*mat );
% if bargain == 0
%     sigma = 0.87;
% else
%     sigma = normcdf(pars(14));
% end
% sigmad2d = 0.50;
% k = exp(pars(6)) + exp(pars(7)).*q + pars(8).*exp( pars(10).*idays + pars(11).*trcnt);

% Parametrization 1
% gamma0 = exp(pars(1)); 
% gammae = pars(2) ;
% vu = exp(pars(3) + pars(7).*mat ); 
% vl = -exp(pars(4) + pars(9).*mat );
% k = (1-rpt).*(exp(pars(5)) + exp(pars(6)).*q + exp(pars(8)).*trcnt + exp(pars(12)).*rscore );
% d = exp(-pars(10).*centrality);
% if bargain == 0
%     sigma = 0.87;
% else
%     sigma = normcdf(pars(11));
% end

% Parametriziation 2 - Well-identified model
% gamma0 = 1; 
% gammae = pars(1) ;
% vu = exp(pars(2) + pars(6).*mat); 
% vl = - exp(pars(3) + pars(8).*mat); 
% k = (1-rpt).*(exp(pars(4)) + exp(pars(5)).*q + exp(pars(7)).*trcnt + exp(pars(11)).*rscore );
% d = exp(-pars(9).*centrality);
% sigma = normcdf(pars(10));

% Parametrization 3: Parsimonious
% gamma0 = 1; 
% gammae = pars(1) ;
% vu = exp(pars(2) + pars(5).*mat); 
% vl = - exp(pars(3) + pars(7).*mat); 
% k = (1-rpt).*(exp(pars(4)).*q + exp(pars(6)).*trcnt + exp(pars(10)).*rscore );
% d = exp(-pars(8).*centrality);
% sigma = normcdf(pars(9).*centrality);

% Parametrization 4: Bargaining power set to 87%
% gamma0 = 1; 
% gammae = pars(1) ;
% vu = exp(pars(2) + pars(5).*mat); 
% vl = - exp(pars(3) + pars(7).*mat); 
% k = (1-rpt).*(exp(pars(4)).*q + exp(pars(6)).*trcnt + exp(pars(9)).*rscore );
% d = exp(-pars(8).*centrality);
% sigma = 0.500001;

% Parametrization 5: maturity effect is the same
% gamma0 = 1; 
% gammae = pars(1) ;
% vu = exp(pars(2) + pars(5).*mat); 
% vl = - exp(pars(3) + pars(5).*mat); 
% k = (1-rpt).*(exp(pars(4)).*q + exp(pars(6)).*trcnt + exp(pars(8)).*rscore );
% d = exp(-pars(7).*centrality);
% sigma = 0.500001;

% Parametrization 6: centrality affects bargaining power
% gamma0 = 1; 
% gammae = pars(1) ;
% vu = exp(pars(2) + pars(5).*mat); 
% vl = - exp(pars(3) + pars(5).*mat); 
% k = (1-rpt).*(exp(pars(4)).*q + exp(pars(6)).*trcnt + exp(pars(8)).*rscore );
% d = max(1-centrality,0.000001);
% sigma = normcdf(pars(7).*centrality);

% Parametrization 7: centrality affects bargaining power with square
gamma0 = 1; 
gammae = pars(1) ;
vu = exp(pars(2) + pars(5).*mat); 
vl = - exp(pars(3) + pars(7).*mat); 
k = (1-rpt).*( exp(pars(4)).*q + exp(pars(6).*trcnt) );
d = max(1-centrality,0.000001);
sigma = 0.5 + 0.5*normcdf(pars(8) + pars(9).*dealervol);

% Parametrization 8: dealer volume bargaining power
% gamma0 = exp(pars(1).*tdays); 
% gammae = pars(2) ;
% vu = exp(pars(3) + pars(6).*mat); 
% vl = - exp(pars(4) + pars(8).*mat); 
% k = (1-rpt).*( exp(pars(5)).*q + exp( pars(7).*trcnt ) );
% sigma = 0.5 + 0.5*normcdf(pars(9) + pars(10).*dealervol);
% d = max(1-centrality,0.000001);

% Run parameter sweep to find effort and vtilde
gridSize = 5;
effort = linspace(0, 1, gridSize);
vtilde = linspace(-0.5, 0.5, gridSize);
[Me,Nv] = meshgrid(effort,vtilde);

fval = zeros(numel(Nv),1);
niter = 50; % Set number of interations
% Use parallel computing to run parameter sweep
parfor ii = 1:numel(Nv)
    [wii, fvalii, ~, ~, ~] = root2dmleuniiter3q_rpt(alpha,beta,theta,gamma0,vu,vl,sigma,k,d,q,amt,niter,gammae,Me(ii),Nv(ii),rpt);   
    vt(:,ii) = wii(:,1);
    %et(:,ii) = wii(:,2);
    fval(ii) = fvalii;
end

% Find starting values with smallest iteration error
[~,l] = min(fval);
vtil = vt(:,l);
%eff = et(:,l);

% Use closed-form expressions
% val = root2dsearchmodel2q_eigen(zeros(N,2),alpha,beta,theta,gamma0,sigma,k,d,vu,vl,q,amt,gammae);
% vtil = val(:,1); 
% eff = val(:,2);

% In terms of theta/(1-alphaxbeta);
Vq = (1./(alpha.*beta)).*(vtil+theta./(1-alpha.*beta)+alpha.*k./q);
vb = Vq-theta./(1-alpha.*beta);

% Likelihood terms assuming uniform distribution for v
eta1 = y + ( (1-sigma).*(1./(alpha.*beta)-1).*(vtil+theta./(1-alpha.*beta))+(1-sigma).*k./(beta.*q) );
eta2 = y + ( vtil.*((1-sigma)./(alpha.*beta)-0.5)+(theta./(1-alpha.*beta)).*(1-sigma).*(1./(alpha.*beta) -1)+(1-sigma).*k./(beta.*q));

% Conditional likelihoods

% D2C market
l1 = (eta1 + sigma.*(vb-vtil)).*(eta1>=sigma.*(vtil-vb)).*(eta1<=sigma.*(vu-vb))./((sigma.^2).*(vu-vtil).*(vb-vl));
l2 = (sigma.*(vu-vl)-eta1).*(eta1>=sigma.*(vtil-vl)).*(eta1<=sigma.*(vu-vl))./((sigma.^2).*(vu-vtil).*(vb-vl));
l3 = l1+l2;

% D2D market
l5 = (eta2 + sigma.*vb-0.5.*vtil).*(eta2>=0.5.*vtil-sigma.*vb).*(eta2<=0.5.*vu-sigma.*vb)./(0.5*sigma.*(vu-vtil).*(vb-vl));
l6 = (0.5*vu-sigma.*vl-eta2).*(eta2>=0.5*vtil-sigma.*vl).*(eta2<=0.5*vu-sigma.*vl)./(0.5*sigma.*(vu-vtil).*(vb-vl));
l7 = l5 + l6;

ll = log(l3.*index1 + l7.*index2);
ll(isinf(-ll)) = log(0.000001);

