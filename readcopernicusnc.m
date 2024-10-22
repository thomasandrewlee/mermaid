% readcopernicusnc.m
% This script will read a copernicus marine netcdf .nc file downloaded
% using the CLI tool: https://help.marine.copernicus.eu/en/articles/7972861-copernicus-marine-toolbox-cli-subset
% This is the dataset this was made for: 
% https://data.marine.copernicus.eu/product/MEDSEA_ANALYSISFORECAST_WAV_006_017/download
%
% Created by: Thomas Lee
% Created on: 10/22/2024

%% init
close all
clear all
clc

%% settings
% netcdf file
c_ncfile = '/Users/tl7869/Research/mermaid/cmems_mod_med_wav_anfc_4.2km_PT1H-i_multi-vars_2.00E-8.96E_39.02N-43.98N_2021-12-01-2023-05-01.nc';
c_output = '/Users/tl7869/Desktop/CopernicusWave/';
c_savefile = [c_output,'COPERNICUS_TEST.mat'];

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
    load(c_savefile)
end

%% make map plots of the data at specific time steps
% define time steps

% plot coast

% plot heatmap

% write out

%% make time series of the data at specific locations (track MERDAT)
% load merdat, loop over tracks and times and associate copernicus data

% get position

% get time index

% associate

% make plots