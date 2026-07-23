%% ============================================================
%  compare_theory_experiment.m
%
%  Compare measured ice-front erosion profiles (dots) against the
%  theoretical depth-resolved erosion Xm(z,t) (lines), including
%  calibration of the velocity-scaling parameter alpha.
%
%  Companion code for:
%    "Theoretical development of an operational wave-induced ice
%     erosion model through laboratory experiments"
%    (2026, preprint arXiv:2607.20118; submitted to Coastal Engineering)
%
%  METHOD
%  ------
%  1. The full Jonsson (1966) friction coefficient is used via its
%     exact Lambert-W solution (appropriate at laboratory scale,
%     a1m/ks ~ 6), replacing the power-law fit valid only at field
%     scale (a1m/ks = 30-300).
%  2. Alpha is calibrated by least squares restricted to z < -H/2,
%     i.e. below the wave trough, where the formulation applies
%     without splash-zone effects.
%  3. The contact-time correction f(z) = acos(2z/H)/pi is applied in
%     the splash zone only; it does not affect the alpha calibration.
%
%  OUTPUT
%  ------
%  Four vector PDF figures saved to figdir:
%    comparison_Test1_results.pdf    -- Test 1, without f(z)  (Results)
%    comparison_Test2_results.pdf    -- Test 2, without f(z)  (Results)
%    comparison_Test1_discussion.pdf -- Test 1, with f(z)     (Discussion)
%    comparison_Test2_discussion.pdf -- Test 2, with f(z)     (Discussion)
%
%  Absolute waterline differences (z = 0) are printed for the
%  f(z)-corrected set.
%
%  REQUIREMENTS
%  ------------
%  MATLAB (base) + Symbolic Math Toolbox (for lambertw).
%  Input data: ../data/Test1_interface_in_XZ_coords.mat
%              ../data/Test2_interface_in_XZ_coords.mat
% ============================================================
clearvars; close all; clc;

%% -------------------- User settings --------------------
RUN_CALIBRATION = true;   % true = find best alpha; false = use stored value

datadir = '../data';      % location of interface .mat files
figdir  = './figures';    % output folder for PDF figures
SAVE_FIGURES = true;

%% -------------------- Define tests --------------------
tests(1).name    = 'Test 1 (T = 1.54 s)';
tests(1).matfile = fullfile(datadir, 'Test1_interface_in_XZ_coords.mat');
tests(1).H       = 0.08;    % m, effective incident wave height
tests(1).T       = 1.54;    % s, wave period
tests(1).d       = 0.31;    % m, water depth
tests(1).DeltaT  = 9.73;    % degC, thermal driving
tests(1).t_end   = 1800;    % s, test duration
tests(1).dt_plot = 600;     % s, snapshot interval
tests(1).alpha_fit = 1.0;   % initial guess / stored value

tests(2).name    = 'Test 2 (T = 0.87 s)';
tests(2).matfile = fullfile(datadir, 'Test2_interface_in_XZ_coords.mat');
tests(2).H       = 0.117;   % m
tests(2).T       = 0.87;    % s
tests(2).d       = 0.31;    % m
tests(2).DeltaT  = 16.86;   % degC
tests(2).t_end   = 1800;    % s
tests(2).dt_plot = 600;     % s
tests(2).alpha_fit = 1.0;   % initial guess / stored value

%% -------------------- Shared physical constants --------------------
ksi = 0.01;     % m  (ice surface roughness, ks)
Pr  = 13;       % Prandtl number
nu  = 1.3e-6;   % m^2/s  (kinematic viscosity)
phi = 0;        % wave incidence angle (rad)
Nz  = 250;      % depth discretisation points

%% -------------------- Experimental profile filter --------------------
xMax_cm =  40;
xMin_cm =  -5;
zMin_cm = -20;
zMax_cm =  14;
useRobustXOutlier = true;
robustK = 6;

