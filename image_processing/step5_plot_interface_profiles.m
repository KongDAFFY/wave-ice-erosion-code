% ===============================================================
%  step5_plot_interface_profiles.m
%
%  Plot the digitised ice-water interface profiles (X-Z, cm) at
%  successive times in a greyscale scheme (light = early, dark =
%  late), after windowing and robust outlier removal.
%
%  Pipeline position: Step 5 (after step4_transform_to_xz).
%
%  NOTE on time labels: frame timestamps encode elapsed video time.
%  For Test 2 the first analysed frame is at t = 2 min, so a
%  labelOffset_min = -2 was applied to express labels as time since
%  the start of wave action. Use 0 for Test 1.
% ===============================================================
clearvars
close all
clc

%% ===== Load =====
inMat = './interface_in_XZ_coords.mat';
S = load(inMat);
coord = S.coord;

%% ===== User controls =====
xMax_cm = 20;      % hard cutoff to remove runaway anomaly (40 for Test 2)
xMin_cm = -5;

zMin_cm = -18;     % set NaN to disable
zMax_cm =  14;

useRobustXOutlier = true;
robustK = 6;

labelOffset_min = 0;   % 0 for Test 1; -2 for Test 2 (see header note)

%% ===== Greyscale scheme (light -> dark) =====
N = numel(coord);
greyVals = linspace(0.80, 0.15, N);

%% ===== Plot =====
figure; hold on; grid on;

hLegend = gobjects(0);
labels  = {};

for k = 1:N
    XZ = coord(k).points_XZ_cm;
    if isempty(XZ), continue; end

    x = XZ(:,1);
    z = XZ(:,2);

    % --- hard x cutoff
    keep = (x >= xMin_cm) & (x <= xMax_cm);

    % --- optional z window
    if ~isnan(zMin_cm), keep = keep & (z >= zMin_cm); end
    if ~isnan(zMax_cm), keep = keep & (z <= zMax_cm); end

    x = x(keep);  z = z(keep);
    if numel(x) < 2, continue; end

    % --- robust x outlier removal
    if useRobustXOutlier
        medx = median(x, 'omitnan');
        madx = median(abs(x - medx), 'omitnan');
        if madx > 0
            keep2 = abs(x - medx) <= robustK * madx;
            x = x(keep2);  z = z(keep2);
        end
    end
    if numel(x) < 2, continue; end

    % --- thin connector line, excluded from legend
    hLine = plot(x, z, '-', 'Color', [0.2 0.2 0.2], 'LineWidth', 0.6);
    set(get(get(hLine,'Annotation'),'LegendInformation'), 'IconDisplayStyle', 'off');

    % --- markers (this handle goes to legend)
    g = greyVals(k);
    hMk = plot(x, z, '.', 'Color', [g g g], 'MarkerSize', 14);

    % --- time label from filename timestamp
    fname = coord(k).filename;
    t = regexp(fname, '(\d{2})h(\d{2})m(\d{2})s', 'tokens', 'once');

    if ~isempty(t)
        mm = str2double(t{2}) + labelOffset_min;
        lab = sprintf('after %d min', mm);
    else
        lab = sprintf('profile %d', k);
    end

    hLegend(end+1) = hMk;  %#ok<AGROW>
    labels{end+1}  = lab;  %#ok<AGROW>
end

xlabel('x (cm)');
ylabel('z (cm)');
title('Ice-water interface (experiment)');
axis equal;

legend(hLegend, labels, 'Location','northeast');
