This set of codes deals with MERMAID data as can be downloaded from Earthscope Oceans.
The code plotmermaid.m utilizes dependency readmhpsd.m to load PSD data from MERMAID floats
and plot them across temporal and spatial data scales. readcopernicusnc.m is to be run with 
an associated wave-hindcast .nc file from Copernicus to generate a structure wherein wave
data and MERMAID data are spatially and temporally associated. The output of this file is used
by the compare_acousticpressure_seastate.m file in the thomasandrewlee/microseism directory
associated with Lee et al. (submitted).
