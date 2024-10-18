% plotmermaid.m
% This script will utilize Joel Simon's readmhpsd.m to read MERMAID
% data and plot it in a way that makes sense to me both as maps and
% as PSDs
%
% Created on: 10/18/2024
% Written by: Thomas Lee

%% init

%% settings

%% read file structure
% read mermaid dir
fldrs = dir('processed-stanford/');
% filter down to actual folders
bidx = find(cellfun(@(c) c(1)=='.',{fldrs.name}));
fldrs(bidx) = [];
% loop over folders
for i = 1:length(fldrs) % buoy level
    % find contents of each dir in fldrs
    fldrs2 = dir([fldrs(i).folder,'/',fldrs(i).name]);
    % find those ending in 's', don't worry about Init and NoDive files
    gidx = find(cellfun(@(c) c(end)=='s',{fldrs2.name}));
    fldrs2 = fldrs2[gidx];
    % loop over these directories
    for j = 1:length(fldrs2) % dive level
        % go through final layer!!!
        fldrs3 = dir([fldrs2(j).folder,'/',fldrs2(j).name]);
        % make sure files end in mhpsd
        gidx = find(cellfun(@(c) length(c)>=6,{fldrs3.name}));
        fldrs3 = fldrs3[gidx];
        gidx = find(cellfun(@(c) c(end-5:end)=='.mhpsd',{fldrs3.name}));
        fldrs3 = fldrs3[gidx];
        % get files themselves
        for k = 1:length(fldrs3) % time level
            % read data
            [hdr, psd] = readmhpsd([fldrs3(k).folder,'/',fldr3(k).name]);
        end
    end
end