%% ============================================================
%  PART 1: Calibration - find best alpha for each test
%          Optimisation region: z < -H/2 (below wave trough only)
% ============================================================
if RUN_CALIBRATION
    fprintf('\n====  Alpha calibration (below-trough region, full Jonsson Cf)  ====\n');
    for itest = 1:numel(tests)

        expProfiles = loadExpProfiles(tests(itest).matfile, ...
            xMin_cm, xMax_cm, zMin_cm, zMax_cm, useRobustXOutlier, robustK);
        if isempty(expProfiles)
            warning('No profiles for %s - skipping.', tests(itest).name);
            continue
        end

        t_snap = (0 : tests(itest).dt_plot : tests(itest).t_end).';
        expSel = selectClosestProfiles(expProfiles, t_snap);

        objFun = @(alpha) lsqObjective(alpha, tests(itest), t_snap, expSel, ...
                                       ksi, Pr, nu, phi, Nz);
        alpha_init = 1.0;
        opts = optimset('Display','off','TolX',1e-4,'TolFun',1e-8,'MaxIter',500);
        [alpha_opt, ~] = fminsearch(objFun, alpha_init, opts);
        alpha_opt = max(0.05, alpha_opt);

        tests(itest).alpha_fit = alpha_opt;
        fprintf('  %s:  alpha_fit = %.4f\n', tests(itest).name, alpha_opt);

        out_diag = computeTheory(tests(itest), alpha_opt, ksi, Pr, nu, phi, Nz);
        fprintf('    a1m/ks at z=0 = %.1f  (Jonsson power-law valid: 30-300)\n', ...
            out_diag.a1m_z(1) / ksi);
        fprintf('    Cf_pow(z=0) = %.4f,  Cf_full(z=0) = %.4f\n\n', ...
            out_diag.Cf_pow(1), out_diag.Cf_full(1));
    end
    fprintf('\n');
end

%% ============================================================
%  PART 2: Plot and save both figure sets
%          Set 1: without contact-time correction  -> Results section
%          Set 2: with    contact-time correction  -> Discussion section
% ============================================================
if SAVE_FIGURES && ~exist(figdir, 'dir')
    mkdir(figdir);
end

fprintf('====  Absolute differences at z=0 (Set 2 - with contact-time f(z))  ====\n\n');

