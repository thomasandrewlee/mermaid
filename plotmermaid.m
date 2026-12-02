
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
usr_str = '/Users/thomaslee/';
c_mermaid_dat = 'new_data_465.152-R-000X/';
c_output = [usr_str,'Desktop/MERMAID_Plots_CorrBW3/'];
c_savefile = 'MERDAT_TEST_new2.mat';
bwcorrect = true; % alternative to remove response based on:
                    % Profileur Acoustique Stanford, Dossier de Définition
                    % Réf : 465000810
                    % Version 06
                    % Rédacteurs : Romain VERFAILLIE, Jean-Baptiste LIZÉ
c_bwfile = 'bw.csv';
removeresponse = false; % DEPRECATED! superseded by bwcorrect
c_response = 'restanfordmermaidresponse/response_amplitude.txt';
makeplots = true;
plotindividualdive = false;
decimatefulldive = 5; % factor by which to decimate full dive data

%% get response if desired
unitPSD = 'dB (counts?)';
if removeresponse
    % response converts counts back to pascals
    R = importdata(c_response);
    fresp = R.data(:,1);
    dresp = R.data(:,2);
    unitPSD = 'dB rel. Pa^2/Hz';
elseif bwcorrect
    % read in bw.csv
    bw = csvread(c_bwfile);
    unitPSD = 'dB rel. Pa^2/Hz';
