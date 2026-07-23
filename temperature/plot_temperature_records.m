% ===============================================================
%  plot_temperature_records.m
%
%  Publication-quality plots of the iButton temperature records
%  for Tests 1 and 2, including the definition of the thermal
%  driving DeltaT: the temperature of sensor T2 at the moment
%  sensor T3 first crosses 0 degC (marked with an arrow and an
%  annotation box).
%
%  Sensor channels are re-ordered per test so that curves T1-T4
%  correspond to the same physical positions in both tests.
%
%  INPUT : ../data/Test1_temperature.mat, ../data/Test2_temperature.mat
%          (variables: time, temperatures)
%  OUTPUT: Test1_temperature.pdf, Test2_temperature.pdf
% ===============================================================
clear; clc; close all;

% ==========================================
% GLOBAL PUBLICATION & EXPORT SETTINGS
% ==========================================
fontSize_Axes   = 14;
fontSize_Labels = 16;
fontSize_Legend = 12;
fontSize_Note   = 13;
lineWidth_Main  = 2.0;
lineWidth_Arrow = 1.2;
markerSize_Head = 5;
fontName        = 'Arial';

% Export settings
saveFiles       = true;    % set true to export figures
exportFormat    = '.pdf';  % '.pdf' recommended for LaTeX; also '.png' or '.eps'
exportDPI       = 300;     % resolution for bitmaps (ignored for PDF)
% ==========================================

datadir = '../data';
files = {'Test1_temperature.mat', 'Test2_temperature.mat'};

for f = 1:length(files)
    [~, baseName, ~] = fileparts(files{f});
    fileName = files{f};

    % 1. Load data
    S = load(fullfile(datadir, fileName));
    Time = datetime(S.time, 'InputFormat', 'dd/MM/yyyy HH:mm:ss:SSS');
    T_raw = S.temperatures;

    % 2. Sensor mapping (physical order differs between tests)
    if contains(fileName, 'Test1')
        T_final = [T_raw(:,2), T_raw(:,4), T_raw(:,3), T_raw(:,1)];
    else
        T_final = [T_raw(:,4), T_raw(:,3), T_raw(:,2), T_raw(:,1)];
    end

    % 3. Cleaning: remove physically impossible values and spikes
    T_final(T_final > 100) = NaN;
    for col = 1:4
        dT = [0; abs(diff(T_final(:,col)))];
        T_final(dT > 10, col) = NaN;
    end

    T1 = T_final(:,1); T2 = T_final(:,2); T3 = T_final(:,3); T4 = T_final(:,4);

    % 4. Create figure
    % 'Units','inches' keeps the output size predictable for LaTeX
    fig = figure('Color','w', 'Units', 'inches', 'Position', [1, 1, 8, 6]);
    ax = axes('NextPlot', 'add', 'Box', 'on', 'XGrid', 'on', 'YGrid', 'on');

    % 5. Plot curves
    plot(Time, T_final, 'LineWidth', lineWidth_Main);
    yline(0, '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.0, 'HandleVisibility', 'off');

    % 6. DeltaT definition: T2 value at the instant T3 crosses 0 degC
    idx_cross = find(T3 >= 0, 1, 'first');
    if ~isempty(idx_cross)
        t_arrow = Time(idx_cross);
        val_T2 = T2(idx_cross);

        plot([t_arrow t_arrow], [0 val_T2], 'Color', 'k', 'LineWidth', lineWidth_Arrow, 'HandleVisibility', 'off');
        plot(t_arrow, val_T2, '^', 'Color', 'k', 'MarkerFaceColor', 'k', 'MarkerSize', markerSize_Head, 'HandleVisibility', 'off');

        text_x = t_arrow + (max(Time) - min(Time))*0.06;
        info_str = sprintf(' T_3 = 0 °C, T_2 = %.2f °C ', val_T2);

        text(text_x, val_T2/2, info_str, ...
            'FontSize', fontSize_Note, 'FontName', fontName, 'FontWeight', 'bold', ...
            'BackgroundColor', 'w', 'EdgeColor', 'k', 'LineWidth', 1.2, ...
            'Margin', 6, 'Interpreter', 'tex');
    end

    % 7. Apply publication styling
    xlabel('Time', 'FontSize', fontSize_Labels, 'FontName', fontName);
    ylabel('Temperature (°C)', 'FontSize', fontSize_Labels, 'FontName', fontName);
    title(['Measurement Data: ', baseName], 'FontSize', fontSize_Labels + 2, 'FontName', fontName, 'Interpreter', 'none');

    legend({'T1', 'T2', 'T3', 'T4'}, 'Location', 'best', 'FontSize', fontSize_Legend, 'FontName', fontName);

    set(ax, 'FontSize', fontSize_Axes, 'FontName', fontName, 'LineWidth', 1.2);
    xtickformat('HH:mm:ss');

    % Dynamic y-limits
    all_data = T_final(~isnan(T_final));
    if ~isempty(all_data)
        ylim([min(all_data)-5, max(all_data)+12]);
    end

    % 8. Export
    if saveFiles
        exportName = [baseName, exportFormat];
        % exportgraphics preserves resolution and crops white space
        exportgraphics(fig, exportName, 'Resolution', exportDPI, 'ContentType', 'vector');
        fprintf('Saved: %s\n', exportName);
    end
end