for itest = 1:numel(tests)

    fprintf('--- %s ---\n', tests(itest).name);
    alpha_fit   = tests(itest).alpha_fit;
    H_cm        = tests(itest).H * 100;
    z_crest_cm  =  H_cm / 2;
    z_trough_cm = -H_cm / 2;

    %% -- Compute theory (both sets + benchmark)
    outRef = computeTheory(tests(itest), 1.0,      ksi, Pr, nu, phi, Nz);
    outFit = computeTheory(tests(itest), alpha_fit, ksi, Pr, nu, phi, Nz);

    t_snap       = outRef.t_snap;
    z_cm         = outRef.z * 100;

    % Set 1: without f(z) correction
    Xm_ref_noFz  = outRef.Xm_base * 100;   % [cm]
    Xm_fit_noFz  = outFit.Xm_base * 100;

    % Set 2: with f(z) correction
    Xm_ref_fz    = outRef.Xm_full * 100;   % [cm]
    Xm_fit_fz    = outFit.Xm_full * 100;

    % Depth mask for plotting (full water column below MSL)
    zMask = (z_cm >= zMin_cm) & (z_cm <= 0);
    z_plot = z_cm(zMask);

    %% -- Load experimental profiles
    expProfiles = loadExpProfiles(tests(itest).matfile, ...
        xMin_cm, xMax_cm, zMin_cm, zMax_cm, useRobustXOutlier, robustK);
    expSel = selectClosestProfiles(expProfiles, t_snap);

    %% -- Absolute differences at z=0 for Set 2
    fprintf('  Waterline differences  (theory with f(z)  vs  experiment):\n');
    fprintf('  %-12s  %-14s  %-14s  %-12s\n', 'Snapshot', 'Theory (cm)', 'Exp (cm)', '|diff| (cm)');
    for j = 1:numel(t_snap)
        if t_snap(j) == 0, continue; end   % skip t=0

        % Theory at z=0: interpolate
        th_z0 = interp1(z_cm, Xm_fit_fz(:,j), 0, 'linear', 'extrap');

        % Experiment at z=0: linear interpolation on available points.
        % Sort by z and deduplicate before calling interp1.
        ze = expSel(j).z_cm;
        xe = expSel(j).x_cm;
        if numel(ze) >= 2 && min(ze) <= 2 && max(ze) >= -2
            [ze_s, ix_s] = sort(ze);
            xe_s = xe(ix_s);
            [ze_u, ix_u] = unique(ze_s, 'last');
            xe_u = xe_s(ix_u);
            if numel(ze_u) >= 2
                exp_z0 = interp1(ze_u, xe_u, 0, 'linear', 'extrap');
            else
                exp_z0 = NaN;
            end
        else
            exp_z0 = NaN;
        end

        fprintf('  %-12s  %-14.2f  %-14.2f  %-12.2f\n', ...
            sprintf('t = %g min', t_snap(j)/60), th_z0, exp_z0, abs(th_z0 - exp_z0));
    end
    fprintf('\n');

    %% ---- SET 1: without contact-time correction (Results section) ----
    fig1 = figure(100 + itest); clf;
    set(fig1, 'Color','w', 'Position',[100 100 820 580]);
    hold on; grid on; box on;

    % Splash zone shading
    patch([-5 xMax_cm xMax_cm -5], ...
        [z_trough_cm z_trough_cm z_crest_cm z_crest_cm], ...
        [0.82 0.82 0.82], 'FaceAlpha',0.40, 'EdgeColor','none', ...
        'HandleVisibility','off');

    yline(0,           'k-',  'LineWidth',0.8,  'HandleVisibility','off');
    yline(z_crest_cm,  'k--', 'LineWidth',1.2,  'HandleVisibility','off');
    yline(z_trough_cm, 'k--', 'LineWidth',1.5,  'HandleVisibility','off');

    cmap = lines(numel(t_snap));
    hExp = gobjects(numel(t_snap),1);
    hFit = gobjects(numel(t_snap),1);
    hRef = gobjects(numel(t_snap),1);
    for j = 1:numel(t_snap)
        hExp(j) = plot(expSel(j).x_cm, expSel(j).z_cm, '.', ...
            'Color',cmap(j,:), 'MarkerSize',18);
        hFit(j) = plot(Xm_fit_noFz(zMask,j), z_plot, '-', ...
            'Color',cmap(j,:), 'LineWidth',2.5);
        hRef(j) = plot(Xm_ref_noFz(zMask,j), z_plot, '--', ...
            'Color',cmap(j,:), 'LineWidth',1.2);
    end

    xlabel('$X_m$ (cm)', 'Interpreter','latex', 'FontSize',13);
    ylabel('$z$ (cm)',   'Interpreter','latex', 'FontSize',13);
    title(sprintf(['%s: Experiment vs Theory  ' ...
        '[$\\alpha_{\\rm fit}=%.3f$;  full Jonsson $C_f$;  opt.\\ below trough]'], ...
        tests(itest).name, alpha_fit), 'Interpreter','latex', 'FontSize',11);
    set(gca,'YDir','normal','FontSize',11);
    ylim([zMin_cm 14]);  xlim([-2 xMax_cm]);

    legText = arrayfun(@(t) sprintf('Exp $t=%g$ min',t/60), t_snap, 'UniformOutput',false);
    hRD = plot(NaN,NaN,'k--','LineWidth',1.2);
    hFD = plot(NaN,NaN,'k-', 'LineWidth',2.5);
    hSD = patch(NaN,NaN,[0.82 0.82 0.82],'FaceAlpha',0.40,'EdgeColor','none');
    legend([hExp; hRD; hFD; hSD], ...
        [legText; {'Theory $\alpha=1$ (benchmark)'}; ...
         {sprintf('Theory $\\alpha_{\\rm fit}=%.3f$',alpha_fit)}; ...
         {'Splash zone (not optimised)'}], ...
        'Interpreter','latex','Location','northwest','FontSize',10);

    if SAVE_FIGURES
        fname = fullfile(figdir, sprintf('comparison_Test%d_results.pdf', itest));
        exportgraphics(fig1, fname, 'ContentType','vector');
        fprintf('  Saved Set 1: %s\n', fname);
    end

    %% ---- SET 2: with contact-time correction (Discussion section) ----
    fig2 = figure(200 + itest); clf;
    set(fig2, 'Color','w', 'Position',[150 150 820 580]);
    hold on; grid on; box on;

    patch([-5 xMax_cm xMax_cm -5], ...
        [z_trough_cm z_trough_cm z_crest_cm z_crest_cm], ...
        [0.82 0.82 0.82], 'FaceAlpha',0.40, 'EdgeColor','none', ...
        'HandleVisibility','off');

    yline(0,           'k-',  'LineWidth',0.8,  'HandleVisibility','off');
    yline(z_crest_cm,  'k--', 'LineWidth',1.2,  'HandleVisibility','off');
    yline(z_trough_cm, 'k--', 'LineWidth',1.5,  'HandleVisibility','off');

    hExp2 = gobjects(numel(t_snap),1);
    hFit2 = gobjects(numel(t_snap),1);
    hRef2 = gobjects(numel(t_snap),1);
    for j = 1:numel(t_snap)
        hExp2(j) = plot(expSel(j).x_cm, expSel(j).z_cm, '.', ...
            'Color',cmap(j,:), 'MarkerSize',18);
        hFit2(j) = plot(Xm_fit_fz(zMask,j), z_plot, '-', ...
            'Color',cmap(j,:), 'LineWidth',2.5);
        hRef2(j) = plot(Xm_ref_fz(zMask,j), z_plot, '--', ...
            'Color',cmap(j,:), 'LineWidth',1.2);
    end

    xlabel('$X_m$ (cm)', 'Interpreter','latex', 'FontSize',13);
    ylabel('$z$ (cm)',   'Interpreter','latex', 'FontSize',13);
    title(sprintf(['%s: Experiment vs Theory  ' ...
        '[$\\alpha_{\\rm fit}=%.3f$;  full Jonsson $C_f$;  contact-time $f(z)$;  opt.\\ below trough]'], ...
        tests(itest).name, alpha_fit), 'Interpreter','latex', 'FontSize',11);
    set(gca,'YDir','normal','FontSize',11);
    ylim([zMin_cm 14]);  xlim([-2 xMax_cm]);

    hRD2 = plot(NaN,NaN,'k--','LineWidth',1.2);
    hFD2 = plot(NaN,NaN,'k-', 'LineWidth',2.5);
    hSD2 = patch(NaN,NaN,[0.82 0.82 0.82],'FaceAlpha',0.40,'EdgeColor','none');
    legend([hExp2; hRD2; hFD2; hSD2], ...
        [legText; {'Theory $\alpha=1$ (benchmark, $+f(z)$)'}; ...
         {sprintf('Theory $\\alpha_{\\rm fit}=%.3f$ ($+f(z)$)',alpha_fit)}; ...
         {'Splash zone (contact-time corrected)'}], ...
        'Interpreter','latex','Location','northwest','FontSize',10);

    if SAVE_FIGURES
        fname = fullfile(figdir, sprintf('comparison_Test%d_discussion.pdf', itest));
        exportgraphics(fig2, fname, 'ContentType','vector');
        fprintf('  Saved Set 2: %s\n\n', fname);
    end