end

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
    % get rid of hidden folders
    bidx = find(cellfun(@(c) c(1)=='.',{fldrs.name}));
    fldrs(bidx) = [];
    % filter down to actual folders
    gidx = find(cellfun(@(c) isfolder(fullfile(fldrs(1).folder,c)),{fldrs.name}));
    fldrs = fldrs(gidx);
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
        fcount = 0;
        bwplotmade = false;
        for j = 1:length(fldrs2) % dive level
            % go through final layer!!!
            fldrs3 = dir([fldrs2(j).folder,'/',fldrs2(j).name]);
            % make sure files end in mhpsd
            gidx = find(cellfun(@(c) length(c)>=6,{fldrs3.name}));
            fldrs3 = fldrs3(gidx);
            gidx = find(cellfun(@(c) strcmpi(c(end-5:end),'.mhpsd'),{fldrs3.name}));
            fldrs3 = fldrs3(gidx);
            if ~isempty(fldrs3)
                fcount = fcount+1;
                % intialize the dat struct
                MERDAT(i).dat(fcount).freq = [];
                % get files themselves
                for k = 1:length(fldrs3) % time level
                    % read data
                    [hdr, psd] = readmhpsd([fldrs3(k).folder,'/',fldrs3(k).name]);
                    % check if name has been written
                    if isempty(MERDAT(i).bname)
                        MERDAT(i).bname = [hdr.Network,'.',hdr.Station,'.',...
                            hdr.Location,'.',hdr.Channel];
                    end
                    % check name matches
                    if strcmpi(MERDAT(i).bname,[hdr.Network,'.',hdr.Station,'.',...
                            hdr.Location,'.',hdr.Channel])
                        % remove response if needed
                        if removeresponse
                            if isempty(MERDAT(i).dat(fcount).freq) % first iteration
                                % interpolate onto psd.freq
                                interpresp = interp1(fresp,dresp,psd.freq);
                                % we have a response that is counts/pa
                                % we have a psd in dB relative to 1 count^2/Hz (i assume)
                            end
                            % convert dB back to count^2/Hz
                            tmp50 = 10.^(psd.perc50/10);
                            tmp95 = 10.^(psd.perc95/10);
                            % divide and remove ('interpresp' is already defined but must be squared to get count^2)
                            tmp50 = tmp50 ./ (interpresp.^2);
                            tmp95 = tmp95 ./ (interpresp.^2);
                            % save new version in dB relativbe to 1 Pa^2/Hz
                            psd.perc50 = 10*log10(tmp50);
                            psd.perc95 = 10*log10(tmp95);
                        elseif bwcorrect % if using just a bandwidth correction
                            % according to the guide, we subtract -175dB to
                            % go from gain(dB) to gain (dbuPa/Hz)
                            % i think this means that after the -175 is
                            % subtracted, the psd is in units of dB relative to uPa^2/Hz
                            % thus, the needed correction to get Pa^2/Hz
                            % is the conversion to Pa from uPa (1e-6 Pa) 

                            % make bandwidth plot  
                            if ~bwplotmade
                                bwplotmade = true;
                                hfbw = figure;
                                habw = axes(hfbw);
                                plot(bw(:,1),bw(:,2)-175);
                                title('Bandwidth Correction');
                                ylabel('Correction (counts)');
                                xlabel('Period (s)');
                                xticklabels(num2str(round(1 ./xticks,1)'));
                                habw.XGrid = 'on'; habw.YGrid = 'on';
                                habw.XScale = 'log'; habw.XMinorGrid = 'on';
                                bookfonts_TNR(20);
                                savefigTAL([c_output,'bandwidth'],hfbw.Number,'pdf')
                            end
                            
                            % interpolate bw data
                            bwint = interp1(bw(:,1), bw(:,2), psd.freq);
                            % let's first correct the raw to get dB rel uPa^2/Hz
                            tmp50 = psd.perc50 - bwint + 175;
                            tmp95 = psd.perc95 - bwint + 175;
                            % now convert uPa^2 to Pa^2 (1e-6 ^2 = 1e-12)
                            tmp50 = 10.^(tmp50/10);
                            tmp95 = 10.^(tmp95/10);
                            tmp50 = tmp50 * 1e-12;
                            tmp95 = tmp95 * 1e-12;
                            psd.perc50 = 10*log10(tmp50);
                            psd.perc95 = 10*log10(tmp95);
                        end
                        % save data
                        if isempty(MERDAT(i).dat(fcount).freq) % first iteration
                            MERDAT(i).dat(fcount).freq = psd.freq;
                            MERDAT(i).dat(fcount).lat = str2double(hdr.Latitude);
                            MERDAT(i).dat(fcount).lon = str2double(hdr.Longitude);
                            MERDAT(i).dat(fcount).time = datetime(hdr.StartTime,...
                                'InputFormat','yyyy-MM-dd''T''HH:mm:ss.SSSSSS''Z''');
                            MERDAT(i).dat(fcount).p50 = psd.perc50;
                            MERDAT(i).dat(fcount).p95 = psd.perc95;
                        elseif sum(MERDAT(i).dat(fcount).freq == psd.freq)==length(psd.freq) % adding on
                            if abs(MERDAT(i).dat(fcount).lon(end)-str2double(hdr.Longitude))>2
                                disp(['flagging longitude drift in file ',fldrs3(k).folder,'/',fldrs3(k).name]);
                                pause;
                            end
                            MERDAT(i).dat(fcount).lat = [MERDAT(i).dat(fcount).lat str2double(hdr.Latitude)];
                            MERDAT(i).dat(fcount).lon = [MERDAT(i).dat(fcount).lon str2double(hdr.Longitude)];
                            MERDAT(i).dat(fcount).time = [MERDAT(i).dat(fcount).time 
                                datetime(hdr.StartTime,'InputFormat',...
                                'yyyy-MM-dd''T''HH:mm:ss.SSSSSS''Z''')];
                            MERDAT(i).dat(fcount).p50 = [MERDAT(i).dat(fcount).p50 psd.perc50];
                            MERDAT(i).dat(fcount).p95 = [MERDAT(i).dat(fcount).p95 psd.perc95];
                        else
                            error(['!!!Unable to join ',fldrs3(k).folder,'/',...
                                fldrs3(k).name,' to existing data!!'])
                        end
                    else
                        error(['!!!File ',fldrs3(k).folder,'/',fldrs3(k).name,...
                            ' does not match buoy name ',MERDAT(i).bname,'!!'])
                    end
                end
                % sort by time if need be
                [~,sidx] = sort(MERDAT(i).dat(fcount).time);
                MERDAT(i).dat(fcount).lat = MERDAT(i).dat(fcount).lat(sidx); % in degrees (N pts)
                MERDAT(i).dat(fcount).lon = MERDAT(i).dat(fcount).lon(sidx); 
                MERDAT(i).dat(fcount).time = MERDAT(i).dat(fcount).time(sidx); % datetime (N pts)
                MERDAT(i).dat(fcount).p95 = MERDAT(i).dat(fcount).p95(:,sidx); % psd MxN
                MERDAT(i).dat(fcount).p50 = MERDAT(i).dat(fcount).p50(:,sidx);
                % report
                disp(['    Wrote ',num2str(length(MERDAT(i).dat(fcount).time)),' spectras with ',...
                    num2str(length(MERDAT(i).dat(fcount).freq)),' frequencies from dive starting at ',...
                    datestr(MERDAT(i).dat(fcount).time(1)),' for buoy ',MERDAT(i).bname,'...']);
            end
        end
        % get and yeet empties if need be
        bidx = [];
        for ii = 1:length(MERDAT(i).dat)
            if isempty(MERDAT(i).dat(ii).freq)
                bidx = [bidx ii];
            end
        end
        MERDAT(i).dat(bidx) = [];
        % sort by time if need be
        ftimes = [];
        for ii = 1:length(MERDAT(i).dat)
            ftimes(ii) = datenum(MERDAT(i).dat(ii).time(1));
        end
        [~,sidx] = sort(ftimes);
        MERDAT(i).dat = MERDAT(i).dat(sidx); 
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
    % intialize data holders for the entire spects times and positions
    spect_all_95 = {};
    spect_all_50 = {};
    time_all = {};
    freq_all = {};
    lat_all = {};
    lon_all = {};
    N_all = {};
    for i = 1:length(MERDAT)
        % make station directory
        c_dirtmp = [MERDAT(i).bname,'/'];
        if ~isfolder([c_output,c_dirtmp])
            mkdir([c_output,c_dirtmp]);
        end
        % initialize holders for full dive data
        spect_buoy_95 = [];
        spect_buoy_50 = [];
        time_buoy = []; freq_buoy = [];
        lat_buoy = []; lon_buoy = [];
        N_buoy = [];
        % loop over each dive and plot the data
        for j = 1:length(MERDAT(i).dat)
            if ~isempty(MERDAT(i).dat(j).time)
                if plotindividualdive
                    % make plot with coastline and track
                    hf = plottrack(MERDAT(i).dat(j).lat,MERDAT(i).dat(j).lon, ...
                        MERDAT(i).dat(j).time,MERDAT(i).bname,clat,clon);
                    c_time = datestr(MERDAT(i).dat(j).time(1),'yyyymmdd');
                    savefigTAL([c_output,c_dirtmp,c_time,'_track'],hf.Number,'pdf')
                    close(hf);
                    clear hf
                    % make plot of heatmap and periodogram with data
                    if length(MERDAT(i).dat(j).time)>1
                        [hfs95,hfp95] = plotspects(MERDAT(i).dat(j).time,...
                            MERDAT(i).dat(j).freq,MERDAT(i).dat(j).p95,MERDAT(i).bname,unitPSD);
                        [hfs50,hfp50] = plotspects(MERDAT(i).dat(j).time,...
                            MERDAT(i).dat(j).freq,MERDAT(i).dat(j).p50,MERDAT(i).bname,unitPSD);
                        % save figure
                        savefigTAL([c_output,c_dirtmp,c_time,'_s95'],hfs95.Number,'pdf')
                        savefigTAL([c_output,c_dirtmp,c_time,'_s50'],hfs50.Number,'pdf')
                        savefigTAL([c_output,c_dirtmp,c_time,'_p95'],hfp95.Number,'pdf')
                        savefigTAL([c_output,c_dirtmp,c_time,'_p50'],hfp50.Number,'pdf')
                        close([hfs95, hfs50, hfp95, hfp50])
                        clear hfs95 hfs50 hfp95 hfp50
                    end
                end
                % save spect and track onto larger complete grid
                if isempty(freq_buoy)
                    freq_buoy = MERDAT(i).dat(j).freq;
                     didx = 1:decimatefulldive:length(MERDAT(i).dat(j).time);
                    lat_buoy = [MERDAT(i).dat(j).lat(didx)];
                    lon_buoy = [MERDAT(i).dat(j).lon(didx)];
                    time_buoy = [datenum(MERDAT(i).dat(j).time(didx))];
                    spect_buoy_95 = [MERDAT(i).dat(j).p95(:,didx)];
                    spect_buoy_50 = [MERDAT(i).dat(j).p50(:,didx)];
                    N_buoy = [ones(1,length(didx))*i];
                elseif sum(freq_buoy==MERDAT(i).dat(j).freq)<length(freq_buoy)
                    error(['Frequencies do not match! i=',num2str(i),', j=',num2str(j)])
                else
                    didx = 1:decimatefulldive:length(MERDAT(i).dat(j).time);
                    lat_buoy = [lat_buoy NaN MERDAT(i).dat(j).lat(didx)];
                    lon_buoy = [lon_buoy NaN MERDAT(i).dat(j).lon(didx)];
                    nblock = nan(length(MERDAT(i).dat(j).freq),1);
                    time_buoy = [time_buoy; time_buoy(end); datenum(MERDAT(i).dat(j).time(didx))];
                    spect_buoy_95 = [spect_buoy_95 nblock MERDAT(i).dat(j).p95(:,didx)];
                    spect_buoy_50 = [spect_buoy_50 nblock MERDAT(i).dat(j).p50(:,didx)];
                    N_buoy = [N_buoy ones(1,length(didx))*i];
                end
            end
        end
        % plot all the data for that buoy
        if ~isempty(lat_buoy)
            hf = plottrack(lat_buoy,lon_buoy,time_buoy,MERDAT(i).bname,clat,clon);
            fnametmp = MERDAT(i).bname;
            fnametmp(fnametmp=='.') = '_';
            savefigTAL([c_output,fnametmp,'_track'],hf.Number,'pdf')
            % make plot of heatmap and periodogram with data
            if length(time_buoy)>1
                [hfs95,hfp95] = plotspects(time_buoy,freq_buoy,spect_buoy_95,MERDAT(i).bname,unitPSD);
                [hfs50,hfp50] = plotspects(time_buoy,freq_buoy,spect_buoy_50,MERDAT(i).bname,unitPSD);
                % save figure
                savefigTAL([c_output,fnametmp,'_s95'],hfs95.Number,'pdf')
                savefigTAL([c_output,fnametmp,'_s50'],hfs50.Number,'pdf')
                savefigTAL([c_output,fnametmp,'_p95'],hfp95.Number,'pdf')
                savefigTAL([c_output,fnametmp,'_p50'],hfp50.Number,'pdf')
                close([hfs95, hfs50, hfp95, hfp50]);
                clear hfs95 hfs50 hfp95 hfp50
            end
        end
        % save combined buoy data
        spect_all_95{i} = spect_buoy_95;
        spect_all_50{i} = spect_buoy_50;
        time_all{i} = time_buoy; freq_all{i} = freq_buoy;
        lat_all{i} = lat_buoy; lon_all{i} = lon_buoy;
        N_all{i} = N_buoy;
    end
    % make map of all the buoys together
    hf = figure; ha = axes(hf);
    hp = plot(clon,clat,'k');
    ha.Title.String = "All Buoys";
    hold on
    for i = 1:length(lon_all)
        timeval = datenum(time_all{i});
        scatter(ha,lon_all{i},lat_all{i},10,timeval,'MarkerFaceColor','flat');
    end
    tbar = linspace(min(cellfun(@min,time_all)),max(cellfun(@max,time_all)),10);
    clim(ha,[tbar(1), tbar(end)])
    cb = colorbar('Ticks',tbar,'TickLabels',datestr(tbar));
    % determine bounds and set them
    axis(ha,'equal');
    minlat = min(cellfun(@min,lat_all));
    maxlat = max(cellfun(@max,lat_all));
    minlon = min(cellfun(@min,lon_all));
    maxlon = max(cellfun(@max,lon_all));
    latrange = min([maxlat - minlat, 5]);
    lonrange = min([maxlon - minlon, 5]);
    xlim(ha, [minlon-lonrange*0.5, maxlon+lonrange*0.5]);
    ylim(ha, [minlat-latrange*0.5, maxlat+latrange*0.5]);
    bookfonts_TNR(14);
    savefigTAL([c_output,'all_buoy_map'],hf.Number,'pdf')
    close all
    clear hf
    % make map of all the buoys together with color by buoy
    hf = figure; ha = axes(hf);
    hp = plot(clon,clat,'k');
    ha.Title.String = "All Buoys";
    hold on
    for i = 1:length(lon_all)
        scatter(ha,lon_all{i},lat_all{i},10,"filled");
    end
    legend(ha,[{''},{MERDAT.bname}],'location','eastoutside');
    % determine bounds and set them
    axis(ha,'equal');
    minlat = min(cellfun(@min,lat_all));
    maxlat = max(cellfun(@max,lat_all));
    minlon = min(cellfun(@min,lon_all));
    maxlon = max(cellfun(@max,lon_all));
    latrange = min([maxlat - minlat, 5]);
    lonrange = min([maxlon - minlon, 5]);
    xlim(ha, [minlon-lonrange*0.5, maxlon+lonrange*0.5]);
    ylim(ha, [minlat-latrange*0.5, maxlat+latrange*0.5]);
    bookfonts_TNR(14);
    savefigTAL([c_output,'all_buoy_map_N'],hf.Number,'pdf')
    close all
    clear hf
end

%%%%%%% some inline functions %%%%%%%%%%%%%%%%%%%%%%

function [hf1, hf2] = plotspects(t,f,D,name,unitPSD)
    % check time type
    if strcmpi(class(t),'double')
        t = datetime(t,'ConvertFrom','datenum');
    end
    % spectrogram
    hf1 = figure; ha1 = axes(hf1);
    hp1 = pcolor(ha1,t,1 ./f,D,...
        'EdgeColor','none',...
        'FaceColor','interp');
    ha1.YLabel.String = 'Period (s)';
    ha1.Title.String = [name,' ',...
        datestr(t(1),'yyyy-mm-dd'),' thru ',datestr(t(end),'yyyy-mm-dd')];
    ha1.YScale = 'log';
    ha1.YDir = 'reverse';
    ha1.YGrid = "on"; ha1.YMinorGrid = "on"; ha1.YMinorTick = "on"; 
    ha1.XTick = ha1.XTick(1:2:end);
    xtickformat('yyyy-MM');
    %ha1.YTick = [0.05 0.1 0.2 0.3 0.5 1 2 3 5]; 
    colorbar(ha1);
    bookfonts_TNR(18);
    % spectra
    hf2= figure; ha2 = axes(hf2);
    hp2 = plot(ha2,1 ./f,median(D,2,"omitmissing"));
    ha2.XLabel.String = 'Period (s)';
    ha2.YLabel.String = unitPSD;
    ha2.Title.String = [name,' ',...
        datestr(t(1),'yyyy-mm-dd'),' thru ',datestr(t(end),'yyyy-mm-dd')];
    ha2.XScale = 'log';
    ha2.XGrid = "on"; ha2.YMinorGrid = "on"; ha2.XMinorTick = "on"; 
    %ha2.XTick = [0.05 0.1 0.2 0.3 0.5 1 2 3 5];
    bookfonts_TNR(18);
end

function hf = plottrack(lat,lon,time,name,clat,clon)
    % make a plot the tracks of a buoy and the coast (scaled appropriately)
    % plot coast
    hf = figure; ha = axes(hf);
    hp = plot(clon,clat,'k');
    ha.Title.String = name;
    hold on
    % plot lat and lon with time color
    timeval = datenum(time);
    scatter(ha,lon,lat,10,timeval,'MarkerFaceColor','flat');
    if length(timeval)>10
        idxtmp = round(linspace(1,length(timeval),10));
    else
        idxtmp = 1:length(timeval);
    end
    cb = colorbar('Ticks',timeval(idxtmp),'TickLabels',datestr(timeval(idxtmp)));
    % determine bounds and set them
    axis(ha,'equal');
    latrange = max([max(lat)-min(lat), 5]);
    lonrange = max([max(lon)-min(lon), 5]);
    xlim(ha, [min(lon)-lonrange*0.5, max(lon)+lonrange*0.5]);
    ylim(ha, [min(lat)-latrange*0.5, max(lat)+latrange*0.5]);
    bookfonts_TNR(14);
end