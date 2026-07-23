% ===============================================================
%  step4_transform_to_xz.m
%
%  Translate the scaled interface points into the physical X-Z
%  coordinate system used in the paper: x = 0 at the initial ice
%  front, z = 0 at the mean water level (MSL), z positive upward.
%  The two origins are defined interactively per image.
%
%  Pipeline position: Step 4 (after step3_scale_pixels_to_cm).
%
%  INTERACTION (per image)
%    - Zoom/pan as needed, press Enter in the Command Window
%    1) Click ONE point on the x = 0 reference
%    2) Click ONE point at z = 0 (MSL)
% ===============================================================
clearvars
close all
clc

%% ===== Inputs =====
imgFolder  = './rectified_manual';
inMat      = './manual_interface_clicks_scaled.mat';   % contains "scaled"
outMat     = './interface_in_XZ_coords.mat';

S = load(inMat);
if ~isfield(S,'scaled')
    error('Expected variable "scaled" in %s', inMat);
end
scaled = S.scaled;

%% ===== Output struct =====
coord = struct( ...
    'filename', {}, ...
    'points_xy_px', {}, ...
    'x0_px', {}, ...           % pixel x origin (x=0)
    'y0_px', {}, ...           % pixel y origin (z=0)
    'cm_per_px_x', {}, ...
    'cm_per_px_y', {}, ...
    'points_XZ_cm', {} ...     % Nx2 [X_cm, Z_cm]
);

%% ===== Loop through images =====
fig = figure('Name','Define x=0 and z=0 per image', 'NumberTitle','off');

for k = 1:numel(scaled)

    fname = scaled(k).filename;
    imgPath = fullfile(imgFolder, fname);
    I = imread(imgPath);

    pts_px = scaled(k).points_xy_px;
    sx = scaled(k).cm_per_px_x;
    sy = scaled(k).cm_per_px_y;

    clf(fig);
    ax = axes(fig);
    imshow(I, 'Parent', ax); hold(ax,'on');
    set(fig,'Pointer','crosshair');

    if ~isempty(pts_px)
        scatter(ax, pts_px(:,1), pts_px(:,2), 20, 'r', 'filled');
    end

    title(ax, sprintf([ ...
        '%d/%d  %s\n' ...
        '1) Click ONE point on x=0 reference\n' ...
        '2) Click ONE point on z=0 (MSL)\n'], ...
        k, numel(scaled), fname), 'Interpreter','none');

    % ---- ZOOM/PAN PHASE (no GUI blocking)
    zoom(fig,'on'); pan(fig,'on');
    disp('Adjust view using zoom/pan. When ready, click into Command Window and press Enter.');
    input('Ready to click? Press Enter: ', 's');
    zoom(fig,'off'); pan(fig,'off');

    % ---- Click x=0
    disp('Click ONE point where x = 0');
    [x0_px, y_tmp] = ginput(1);
    plot(ax, x0_px, y_tmp, 'yo', 'MarkerFaceColor','y', 'MarkerSize',8);
    text(ax, x0_px+10, y_tmp, 'x=0', 'Color','y', 'FontWeight','bold');

    % ---- Click z=0
    disp('Click ONE point where z = 0 (MSL)');
    [x_tmp, y0_px] = ginput(1);
    plot(ax, x_tmp, y0_px, 'co', 'MarkerFaceColor','c', 'MarkerSize',8);
    text(ax, x_tmp+10, y0_px, 'z=0', 'Color','c', 'FontWeight','bold');

    % ---- Convert to X-Z
    if isempty(pts_px)
        XZ_cm = zeros(0,2);
    else
        X_cm = (pts_px(:,1) - x0_px) * sx;
        Z_cm = (y0_px - pts_px(:,2)) * sy;   % positive upward
        XZ_cm = [X_cm, Z_cm];
    end

    coord(k).filename     = fname;
    coord(k).points_xy_px = pts_px;
    coord(k).x0_px        = x0_px;
    coord(k).y0_px        = y0_px;
    coord(k).cm_per_px_x  = sx;
    coord(k).cm_per_px_y  = sy;
    coord(k).points_XZ_cm = XZ_cm;

    fprintf('Saved origins for %s\n', fname);
end

%% ===== Save =====
save(outMat, 'coord');
fprintf('Saved coordinate-transformed interface to: %s\n', outMat);