end

%% ============================================================
%  Helper functions
%% ============================================================

function out = computeTheory(tst, alpha, ksi, Pr, nu, phi, Nz)
% Compute theoretical erosion profiles Xm(z,t).
% Returns BOTH Xm_base (without contact-time f(z)) and Xm_full (with f(z)).
% Uses the full Jonsson (1966) Lambert-W friction coefficient throughout.
    g      = 9.81;
    H      = tst.H;  T = tst.T;  d = tst.d;  DeltaT = tst.DeltaT;
    t_end  = tst.t_end;  dt_plot = tst.dt_plot;

    z      = linspace(0, -d, Nz).';
    omega  = 2*pi/T;
    k0     = max(1e-6, min(omega^2/g, omega/sqrt(g*d)));
    k      = fzero(@(k) omega^2 - g*k.*tanh(k*d), k0);

    R      = cosh(k*(z + d)) / sinh(k*d);
    Rea    = (pi*H^2) / (2*T*nu) * (R.^2) * cos(phi);
    denom  = Rea.^0.1 + (3.84/sqrt(2))*(Pr^0.68 - 1);

    % Full Jonsson Cf via Lambert-W
    a1m_z     = (H/2) .* R;
    Cf_pow    = 0.138 .* (a1m_z / ksi).^(-0.4);
    Cf_full_z = (log(10) ./ (4 .* lambertw(1.916 .* a1m_z / ksi))).^2;
    Cf_ratio  = sqrt(Cf_full_z ./ Cf_pow);

    % Base melt rate (no contact-time correction)
    Vm_base = alpha * (H/T) * 0.0027 * cos(phi) .* (R.^0.8) ...
              .* (ksi/H)^0.2 ./ denom .* Cf_ratio * DeltaT;

    % Contact-time correction f(z) in splash zone
    f_contact = ones(Nz, 1);
    in_splash = (z >= -H/2) & (z <= H/2);
    f_contact(in_splash) = acos(2 * z(in_splash) / H) / pi;
    f_contact(z > H/2)   = 0;

    Vm_full = Vm_base .* f_contact;

    t_snap   = (0 : dt_plot : t_end).';
    Xm_base  = Vm_base * t_snap.';   % [m], Nz x Nt - WITHOUT f(z)
    Xm_full  = Vm_full * t_snap.';   % [m], Nz x Nt - WITH    f(z)

    out.z         = z;
    out.k         = k;
    out.R         = R;
    out.Rea       = Rea;
    out.a1m_z     = a1m_z;
    out.Cf_pow    = Cf_pow;
    out.Cf_full   = Cf_full_z;
    out.Cf_ratio  = Cf_ratio;
    out.f_contact = f_contact;
    out.t_snap    = t_snap;
    out.Vm_base   = Vm_base;
    out.Vm_full   = Vm_full;
    out.Xm_base   = Xm_base;
    out.Xm_full   = Xm_full;
