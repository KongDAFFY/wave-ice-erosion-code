% ===============================================================
%  step0_extract_frames.m
%
%  Extract still frames at a fixed time interval from the GoPro
%  video recordings of a melting test. Recordings may be split
%  across two consecutive clips; global timestamps are preserved
%  in the output filenames (e.g. Test1_clip1_frame_00h10m37s.png).
%
%  Pipeline position: Step 0 of the ice-front digitisation chain
%    step0 (this) -> step1 rectify -> step2 digitise -> step3 scale
%    -> step4 transform -> step5 plot
%
%  EDIT the parameters block for each test (video files, start
%  offset t0, extraction interval).
% ===============================================================
clearvars
close all
clc

%% Parameters
videoFiles = { ...
    'GX010006.MP4', ...  % first clip (~20 min)
    'GX020006.MP4'  ...  % second clip (~12 min)
};
t0       = 37;    % s, start offset of first extracted frame
interval = 60;    % s, extraction interval

%% Open both VideoReaders and get their durations
vr1 = VideoReader(videoFiles{1});
vr2 = VideoReader(videoFiles{2});
dur1 = vr1.Duration;
dur2 = vr2.Duration;
totalDur = dur1 + dur2;

%% Build time stamps (in seconds) up to total duration
times = t0 : interval : totalDur;
if isempty(times)
    error('No time stamps within the total video length.');
end

%% Extraction loop
for k = 1:numel(times)
    tt = times(k);

    % Decide which file & local time
    if tt <= dur1
        vr = vr1;
        localT = tt;
        clipIdx = 1;
    else
        vr = vr2;
        localT = tt - dur1;
        clipIdx = 2;
    end

    % Seek & read
    vr.CurrentTime = localT;
    frame = readFrame(vr);   % full-resolution frame

    % Build filename: global timestamp + clip index
    H = floor(tt/3600);
    M = floor(mod(tt,3600)/60);
    S = round(mod(tt,60));
    fname = sprintf('Test1_clip%d_frame_%02dh%02dm%02ds.png', ...
                    clipIdx, H, M, S);

    % Save
    imwrite(frame, fname);
    fprintf('Saved %s  (global t=%.0fs, file %d @ t=%.0fs)\n', ...
            fname, tt, clipIdx, localT);
end
