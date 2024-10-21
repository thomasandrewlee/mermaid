% plotmermaid.m
% This script will utilize Joel Simon's readmhpsd.m to read MERMAID
% data and plot it in a way that makes sense to me both as maps and
% as PSDs
%
% Created on: 10/18/2024
% Written by: Thomas Lee

%% init
close all
clear all
clc

%% settings
usr_str = '/Users/tl7869/';
c_mermaid_dat = 'processed-stanford/';
c_output = [usr_str,'Desktop/MERMAID_Plots/'];
c_savefile = 'MERDAT_TEST.mat';
makeplots = true;

%% read the data from file or from mhpsd
if isfile([c_output,c_savefile])
    load([c_output,c_savefile])
    disp(['Loaded MERDAT from ',c_output,c_savefile])
else
    %% set up output and variables
    if ~isfolder(c_output)
        mkdir(c_output)
    end
    MERDAT.bname = []; % name of buoy
    MERDAT.dat.lat = []; % in degrees (N pts)
    MERDAT.dat.lon = []; 
    MERDAT.dat.freq = []; % in Hz (M pts)
    MERDAT.dat.time = []; % datetime (N pts)
    MERDAT.dat.p95 = []; % psd MxN
    MERDAT.dat.p50 = [];
    
    %% read file structure
    % read mermaid dir
    fldrs = dir(c_mermaid_dat);
    % filter down to actual folders
    bidx = find(cellfun(@(c) c(1)=='.',{fldrs.name}));
    fldrs(bidx) = [];
    % report
    disp(['Found ',num2str(length(fldrs)),' buoys in: ',c_mermaid_dat])
    disp('')
    % loop over folders
    for i = 1:length(fldrs) % buoy level
        % find contents of each dir in fldrs
        fldrs2 = dir([fldrs(i).folder,'/',fldrs(i).name]);
        % find those ending in 's', don't worry about Init and NoDive files
        gidx = find(cellfun(@(c) c(end)=='s',{fldrs2.name}));
        fldrs2 = fldrs2(gidx);
        % report
        disp(['  Found ',num2str(length(fldrs2)),' dives in: ',c_mermaid_dat])
        % loop over these directories
        for j = 1:length(fldrs2) % dive level
            % go through final layer!!!
            fldrs3 = dir([fldrs2(j).folder,'/',fldrs2(j).name]);
            % make sure files end in mhpsd
            gidx = find(cellfun(@(c) length(c)>=6,{fldrs3.name}));
            fldrs3 = fldrs3(gidx);
            gidx = find(cellfun(@(c) strcmpi(c(end-5:end),'.mhpsd'),{fldrs3.name}));
            fldrs3 = fldrs3(gidx);
            if ~isempty(fldrs3)
                % intialize the dat struct
                MERDAT(i).dat(j).freq = [];
                % get files themselves
                for k = 1:length(fldrs3) % time level
                    % read data
                    [hdr, psd] = readmhpsd([fldrs3(k).folder,'/',fldrs3(k).name]);
                    % check if name has been written
                    if isempty(MERDAT(i).bname)
                        MERDAT(i).bname = [hdr.Network,'.',hdr.Station,'.',...
                            hdr.Location,'.',hdr.Channel]
                    end
                    % check name matches
                    if strcmpi(MERDAT(i).bname,[hdr.Network,'.',hdr.Station,'.',...
                            hdr.Location,'.',hdr.Channel])
                        % save data
                        if isempty(MERDAT(i).dat(j).freq) % first iteration
                            MERDAT(i).dat(j).freq = psd.freq;
                            MERDAT(i).dat(j).lat = hdr.Latitude;
                            MERDAT(i).dat(j).lon = hdr.Longitude;
                            MERDAT(i).dat(j).time = datetime(hdr.StartTime,...
                                'InputFormat','yyyy-MM-dd''T''HH:mm:ss.SSSSSS''Z''');
                            MERDAT(i).dat(j).p50 = psd.perc50;
                            MERDAT(i).dat(j).p95 = psd.perc95;
                        elseif sum(MERDAT(i).dat(j).freq == psd.freq)==length(psd.freq) % adding on
                            MERDAT(i).dat(j).lat = [MERDAT(i).dat(j).lat hdr.Latitude];
                            MERDAT(i).dat(j).lon = [MERDAT(i).dat(j).lon hdr.Longitude];
                            MERDAT(i).dat(j).time = [MERDAT(i).dat(j).time 
                                datetime(hdr.StartTime,'InputFormat',...
                                'yyyy-MM-dd''T''HH:mm:ss.SSSSSS''Z''')];
                            MERDAT(i).dat(j).p50 = [MERDAT(i).dat(j).p50 psd.perc50];
                            MERDAT(i).dat(j).p95 = [MERDAT(i).dat(j).p95 psd.perc95];
                        else
                            error(['!!!Unable to join ',fldrs3(k).folder,'/',...
                                fldrs3(k).name,' to existing data!!'])
                        end
                    else
                        error(['!!!File ',fldrs3(k).folder,'/',fldrs3(k).name,...
                            ' does not match buoy name ',MERDAT(i).bname,'!!'])
                    end
                end
                % report
                disp(['    Wrote ',num2str(length(MERDAT(i).dat(j).time)),' spectras with ',...
                    num2str(length(MERDAT(i).dat(j).freq)),' frequencies from dive starting at ',...
                    datestr(MERDAT(i).dat(j).time(1)),' for buoy ',MERDAT(i).bname,'...']);
            end
        end
        disp('');
    end
    % save data
    save([c_output,c_savefile],'MERDAT');
    disp(['Saved MERDAT as: ',c_output,c_savefile])
end

%% plot data if desired
if makeplots 
    % load coast
    load coast
    clat = lat; clon = lon; 
    clear lat lon;
    for i = 1:length(MERDAT)
        for j = 1:length(MERDAT(i).dat)
            % make plot with coastline and track
            % make plot of depth profile
            % make plot of average noise spectra
            % make plot of heatmap with data
            hf = figure; ha = axes(hf);
            hp = pcolor( ...
                ha, ...
                MERDAT(i).dat(j).time, ...
                MERDAT(i).dat(j).freq, ...
                MERDAT(i).dat(j).p95, ...
                'EdgeColor','none',...
                'FaceColor','interp');
            ha.YLabel.String = 'Frequency (Hz)';
            ha.Title.String = [MERDAT(i).bname,' ',...
                datestr(MERDAT(i).dat(j).time(1)),'->',...
                datestr(MERDAT(i).dat(j).time(end))];
            ha.YScale = 'log';
            ha.YGrid = "on"; ha.YMinorGrid = "on"; ha.YMinorTick = "on"; 
            ha.YTick = [0.05 0.1 0.2 0.3 0.5 1 2 3 5];
            % save onto larger complete grid
        end
        % plot all the data for that buoy
    end
    % make map of all the buoys together
end