end

% -------------------------------------------------------
function expProfiles = loadExpProfiles(matfile, xMin,xMax,zMin,zMax,useRob,robK)
% Load digitised interface profiles and apply the window/outlier filter.
    S = load(matfile);
    assert(isfield(S,'coord'),'MAT file must contain variable "coord".');
    coord = S.coord;
    expProfiles = struct('tsec',{},'x_cm',{},'z_cm',{},'label',{});

    for k = 1:numel(coord)
        XZ = coord(k).points_XZ_cm;
        if isempty(XZ), continue; end
        x = XZ(:,1);  z = XZ(:,2);

        keep = (x >= xMin) & (x <= xMax) & (z >= zMin) & (z <= zMax);
        x = x(keep);  z = z(keep);
        if numel(x) < 2, continue; end

        if useRob
            medx = median(x,'omitnan');
            madx = median(abs(x-medx),'omitnan');
            if madx > 0
                keep2 = abs(XZ(keep,1) - medx) <= robK*madx;
                tmpXZ = XZ(keep,:);
                x = tmpXZ(keep2,1);  z = tmpXZ(keep2,2);
            end
        end
        if numel(x) < 2, continue; end

        fname = coord(k).filename;
        tok   = regexp(fname,'(\d{2})h(\d{2})m(\d{2})s','tokens','once');
        if ~isempty(tok)
            tsec = str2double(tok{1})*3600 + str2double(tok{2})*60 + str2double(tok{3});
        else
            tsec = NaN;
        end
        expProfiles(end+1).tsec  = tsec;
        expProfiles(end).x_cm    = x;
        expProfiles(end).z_cm    = z;
        expProfiles(end).label   = sprintf('%.0f s', tsec);
    end
end

% -------------------------------------------------------
function expSel = selectClosestProfiles(expProfiles, t_snap)
% For each requested snapshot time, select the closest digitised profile.
    expSel = struct('tsec',{},'x_cm',{},'z_cm',{});
    tAll   = [expProfiles.tsec];
    for j = 1:numel(t_snap)
        [~,ix]         = min(abs(tAll - t_snap(j)));
        expSel(j).tsec = expProfiles(ix).tsec;
        expSel(j).x_cm = expProfiles(ix).x_cm;
        expSel(j).z_cm = expProfiles(ix).z_cm;
    end
end

% -------------------------------------------------------
function sse = lsqObjective(alpha, tst, t_snap, expSel, ksi, Pr, nu, phi, Nz)
% Sum of squared errors using only data below the wave trough (z < -H/2).
% Uses Xm_base (no f(z) correction) since f = 1 there regardless.
    if alpha <= 0, sse = 1e12; return; end

    z_trough = -tst.H / 2;
    out  = computeTheory(tst, alpha, ksi, Pr, nu, phi, Nz);
    z_m  = out.z;
    Xm_m = out.Xm_base;   % f=1 below trough, so Xm_base == Xm_full there

    sse = 0;
    for j = 1:numel(t_snap)
        if isempty(expSel(j).x_cm), continue; end
        x_exp = expSel(j).x_cm / 100;
        z_exp = expSel(j).z_cm / 100;

        below = z_exp < z_trough;
        x_exp = x_exp(below);  z_exp = z_exp(below);
        if isempty(x_exp), continue; end

        Xm_at_zexp = interp1(z_m, Xm_m(:,j), z_exp, 'linear', 'extrap');
        sse = sse + sum((x_exp - Xm_at_zexp).^2, 'omitnan');
    end
end
