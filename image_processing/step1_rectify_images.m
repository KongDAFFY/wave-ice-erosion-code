% ===============================================================
%  step1_rectify_images.m
%
%  Interactive projective rectification of extracted frames.
%  For each image, the four corners of a known rectangular
%  reference in the scene are clicked (TL -> TR -> BR -> BL); a
%  homography is fitted and the image is warped onto the ideal
%  rectangle. Rectified images and a side-by-side summary figure
%  are written to the output folder.
%
%  Pipeline position: Step 1 (after step0_extract_frames).
%
%  INTERACTION
%    For each image: click the 4 reference corners in order
%    TL -> TR -> BR -> BL, then press Enter to advance.
% ===============================================================
clearvars
close all
clc

%% ================== SETTINGS ==================
inputFolder  = './selected';           % original (extracted) frames
outputFolder = './rectified_manual';   % rectified images saved here
if ~exist(outputFolder,'dir'), mkdir(outputFolder); end

ext = '*.png';                         % adjust if jpg/tif

% To process an explicit subset, set useExplicitList = true and
% fill filesToDo; otherwise all matching files are processed.
% filesToDo = {
%     'Test1_clip1_frame_00h10m37s.png'
%     'Test1_clip1_frame_00h15m37s.png'
%     'Test1_clip2_frame_00h22m27s.png'
% };
useExplicitList = false;

%% ================== GET FILE LIST ==================
if useExplicitList
    imgs = cellfun(@(f) struct('name', f), filesToDo);
else
    d = dir(fullfile(inputFolder, ext));
    if isempty(d)
        error('No images found in "%s" matching "%s".', inputFolder, ext);
    end
    imgs = arrayfun(@(s) struct('name', s.name), d);
end

numToDo = numel(imgs);
fprintf('Will process %d image(s).\n', numToDo);

% Storage for the final side-by-side figure
Iorig_all = cell(numToDo,1);
Irect_all = cell(numToDo,1);
timeTag   = cell(numToDo,1);   % e.g. '00h10m37s'

%% ================== MAIN LOOP (CLICK & RECTIFY) ==================
for k = 1:numToDo
    inName = imgs(k).name;
    inPath = fullfile(inputFolder, inName);

    if ~exist(inPath,'file')
        error('File not found: %s', inPath);
    end

    I = imread(inPath);
    Iorig_all{k} = I;

    % ---- extract timestamp tag like 00h10m37s from filename
    m = regexp(inName, '(\d{2}h\d{2}m\d{2}s)', 'match', 'once');
    if isempty(m)
        % fallback: anything after "frame_"
        m = regexp(inName, 'frame_([^\.]+)', 'tokens', 'once');
        if ~isempty(m), m = m{1}; end
    end
    if isempty(m)
        m = sprintf('img%02d', k);
    end
    timeTag{k} = m;

    % ---- show and click 4 corners
    figure(1); clf;
    imshow(I);
    title(sprintf(['%d/%d  %s\n' ...
        'Click 4 corners in order: TL -> TR -> BR -> BL'], ...
        k, numToDo, inName), 'Interpreter','none');

    [x, y] = ginput(4);

    imgPts = [x(1) y(1);   % TL
              x(2) y(2);   % TR
              x(3) y(3);   % BR
              x(4) y(4)];  % BL

    % ---- target rectangle size (in pixels)
    w = norm(imgPts(2,:) - imgPts(1,:));   % TL->TR
    h = norm(imgPts(4,:) - imgPts(1,:));   % TL->BL

    worldPts = [0 0;
                w 0;
                w h;
                0 h];

    % ---- rectify
    tform = fitgeotrans(imgPts, worldPts, 'projective');
    Rout  = imref2d([round(h) round(w)], [0 w], [0 h]);
    Irect = imwarp(I, tform, 'OutputView', Rout);
    Irect_all{k} = Irect;

    % ---- save rectified file (timestamp included)
    [~, base, ext0] = fileparts(inName);
    outName = sprintf('%s_rectified_%s%s', base, timeTag{k}, ext0);
    outPath = fullfile(outputFolder, outName);
    imwrite(Irect, outPath);

    % ---- quick preview
    figure(2); clf;
    subplot(1,2,1); imshow(I);     title(['Original  ' timeTag{k}], 'Interpreter','none');
    subplot(1,2,2); imshow(Irect); title(['Rectified  ' timeTag{k}], 'Interpreter','none');
    drawnow;

    fprintf('Saved rectified: %s\n', outPath);

    if k < numToDo
        input('Press Enter for next image...');
    end
end

%% ================== SUMMARY FIGURE ==================
fig = figure(10); clf;
t = tiledlayout(numToDo, 2, 'TileSpacing','compact', 'Padding','compact');

for k = 1:numToDo
    nexttile(2*k-1);
    imshow(Iorig_all{k});
    title(sprintf('Original  (%s)', timeTag{k}), 'Interpreter','none');

    nexttile(2*k);
    imshow(Irect_all{k});
    title(sprintf('Rectified (%s)', timeTag{k}), 'Interpreter','none');
end

title(t, 'Original (left) vs Rectified (right)', 'FontWeight','bold');

summaryTag = strjoin(timeTag, '__');
summaryName = sprintf('summary_original_vs_rectified__%s.png', summaryTag);
summaryPath = fullfile(outputFolder, summaryName);

exportgraphics(fig, summaryPath, 'Resolution', 200);
fprintf('Saved summary image: %s\n', summaryPath);

disp('Done.');
