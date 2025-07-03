% readcopernicusnc.m
% This script will read a copernicus marine netcdf .nc file downloaded
% using the CLI tool: https://help.marine.copernicus.eu/en/articles/7972861-copernicus-marine-toolbox-cli-subset
%   conda activate copernicus marine
%   
% This is the dataset this was made for: 
% https://data.marine.copernicus.eu/product/MEDSEA_ANALYSISFORECAST_WAV_006_017/download
%
% Created by: Thomas Lee
% Created on: 10/22/2024
%
% Last Modified: 6/19/2025
% - changed data read in to be variable-by-variable on different files

%% init
close all
clear all
clc

%% settings
% netcdf file
usr_str = '/Users/tl7869/';
nc_dir = false; % directory of nc files with one variable each
% c_ncfile = [usr_str,'Research/copernicusdata/copernicus_subset_med_2021_25/'];
c_ncfile = '/Users/tl7869/Research/copernicusdata/cmems_mod_med_wav_myint_4.2km_PT1H-i_multi-vars_0.92W-9.00E_35.31N-44.77N_2021-09-29-2025-05-31.nc';
c_output = [usr_str,'Desktop/CopernicusWaveNew/'];
c_savefile = [c_output,'COPERNICUS_TEST_2021_25.mat'];
c_MERDAT = [usr_str,'Desktop/MERMAID_Plots_new/MERDAT_TEST_new.mat']; % MERDAT file to add data to
% plotting
makeMERDATplots = true;
c_MERDAT_plots = [usr_str,'Desktop/MERMAID_Plots_new/'];
makemaps = true;
maptstep = hours(3);
mapvars = {'VHM0','VHM0_SW1','VHM0_SW2'};
% association
doassociation = true;
posdiffmax = 0.1; % degrees distance
timediffmax = hours(24); % maximum time a copernicus data point can be from MERDAT

% init dir
if ~isfolder(c_output)
    mkdir(c_output)
end

%% get data
if ~isfile(c_savefile)
    %% load netcdf
    % print file info
    disp('Info for file is:')
    ncdisp(c_ncfile)
    % get varnames and intialzie struct
    COPERNICUS = ncinfo(c_ncfile);
    COPERNICUS.Variables(1).dat = [];
    % fill in dat
    for i = 1:length(COPERNICUS.Variables)
        COPERNICUS.Variables(i).dat = ncread(c_ncfile,COPERNICUS.Variables(i).Name);
    end
    %% save as mat data
    save(c_savefile,'COPERNICUS','-v7.3');
else
    %% load mat file
    load(c_savefile,'COPERNICUS')
end

%% make map plots of the data at specific time steps
if makemaps
    % create directory of map plots
    if ~isfolder([c_output,'maps/'])
        mkdir([c_output,'maps/'])
    end
    % load coast
    load coast
    clat = lat; clon = lon; 
    clear lat lon;
    % define time steps
    tidx = find(cellfun(@(c) strcmpi(c,'time'),{COPERNICUS.Variables.Name}));
    tdat = COPERNICUS.Variables(tidx).dat; % seconds since 1970-01-01
    tdat = datetime(1970,1,1,0,0,tdat);
    tplot = tdat(1):maptstep:tdat(end);
    tpidx = nan(length(tplot),1);
    for i = 1:length(tpidx)
       tpidx(i) = find(min(abs(tdat-tplot(i)))==abs(tdat-tplot(i)));
    end
    % get lat and lon
    latidx = find(cellfun(@(c) strcmpi(c,'latitude'),{COPERNICUS.Variables.Name}));
    lat = COPERNICUS.Variables(latidx).dat;
    lonidx = find(cellfun(@(c) strcmpi(c,'longitude'),{COPERNICUS.Variables.Name}));
    lon = COPERNICUS.Variables(lonidx).dat;
    hf = figure;
    % loop over variables
    for i = 1:length(COPERNICUS.Variables)
        if sum(strcmpi(COPERNICUS.Variables(i).Name,{'latitude','longitude','time'}))==0 % skip time and pos
            if sum(strcmpi(COPERNICUS.Variables(i).Name,mapvars))==1 | isempty(mapvars)
                % create new directory for variable
                if ~isfolder([c_output,'maps/',COPERNICUS.Variables(i).Name,'/'])
                    mkdir([c_output,'maps/',COPERNICUS.Variables(i).Name,'/']);
                end
                % get color limits
                cbar = linspace(min(COPERNICUS.Variables(i).dat(:)),...
                    max(COPERNICUS.Variables(i).dat(:)),10);
                % loop over time steps
                for j = 1:length(tpidx)
                    % set figures and axes
                    set(0,'CurrentFigure',hf);
                    ha = axes(hf); hold on; ha.Box = true;
                    axis(ha,'equal');
                    % plot heatmap
                    pcolor(ha,lon,lat,COPERNICUS.Variables(i).dat(:,:,tpidx(j))',...
                        'EdgeColor','none','FaceColor','interp');
                    xlims = ha.XLim;
                    ylims = ha.YLim;
                    % plot coast
                    plot(ha,clon,clat,'k')
                    % set bounds
                    ha.XLim = xlims; ha.YLim = ylims;
                    clabname = [COPERNICUS.Variables(i).Attributes(4).Value,...
                        ' (',COPERNICUS.Variables(i).Attributes(6).Value,')'];
                    clabname(clabname=='_')=' ';
                    clim(ha,[cbar(1),cbar(end)])
                    cb = colorbar('Ticks',cbar); cb.Label.String = clabname;
                    % set title
                    tmpstr = [COPERNICUS.Variables(i).Name,' ',datestr(tplot(j))];
                    tmpstr(tmpstr=='_')=' ';
                    ha.Title.String = tmpstr;
                    % write out
                    fname = [c_output,'maps/',COPERNICUS.Variables(i).Name,'/',...
                        datestr(tplot(j),'yyyymmddHHMM')];
                    savefig(fname,hf.Number,'pdf');
                    clf(hf);
                end
            end
        end
    end
