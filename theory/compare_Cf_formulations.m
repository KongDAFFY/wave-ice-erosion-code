% ===============================================================
%  compare_Cf_formulations.m
%
%  Comparison of three formulations of the wave friction
%  coefficient Cf derived from Jonsson (1966):
%
%    (a) Exact solution of the implicit friction-factor relation,
%        expressed in closed form via the Lambert-W function
%        (see Appendix A of the paper);
%    (b) Jonsson's own logarithmic approximation;
%    (c) White's (1980) power-law fit Cf = 0.138 (a/ks)^(-0.4),
%        valid for a/ks = 30-300 (field scale).
%
%  Companion code for:
%    "Theoretical development of an operational wave-induced ice
%     erosion model through laboratory experiments"
%    (2026, preprint arXiv:2607.20118; submitted to Coastal Engineering)
%
%  REQUIREMENTS: MATLAB (base) + Symbolic Math Toolbox (lambertw).
% ===============================================================
clear; clc;

% ---------------------------------------------------------------
% Range of relative excursion a/ks
% ---------------------------------------------------------------
ak = logspace(0, 4, 300);   % a/ks from 10^0 to 10^4

% ---------------------------------------------------------------
% Analytical constants
% ---------------------------------------------------------------
C1 = 1.2 * log(10);   % constant in the implicit boundary-layer relation
const_W = 1.916;      % constant from the analytical Lambert-W inversion

% ---------------------------------------------------------------
% Compute solutions
% ---------------------------------------------------------------
% Boundary-layer thickness ratio delta/ks via Lambert-W
Y = (C1 .* ak) ./ lambertw(C1 .* ak);     % Y = 30*delta/ks
delta_over_k = Y / 30;

% (a) Exact Lambert-W solution
Cf_full = (log(10) ./ (4 .* lambertw(const_W .* ak))).^2;

% (b) Jonsson's logarithmic approximation
Cf_approx = 0.0604 ./ (log10(22 .* delta_over_k)).^2;

% (c) White's power-law fit
Cf_power = 0.138 .* ak.^(-0.4);

% ---------------------------------------------------------------
% Plotting
% ---------------------------------------------------------------
figure('Color','w','Position',[100 100 800 500]);
loglog(ak, Cf_full,  'k-', 'LineWidth', 2); hold on;
loglog(ak, Cf_approx,'g-', 'LineWidth', 2);
loglog(ak, Cf_power, 'r--','LineWidth', 2);

grid on; box on;
xlabel('$a/k_s$', 'Interpreter','latex', 'FontSize',13);
ylabel('$C_f$',   'Interpreter','latex', 'FontSize',13);
title('Comparison of $C_f$ formulations', ...
      'Interpreter','latex', 'FontSize',14);

legend({'Exact (Lambert-W)', ...
        'Jonsson''s approximation', ...
        'White''s power law $0.138\,(a/k_s)^{-0.4}$'}, ...
        'Location','southwest', 'Interpreter','latex', 'FontSize',12);

set(gca,'FontSize',12);
