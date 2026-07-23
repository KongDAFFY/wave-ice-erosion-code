% ===============================================================
%  step3_scale_pixels_to_cm.m
%
%  Convert digitised interface points from pixels to centimetres.
%  For each image, the endpoints of a vertical and a horizontal
%  reference object of known physical length are clicked; the
%  resulting cm/px scale factors are applied to the interface
%  points from step2.
%
%  Pipeline position: Step 3 (after step2_digitise_interface).
%
%  Reference lengths used in the experiments:
%    Test 1:  Lvert_cm = 50,    Lhoriz_cm = 133
%    Test 2:  Lvert_cm = 32.7,  Lhoriz_cm = 48.5
%
%  INTERACTION (per image)
%    1) Click VERTICAL reference endpoints: top, then bottom
%    2) Click HORIZONTAL reference endpoints: left, then right
%    3) Press Enter to advance
% ===============================================================
clearvars
close all
clc

%% ===== Inputs =====
imgFolder = './rectified_manual';
clickMat  = './manual_interface_clicks.mat';         % from step2
outMat    = './manual_interface_clicks_scaled.mat';

% Known physical reference lengths (EDIT per test)
Lvert_cm  = 50;     % vertical reference length in cm   (Test 1 value)
Lhoriz_cm = 133;    % horizontal reference length in cm (Test 1 value)

% Coordinate convention for output:
% If true: Y_cm = 0 at bottom, increasing upward (lab convention)
% If false: Y_cm = 0 at top, increasing downward (image convention)
useBottomAsZero = true;

%% ===== Load digitised interface points =====
S = load(clickMat);   % expects S.data
data = S.data;

if isempty(data)
    error('No data found in %s', clickMat);
end

%% ===== Loop per image: click scale references and convert =====
fig = figure('Name','Click scale references', 'NumberTitle','off');
scaled = struct('filename', {}, ...
                'points_xy_px', {}, ...
                'points_XY_cm', {}, ...
                'cm_per_px_x', {}, ...
                'cm_per_px_y', {}, ...
                'ref_vertical_px', {}, ...
                'ref_horizontal_px', {});

for k = 1:numel(data)
    fname = data(k).filename;
    imgPath = fullfile(imgFolder, fname);
    if ~exist(imgPath,'file')
        error('Image not found: %s', imgPath);
    end

    I = imread(imgPath);
    [Hpx, Wpx, ~] = size(I);

    clf(fig);
    ax = axes(fig);
    imshow(I, 'Parent', ax); hold(ax,'on');
    set(fig,'Pointer','crosshair');
    zoom(fig,'on'); pan(fig,'on');

    title(ax, sprintf(['%d/%d  %s\n' ...
        '1) Click VERTICAL reference: top end then bottom end\n' ...
        '2) Click HORIZONTAL reference: left end then right end'], ...
        k, numel(data), fname), 'Interpreter','none');

    %% --- Click vertical reference endpoints
    disp('Click VERTICAL reference endpoints: top then bottom');
    [xv, yv] = ginput(2);
    plot(ax, xv, yv, 'g-o', 'LineWidth', 2, 'MarkerFaceColor','g');

    dY = abs(yv(2) - yv(1));   % vertical pixel span
    if dY < 1
        error('Vertical reference dY is too small. Reclick.');
    end
    cm_per_px_y = Lvert_cm / dY;

    %% --- Click horizontal reference endpoints
    disp('Click HORIZONTAL reference endpoints: left then right');
    [xh, yh] = ginput(2);
    plot(ax, xh, yh, 'c-o', 'LineWidth', 2, 'MarkerFaceColor','c');

    dX = abs(xh(2) - xh(1));   % horizontal pixel span
    if dX < 1
        error('Horizontal reference dX is too small. Reclick.');
    end
    cm_per_px_x = Lhoriz_cm / dX;

    %% --- Scale the digitised interface points
    pts_px = data(k).points_xy;   % Nx2 [x y]
    if isempty(pts_px)
        pts_cm = zeros(0,2);
    else
        X_cm = pts_px(:,1) * cm_per_px_x;

        if useBottomAsZero
            % y=1 is top in images; convert so Y=0 at bottom
            Y_cm = (Hpx - pts_px(:,2)) * cm_per_px_y;
        else
            % image convention: Y=0 at top
            Y_cm = pts_px(:,2) * cm_per_px_y;
        end

        pts_cm = [X_cm, Y_cm];

        % overlay interface points as a visual check
        scatter(ax, pts_px(:,1), pts_px(:,2), 25, 'r', 'filled');
    end

    % Show computed scales
    txt = sprintf('cm/px:  x=%.4g, y=%.4g', cm_per_px_x, cm_per_px_y);
    text(ax, 10, 20, txt, 'Color','y', 'FontSize', 12, 'FontWeight','bold');

    drawnow;

    %% --- Save to struct
    scaled(k).filename          = fname;
    scaled(k).points_xy_px      = pts_px;
    scaled(k).points_XY_cm      = pts_cm;
    scaled(k).cm_per_px_x       = cm_per_px_x;
    scaled(k).cm_per_px_y       = cm_per_px_y;
    scaled(k).ref_vertical_px   = [xv(:), yv(:)];
    scaled(k).ref_horizontal_px = [xh(:), yh(:)];

    input('Press Enter for next image...');
end

save(outMat, 'scaled');
fprintf('Saved scaled results to: %s\n', outMat);
