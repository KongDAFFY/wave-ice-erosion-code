% ===============================================================
%  step2_digitise_interface.m
%
%  Manual digitisation of the ice-water interface on rectified
%  images. For each image, interface points are clicked one by one;
%  the pixel coordinates are stored per image in a .mat file.
%
%  Pipeline position: Step 2 (after step1_rectify_images).
%
%  INTERACTION
%    Left click : add a point
%    Backspace  : undo last point
%    Enter      : finish current image, go to next
%    q          : quit (saves points collected so far)
% ===============================================================
clearvars
close all
clc

%% ===== Settings =====
inputFolder  = './rectified_manual';
outputMat    = './manual_interface_clicks.mat';
ext = '*.png';

imgs = dir(fullfile(inputFolder, ext));
if isempty(imgs)
    error('No images found in "%s" matching "%s".', inputFolder, ext);
end

data = struct('filename', {}, 'points_xy', {});

fprintf('Found %d images.\n', numel(imgs));
fprintf('Controls: LEFT click add | Backspace undo | Enter next image | q quit\n');

fig = figure('Name','Manual interface picker', 'NumberTitle','off');

for k = 1:numel(imgs)

    fname = imgs(k).name;
    I = imread(fullfile(inputFolder, fname));

    clf(fig);
    ax = axes(fig);
    imshow(I, 'Parent', ax);
    title(ax, sprintf(['%d/%d  %s\n' ...
        'Left click: add | Backspace: undo | Enter: next | q: quit'], ...
        k, numel(imgs), fname), ...
        'Interpreter','none');
    hold(ax,'on');

    % Enable zoom/pan (use toolbar or scroll)
    zoom(fig,'on');
    pan(fig,'on');
    set(fig, 'Pointer', 'crosshair');

    pts = [];  % Nx2
    hScatter = scatter(ax, nan, nan, 30, 'r', 'filled');

    doneThisImage = false;
    quitAll = false;

    while ~doneThisImage
        wasKey = waitforbuttonpress;  % 1 = keypress, 0 = mouse click

        if wasKey == 1
            key = get(fig, 'CurrentCharacter');

            if strcmp(key, char(13))          % Enter
                doneThisImage = true;

            elseif double(key) == 8           % Backspace
                if ~isempty(pts)
                    pts(end,:) = [];
                    set(hScatter, 'XData', pts(:,1), 'YData', pts(:,2));
                end

            elseif strcmpi(key, 'q')          % Quit
                quitAll = true;
                doneThisImage = true;

            else
                % ignore other keys
            end

        else
            % Mouse click: add a point (only left click)
            sel = get(fig, 'SelectionType');  % 'normal' = left click
            if ~strcmp(sel, 'normal')
                continue
            end

            cp = get(ax, 'CurrentPoint');
            x = cp(1,1);
            y = cp(1,2);

            [h, w, ~] = size(I);
            if x >= 1 && x <= w && y >= 1 && y <= h
                pts(end+1,:) = [x y]; %#ok<AGROW>
                set(hScatter, 'XData', pts(:,1), 'YData', pts(:,2));
            end
        end
    end

    data(k).filename  = fname;
    data(k).points_xy = pts;

    fprintf('Image %d: saved %d points (%s)\n', k, size(pts,1), fname);

    if quitAll
        data = data(1:k); % trim
        break
    end
end

save(outputMat, 'data');
fprintf('Saved clicks to: %s\n', outputMat);
