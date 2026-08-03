function [w,fval,maxiter,difvh,difeh] = root2dmleuniiter3q_rpt(alpha,beta,theta,gamma0,vu,vl,sigma,k,d,q,amt,iter,gammae,ef0,vt0,rpt)

% Set sample size and scale trade size by amount outstanding
N = size(q,1);
qscale = q./amt;

% Set tolerance level
tol = 0.0001;

% Initialize variables
dife = ones(N,1);
difv = ones(N,1);
ef = ef0*ones(N,1);
vt = vt0*ones(N,1);

i=1;
while ( max( (abs(dife)>tol) ) == 1 || max( (abs(difv)> tol) ) ==1 ) && i<=iter
      
    % Find new effort by iterating based on FOC with vtilde and current
    % effort
    ai = max(0.000001,ef(:,i));
    gammai = gamma0.*exp( gammae.*ai );
    Fei = -exp(-gammai.*qscale).*(-gammai.*qscale).*gammae;
    efi = ( Fei.*(0.5-sigma).*(q/2).*( (vu-vt(:,i)).^2)./(vu-vl) )./(2*d);
     
    ef(:,i+1) = real(efi);
 
    % Quadratic in e search costs
    si = d.*(real(ef(:,i)).^2);
    gammai = gamma0.*exp( gammae.*real(ef(:,i)) );
   
    Fi = 1-exp(-gammai.*qscale);
    Ai = sigma + Fi.*(0.5-sigma);
    Bi = ( (1-alpha.*beta)./(alpha.*beta) ) * 2 .* (vu - vl);
    Di = 2*(vu-vl).*((1-rpt).*theta - theta./(alpha.*beta) - k./(q.*beta)-si./q ); % rpt turns off inventory cost and coupon
    vti = ( ( 2*Ai.*vu+Bi-( (2*Ai.*vu+Bi).^2 - 4*Ai.*(Ai.*vu.^2+Di) ).^(0.5) ) ./ ( 2*Ai) ); % Uses the smaller solution to the quadratic so that v*<vh.
    
    % Find vtilde
    vt(:,i+1) = max(min(real(vti),vu-0.000001),vl+0.000001); % Minimum vtil can't be within 1e-04 of vl, vu;
   
    % Measure tolerance level
    dife = ef(:,i+1)-ef(:,i);
    difv = vt(:,i+1)-vt(:,i);
    
    i = i+1;
    
end

% Compute estimation error
% Effort
ai = max(0.000001,ef(:,i-1));
gammai = gamma0.*exp( gammae.*ai );
Fei = -exp(-gammai.*qscale).*(-gammai.*qscale).*gammae;
efi = ( Fei.*(0.5-sigma).*(q/2).*( (vu-vt(:,i-1)).^2)./(vu-vl) )./(2*d);
difeh = ef(:,i-1) - real(efi);

% Trade threshold
si = d.*(real(ef(:,i-1)).^2);
gammai = gamma0.*exp( gammae.*real(ef(:,i-1)) );
Fi = 1-exp(-gammai.*qscale);
Ai = sigma + Fi.*(0.5-sigma);
Bi = ( (1-alpha.*beta)./(alpha.*beta) ) * 2 .* (vu - vl);
Di = 2*(vu-vl).*((1-rpt).*theta - theta./(alpha.*beta) - k./(q.*beta)-si./q ); % rpt turns off inventory cost and coupon
vti = ( ( 2*Ai.*vu+Bi-( (2*Ai.*vu+Bi).^2 - 4*Ai.*(Ai.*vu.^2+Di) ).^(0.5) ) ./ ( 2*Ai) ); % Uses the smaller solution to the quadratic so that v*<vh.
difvh = vt(:,i-1) - max(min(real(vti),vu-0.000001),vl+0.000001); % Minimum vtil can't be within 1e-04 of vl, vu;

maxiter = i;
fval = sqrt(sum((difeh.^2 + difvh.^2)));
w = [vt(:,i) ef(:,i)];