end

%% make time series of the data at specific locations (track MERDAT)
if doassociation
    % load merdat, loop over tracks and times and associate copernicus data
    load(c_MERDAT);
    % get lat and lon data from copernicus
    tidx = find(cellfun(@(c) strcmpi(c,'time'),{COPERNICUS.Variables.Name}));
    copernicustime = COPERNICUS.Variables(tidx).dat; % seconds since 1970-01-01
    copernicustime = datetime(1970,1,1,0,0,copernicustime);
    % get lat and lon
    latidx = find(cellfun(@(c) strcmpi(c,'latitude'),{COPERNICUS.Variables.Name}));
    copernicuslat = COPERNICUS.Variables(latidx).dat;
    lonidx = find(cellfun(@(c) strcmpi(c,'longitude'),{COPERNICUS.Variables.Name}));
    copernicuslon = COPERNICUS.Variables(lonidx).dat;
    % loop over buoys
    for i = 1:length(MERDAT)
        % check if coprernicus fields exist, if not add them
        MERflds = fields(MERDAT(i).dat);
        if length(MERflds)==6 % original (time,lat,lon,freq,p95,p90)
            % MERDAT(i).dat(1).VCMX = []; % wave max height
            MERDAT(i).dat(1).VHM0 = []; % wave significant height
            MERDAT(i).dat(1).VHM0_SW1 = []; % primary swell wave sig hght (m)
            MERDAT(i).dat(1).VHM0_SW2 = []; % secondary swell wave sig hght
            MERDAT(i).dat(1).VHM0_WW = []; % wind wave sig hght
            MERDAT(i).dat(1).VMDR_SW1 = []; % primary swell wave origin direction (deg)
            MERDAT(i).dat(1).VMDR_SW2 = []; % secondary swell wave orgn dir
            MERDAT(i).dat(1).VMDR_WW = []; % wind wave orgn dir
            MERDAT(i).dat(1).VTM01_SW1 = []; % primary swell wave mean period (s)
            MERDAT(i).dat(1).VTM01_SW2 = []; % secondary swell wave mean period
            MERDAT(i).dat(1).VTM01_WW = []; % wind wave mean period
        end
        % intialize plot directory for buoy if needed
        if ~isfolder([c_MERDAT_plots,MERDAT(i).bname,'/'])
            mkdir([c_MERDAT_plots,MERDAT(i).bname,'/'])
        end
        % set the dirname
        c_dirnametmp = [c_MERDAT_plots,MERDAT(i).bname,'/'];
        % intialize buoy-wide data
        tbuoy = []; 
        % VCMX = []; 
        VHM0 = [];
        VHM0_SW1 = []; VHM0_SW2 = []; VHM0_WW = [];
        VMDR_SW1 = []; VMDR_SW2 = []; VMDR_WW = [];
        VTM01_SW1 = []; VTM01_SW2 = []; VTM01_WW = [];
        % loop over dives
        for j = 1:length(MERDAT(i).dat)
            if ~isempty(MERDAT(i).dat(j).time)
                % loop over positions
                for k = 1:length(MERDAT(i).dat(j).time)
                    % get position index
                    [~,latidx] = min(abs(copernicuslat-MERDAT(i).dat(j).lat(k)));
                    [~,lonidx] = min(abs(copernicuslon-MERDAT(i).dat(j).lon(k)));
                    posdiff = distance(MERDAT(i).dat(j).lat(k),MERDAT(i).dat(j).lon(k),...
                        copernicuslat(latidx),copernicuslon(lonidx));
                    % get time index
                    [tdiff,tidx] = min(abs(copernicustime-MERDAT(i).dat(j).time(k)));
                    % check if the data exists
                    if (posdiff<=posdiffmax) && (tdiff<=timediffmax)
                        % associate over variables
                        % Cidx = find(cellfun(@(c) strcmpi(c,'VCMX'),{COPERNICUS.Variables.Name}));
                        % MERDAT(i).dat(j).VCMX(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VHM0'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VHM0(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VHM0_SW1'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VHM0_SW1(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VHM0_SW2'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VHM0_SW2(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VHM0_WW'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VHM0_WW(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VMDR_SW1'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VMDR_SW1(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VMDR_SW2'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VMDR_SW2(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VMDR_WW'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VMDR_WW(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VTM01_SW1'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VTM01_SW1(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VTM01_SW2'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VTM01_SW2(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                        Cidx = find(cellfun(@(c) strcmpi(c,'VTM01_WW'),{COPERNICUS.Variables.Name}));
                        MERDAT(i).dat(j).VTM01_WW(k) = COPERNICUS.Variables(Cidx).dat(lonidx,latidx,tidx);
                    else
                        MERDAT(i).dat(j).VCMX(k) = NaN;
                        MERDAT(i).dat(j).VHM0(k) = NaN;
                        MERDAT(i).dat(j).VHM0_SW1(k) = NaN;
                        MERDAT(i).dat(j).VHM0_SW2(k) = NaN;
                        MERDAT(i).dat(j).VHM0_WW(k) = NaN;
                        MERDAT(i).dat(j).VMDR_SW1(k) = NaN;
                        MERDAT(i).dat(j).VMDR_SW2(k) = NaN;
                        MERDAT(i).dat(j).VMDR_WW(k) = NaN;
                        MERDAT(i).dat(j).VTM01_SW1(k) = NaN;
                        MERDAT(i).dat(j).VTM01_SW2(k) = NaN;
                        MERDAT(i).dat(j).VTM01_WW(k) = NaN;
                    end
                end
                % save data for plotting full time series later
                if isempty(tbuoy)
                    tbuoy = [datenum(MERDAT(i).dat(j).time)]; 
                    % VCMX = [MERDAT(i).dat(j).VCMX]; 
                    VHM0 = [MERDAT(i).dat(j).VHM0];
                    VHM0_SW1 = [MERDAT(i).dat(j).VHM0_SW1]; 
                    VHM0_SW2 = [MERDAT(i).dat(j).VHM0_SW2]; 
                    VHM0_WW = [MERDAT(i).dat(j).VHM0_WW];
                    VMDR_SW1 = [MERDAT(i).dat(j).VMDR_SW1]; 
                    VMDR_SW2 = [MERDAT(i).dat(j).VMDR_SW2]; 
                    VMDR_WW = [MERDAT(i).dat(j).VMDR_WW];
                    VTM01_SW1 = [MERDAT(i).dat(j).VTM01_SW1]; 
                    VTM01_SW2 = [MERDAT(i).dat(j).VTM01_SW2]; 
                    VTM01_WW = [MERDAT(i).dat(j).VTM01_WW];
                else
                    tbuoy = [tbuoy; tbuoy(end); datenum(MERDAT(i).dat(j).time)]; 
                    % VCMX = [VCMX NaN MERDAT(i).dat(j).VCMX]; 
                    VHM0 = [VHM0 NaN MERDAT(i).dat(j).VHM0];
                    VHM0_SW1 = [VHM0_SW1 NaN MERDAT(i).dat(j).VHM0_SW1]; 
                    VHM0_SW2 = [VHM0_SW2 NaN MERDAT(i).dat(j).VHM0_SW2]; 
                    VHM0_WW = [VHM0_WW NaN MERDAT(i).dat(j).VHM0_WW];
                    VMDR_SW1 = [VMDR_SW1 NaN MERDAT(i).dat(j).VMDR_SW1]; 
                    VMDR_SW2 = [VMDR_SW2 NaN MERDAT(i).dat(j).VMDR_SW2]; 
                    VMDR_WW = [VMDR_WW NaN MERDAT(i).dat(j).VMDR_WW];
                    VTM01_SW1 = [VTM01_SW1 NaN MERDAT(i).dat(j).VTM01_SW1]; 
                    VTM01_SW2 = [VTM01_SW2 NaN MERDAT(i).dat(j).VTM01_SW2]; 
                    VTM01_WW = [VTM01_WW NaN MERDAT(i).dat(j).VTM01_WW];
                end
                % make plots for individual dives
                hf = figure; 
                % plot the heights
                ha1 = subplot(3,1,1);
                plot(ha1,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VHM0_SW1);
                hold(ha1,'on');
                plot(ha1,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VHM0_SW2);
                plot(ha1,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VHM0_WW);
                %plot(ha1,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VCMX);
                plot(ha1,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VHM0);
                ha1.Title.String = 'Heights (m)';
                bookfonts_TNR(14);
                %legend(ha1,'SW1','SW2','WW','Max','SigHght');
                legend(ha1,'SW1','SW2','WW','SigHght');
                % plot the directions
                ha2 = subplot(3,1,3);
                plot(ha2,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VMDR_SW1);
                hold(ha2,'on');
                plot(ha2,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VMDR_SW2);
                plot(ha2,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VMDR_WW);
                ha2.Title.String = 'Directions (deg)';
                bookfonts_TNR(14);
                legend(ha2,'SW1','SW2','WW');
                % plot the periods
                ha3 = subplot(3,1,2);
                plot(ha3,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VTM01_SW1);
                hold(ha3,'on');
                plot(ha3,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VTM01_SW2);
                plot(ha3,MERDAT(i).dat(j).time,MERDAT(i).dat(j).VTM01_WW);
                ha3.Title.String = 'Period (s)';
                bookfonts_TNR(14);
                legend(ha3,'SW1','SW2','WW');
                % save figure
                c_time = datestr(MERDAT(i).dat(j).time(1),'yyyymmdd');
                savefig([c_dirnametmp,c_time,'_copernicus'],hf.Number,'pdf');
                close(hf);
            end
        end
        % make plot for each buoy
        hf = figure;
        % plot the heights
        ha1 = subplot(3,1,1);
        plot(ha1,tbuoy,VHM0_SW1);
        hold(ha1,'on');
        plot(ha1,tbuoy,VHM0_SW2);
        plot(ha1,tbuoy,VHM0_WW);
        %plot(ha1,tbuoy,VCMX);
        plot(ha1,tbuoy,VHM0);
        ha1.Title.String = 'Heights (m)';
        bookfonts_TNR(14);
        %legend(ha1,'SW1','SW2','WW','Max','SigHght');
        legend(ha1,'SW1','SW2','WW','SigHght');
        % plot the directions
        ha2 = subplot(3,1,3);
        plot(ha2,tbuoy,VMDR_SW1);
        hold(ha2,'on');
        plot(ha2,tbuoy,VMDR_SW2);
        plot(ha2,tbuoy,VMDR_WW);
        ha2.Title.String = 'Directions (deg)';
        bookfonts_TNR(14);
        legend(ha2,'SW1','SW2','WW');
        % plot the directions
        ha3 = subplot(3,1,2);
        plot(ha3,tbuoy,VTM01_SW1);
        hold(ha3,'on');
        plot(ha3,tbuoy,VTM01_SW2);
        plot(ha3,tbuoy,VTM01_WW);
        ha3.Title.String = 'Period (s)';
        bookfonts_TNR(14);
        legend(ha3,'SW1','SW2','WW');
        % save figure
        fnametmp = MERDAT(i).bname;
        fnametmp(fnametmp=='.') = '_';
        savefig([c_MERDAT_plots,fnametmp,'_copernicus'],hf.Number,'pdf');
        close(hf);
    end
    % save new MERDAT
    save([c_MERDAT(1:end-4),'_COPERNICUS.mat'],'MERDAT','-v7.3');
end

