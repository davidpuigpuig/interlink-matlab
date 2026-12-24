
format long
close all
clc

% STUDY OF THE INTERLINK BETWEEN SMALL SATELLITES IN A CONSTELLATION
% Author: David Puig Puig - david.puig.puig@estudiant.upc.edu
% Director: Miquel Sureda Anfres
% ESEIAAT - UPC

% Visual contact for two satellites analysis

% Reminder: All times are in UTC

%% Debugging
extra_menus = 1;
sgp4_enabled = 1;
csv_module = 1;
plot_module = 1;
pathfinding_module = 1;
detailed_log = 0; % 1 prints the result of each time step in the command window and the log file

%% Menu module
if extra_menus == 1
    % Introduction and information
    input_tle_list = {'Author: David Puig', 'Director: Miquel Sureda', 'ESEIAAT - UPC'};
    [indx,tf] = listdlg('ListString',input_tle_list,'Name','InterLink','PromptString','This tool is used to analyse visibility windows in satellite constellations',...
                        'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');
    if tf == 0
        disp('User selected Quit');
        return
    end
end
%% Input Parameters module

% Input Celestial Object System
if extra_menus == 1
    input_tle_list = {'Earth', 'Other'};
    [indx,tf] = listdlg('ListString',input_tle_list,'Name','Celestial Object System','PromptString','Select your analysis system:',...
                        'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');
    if tf == 0
        disp('User selected Quit');
        return
    end
else
    indx = 1;
end
    
% Common System Parameters

global mu;
k = 2*pi;      % Factor from [rev/s] to [rad/s]

if indx == 1
    % Earth System parameters
    body_radius = 6.378e6;                          % Radius of the primary body [m]
    extra_radius = 20000;                           % Extra radius for the primary body [m]
    S = body_radius + extra_radius;                 % Magnitude of the rise-set vector [m]
    mu = 3.986004418e14;                            % Standard gravitational parameter [m^3/s^2]
else
    % Other system parameters
    prompt = {'Primary body radius [m]:', 'Extra radius (atmosphere and other effects) [m]:', 'Mu parameter [m^3/s^2]:'};
    dlgtitle = 'Celestial Object System';
    dims = [1 70; 1 70; 1 70];
    system_answer = inputdlg(prompt,dlgtitle,dims);
    body_radius = str2double(system_answer{1});     % Radius of the primary body [m]
    extra_radius = str2double(system_answer{2});    % Extra radius for the primary body [m]
    S = body_radius + extra_radius;                 % Magnitude of the rise-set vector [m]
    mu = str2double(system_answer{3});              % Standard gravitational parameter [m^3/s^2]
end

% TLE input menu
input_tle_list = {'Examples', 'From .txt file (without blank lines between sets)', 'Paste'};
[indx,tf] = listdlg('ListString',input_tle_list,'Name','Two Line Element (TLE)','PromptString','Select a TLE input mode:',...
                    'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');

if tf == 0
    disp('User selected Quit');
    return
end

if indx == 1
    input_examples_list = {'EGYPTSAT 1', 'TRMM', 'GOES 3', 'NOAA 3', 'NAVSTAR 46'};
    [indx,tf] = listdlg('ListString',input_examples_list,'Name','Two Line Element (TLE)','PromptString','Select two or more TLE to analyse:',...
                        'SelectionMode','multiple','ListSize',[500,300],'OKString','Run','CancelString','Quit');
    
    % Hard-coded TLEs as input examples
    possible_example_answers = {{'EGYPTSAT 1                                                           ';
                                '1 31117U 07012A 08142.74302347 .00000033 00000-0 13654-4 0 2585      ';
                                '2 31117 098.0526 218.7638 0007144 061.2019 298.9894 14.69887657 58828'};
                                {'TRMM                                                                 ';
                                '1 25063U 97074A 08141.84184490 .00002948 00000-0 41919-4 0 7792      ';
                                '2 25063 034.9668 053.5865 0001034 271.1427 088.9226 15.55875272598945'};
                                {'GOES 3                                                               ';
                                '1 10953U 78062A 08140.64132336 -.00000110 00000-0 10000-3 0 1137     ';
                                '2 10953 014.2164 003.1968 0001795 336.4858 023.4617 01.00280027 62724'};
                                {'NOAA 3                                                               ';
                                '1 06920U 73086A 08141.92603915 -.00000030 00000-0 +10000-3 0 00067   ';
                                '2 06920 101.7584 171.9430 0006223 187.3360 172.7614 12.40289355563642'};
                                {'NAVSTAR 46                                                           ';
                                '1 25933U 99055A 08142.14123352 .00000019 00000-0 10000-3 0 00126     ';
                                '2 25933 051.0650 222.9439 0079044 032.8625 327.6958 02.00568102 63184'};
                                {'EGYPTSAT 1                                                           ';
                                '1 31117U 07012A 08142.74302347 .00000033 00000-0 13654-4 0 2585      ';
                                '2 31117 098.0526 218.7638 0007144 061.2019 298.9894 14.69887657 58828'}};
              
    if tf == 0
        disp('User selected Quit');
        return
    end
    
    if size(indx) == 1
        CreateStruct.Interpreter = 'tex';
        CreateStruct.WindowStyle = 'modal';
        msgbox('A minimum of two TLE sets are needed to compute visibility','Error',CreateStruct);
        return
    else
        % TLE variables extraction
        selected_example_answers = cell(1,1);
        count=1;
        for i=1:size(indx,2)  
            for j=1:3
            selected_example_answers{1}{count,1} = possible_example_answers{indx(i),1}{j};
            count=count+1;
            end
        end
        
        % Find the total number of satellites in the file
        num_satellites = size(indx,2);

        % Initialize array
        sat_id_line = zeros(1,num_satellites);
        line_count = 1;
        for i=1:num_satellites
            % Take every 3rd line
            sat_id_line(i) = line_count;
            txt_data = textscan(selected_example_answers{1}{line_count,1},'%s %s %s %s %s %s %s %s %s');

            OrbitData.ID(i) = txt_data{1};
            if isempty(txt_data{2})
                OrbitData.designation(i) = {''};
            else
                OrbitData.designation(i) = txt_data{2};
            end
            
            if isempty(txt_data{3})
                OrbitData.PRN(i) = {''};
            else
                OrbitData.PRN(i) = txt_data{3};
            end

            % Jump to the next Satellite Name line
            line_count  = line_count + 3;
        end

        % Find the two lines corresponding to the spacecraft in question
        for j=1:length(sat_id_line)

            % Find the first line of the first satellite
            index = sat_id_line(j);
            txt_data_second = textscan(selected_example_answers{1}{index+2,1},'%s %s %s %s %s %s %s %s %s');

            % Translate two line element data into orbital elements
            OrbitData.i(j)     = str2double(txt_data_second{1,3})*(pi/180); % Inclination [deg] to [rad]
            OrbitData.RAAN(j)  = str2double(txt_data_second{1,4})*(pi/180); % Right ascension of the ascending node[deg] to [rad]
            OrbitData.omega(j) = str2double(txt_data_second{1,6})*(pi/180); % Argument of the periapsis [deg] to [rad]
            OrbitData.M(j)     = str2double(txt_data_second{1,7})*(pi/180); % Mean anomaly [deg] to [rad]
            n                  = str2double(txt_data_second{1,8});          % Unperturbed mean motion [rev/day]
            OrbitData.n(j)     = n*2*pi/24/60/60;                           % Unperturbed mean motion [rad/s]
            OrbitData.a(j)     = ( mu / OrbitData.n(j)^2 )^(1/3);           % Semi-major axis [m]
            OrbitData.e(j)     = str2double(txt_data_second{1,5})*1e-7;     % Eccentricity [unitless]

            % Compute the UTC date / time
            txt_data_first    = textscan(selected_example_answers{1}{index+1,1},'%s %s %s %s %s %s %s %s %s');
            temp2             = txt_data_first{1,4};
            yy                = str2double(temp2{1}(1:2));
            yyyy              = 2000 + yy;
            start             = datenum([yyyy 0 0 0 0 0]);
            secs              = str2double(temp2{1}(3:length(temp2{1})))*24*3600;
            date1             = datevec(addtodate(start,floor(secs),'second'));
            remainder         = [0 0 0 0 0 mod(secs,1)];
            OrbitData.date{j} = datestr(date1+remainder,'dd-mmm-yyyy HH:MM:SS.FFF');

            % Compute ballistic coefficient in SI units
            temp3 = txt_data_first{1,7};
            if length(temp3{1}) == 7
                base  = str2double(temp3{1}(1:5));
                expo  = str2double(temp3{1}(6:7));
            elseif length(temp3{1}) == 8
                base  = str2double(temp3{1}(2:6));
                expo  = str2double(temp3{1}(7:8));
            else
                fprintf('Error in ballistic coefficient calculation\n')
                CreateStruct.Interpreter = 'tex';
                CreateStruct.WindowStyle = 'modal';
                msgbox('Error in ballistic coefficient calculation\n','Error',CreateStruct);            
                error('End program')
            end

            OrbitData.Bstar(j) = base*1e-5*10^expo;
            OrbitData.BC(j) = 1/12.741621/OrbitData.Bstar(j);

        end
    end
    
elseif indx == 2

    [file,path] = uigetfile('*.txt');

    if isequal(file,0)
        disp('User selected Cancel');
        return
    
    else
        disp(['User selected ', fullfile(path,file)]);
        % TLE file name and variables extraction
        fid_input = fopen(fullfile(path,file));
        txt_data = textscan(fid_input,'%s %s %s %s %s %s %s %s %s');

        % Find the total number of satellites in the file
        num_satellites = length(txt_data{1})/3;

        % Initialize array
        sat_id_line = zeros(1,num_satellites);
        line_count = 1;
        for i=1:num_satellites
            % Take every 3rd line
            sat_id_line(i) = line_count;

            OrbitData.ID(i) = txt_data{1}(line_count);
            if isempty(txt_data{2}(line_count))
                OrbitData.designation(i) = {''};
            else
                OrbitData.designation(i) = txt_data{2}(line_count);
            end
            
            if isempty(txt_data{3}(line_count))
                OrbitData.PRN(i) = {''};
            else
                OrbitData.PRN(i) = txt_data{3}(line_count);
            end
            
            % Jump to the next Satellite Name line
            line_count  = line_count + 3;
        end

        % Find the two lines corresponding to the spacecraft in question
        for j=1:length(sat_id_line)
            
            % Find the first line of the first satellite
            index = sat_id_line(j);

            % Translate two line element data into orbital elements
            OrbitData.i(j)     = str2double(txt_data{1,3}{index+2})*(pi/180);           % Inclination [deg] to [rad]
            OrbitData.RAAN(j)  = str2double(txt_data{1,4}{index+2})*(pi/180);           % Right ascension of the ascending node[deg] to [rad]
            OrbitData.omega(j) = str2double(txt_data{1,6}{index+2})*(pi/180);           % Argument of the periapsis [deg] to [rad]
            OrbitData.M(j)     = str2double(txt_data{1,7}{index+2})*(pi/180);           % Mean anomaly [deg] to [rad]
            n                  = str2double(txt_data{1,8}{index+2});                    % Unperturbed mean motion [rev/day]
            OrbitData.n(j)     = n*2*pi/24/60/60;                                       % Unperturbed mean motion [rad/s]
            OrbitData.a(j)     = ( mu / OrbitData.n(j)^2 )^(1/3);                       % Semi-major axis [m]
            OrbitData.e(j)     = str2double(txt_data{1,5}{index+2})*1e-7;               % Eccentricity [unitless]

            % Compute the UTC date / time
            temp2             = txt_data{1,4}{index+1};
            yy                = str2double(temp2(1:2));
            yyyy              = 2000 + yy;
            start             = datenum([yyyy 0 0 0 0 0]);
            secs              = str2double(temp2(3:length(temp2)))*24*3600;
            date1             = datevec(addtodate(start,floor(secs),'second'));
            remainder         = [0 0 0 0 0 mod(secs,1)];
            OrbitData.date{j} = datestr(date1+remainder,'dd-mmm-yyyy HH:MM:SS.FFF');

            % Compute ballistic coefficient in SI units
            temp3 = txt_data{1,7}{index+1};
            if length(temp3) == 7
                base  = str2double(temp3(1:5));
                expo  = str2double(temp3(6:7));
            elseif length(temp3) == 8
                base  = str2double(temp3(2:6));
                expo  = str2double(temp3(7:8));
            else
                fprintf('Error in ballistic coefficient calculation\n')
                CreateStruct.Interpreter = 'tex';
                CreateStruct.WindowStyle = 'modal';
                msgbox('Error in ballistic coefficient calculation\n','Error',CreateStruct);
                error('end program')
                return
            end

            OrbitData.Bstar(j) = base*1e-5*10^expo;
            OrbitData.BC(j) = 1/12.741621/OrbitData.Bstar(j); 
            
        end
    end

elseif indx == 3
    
    prompt = 'How many TLEs do you want to analyse?';
    dlgtitle = 'Paste TLE';
    dims = [1 69];
    tle_num_answer = inputdlg(prompt,dlgtitle,dims);
    
    if isempty(tle_num_answer) 
        disp('User selected Cancel');
        return
    end
    
    number_of_tle = str2double(tle_num_answer);
    
    if number_of_tle < 2
        CreateStruct.Interpreter = 'tex';
        CreateStruct.WindowStyle = 'modal';
        msgbox('A minimum of two TLE sets are needed to compute visibility','Error',CreateStruct);
        return
    end
    
    prompt = sprintf('Enter %d sets of TLE without blank lines between sets:', number_of_tle);
    dlgtitle = 'Paste TLE';
    dims = [3*number_of_tle 69];
    tle_pasted_answer = inputdlg(prompt,dlgtitle,dims);
    
    if isempty(tle_pasted_answer)
        disp('User selected Cancel');
        return
    end
    
    % TLE variables extraction

    % Find the total number of satellites in the file
    num_satellites = str2double(tle_num_answer);

    % Initialize array
    sat_id_line = zeros(1,num_satellites);
    line_count = 1;
    for i=1:num_satellites
        % Take every 3rd line
        sat_id_line(i) = line_count;
        txt_data = textscan(tle_pasted_answer{1}(line_count,1:69),'%s %s %s %s %s %s %s %s %s');
         
        OrbitData.ID(i) = txt_data{1};
            if isempty(txt_data{2})
                OrbitData.designation(i) = {''};
            else
                OrbitData.designation(i) = txt_data{2};
            end
            
            if isempty(txt_data{3})
                OrbitData.PRN(i) = {''};
            else
                OrbitData.PRN(i) = txt_data{3};
            end
        
        % Jump to the next Satellite Name line
        line_count  = line_count + 3; 
    end

    % Find the two lines corresponding to the spacecraft in question
    for j=1:length(sat_id_line)
        
        % Find the first line of the first satellite
        index = sat_id_line(j);
        txt_data_second = textscan(tle_pasted_answer{1}(index+2,1:69),'%s %s %s %s %s %s %s %s %s');
        
        % Translate two line element data into orbital elements
        OrbitData.i(j)     = str2double(txt_data_second{1,3})*(pi/180);     % Inclination [deg] to [rad]
        OrbitData.RAAN(j)  = str2double(txt_data_second{1,4})*(pi/180);     % Right ascension of the ascending node[deg] to [rad]
        OrbitData.omega(j) = str2double(txt_data_second{1,6})*(pi/180);     % Argument of the periapsis [deg] to [rad]
        OrbitData.M(j)     = str2double(txt_data_second{1,7})*(pi/180);     % Mean anomaly [deg] to [rad]
        n                  = str2double(txt_data_second{1,8});              % Unperturbed mean motion [rev/day]
        OrbitData.n(j)     = n*2*pi/24/60/60;                               % Unperturbed mean motion [rad/s]
        OrbitData.a(j)     = ( mu / OrbitData.n(j)^2 )^(1/3);               % Semi-major axis [m]
        OrbitData.e(j)     = str2double(txt_data_second{1,5})*1e-7;         % Eccentricity [unitless]

        % Compute the UTC date / time
        txt_data_first = textscan(tle_pasted_answer{1}(index+1,1:69),'%s %s %s %s %s %s %s %s %s');
        temp2             = txt_data_first{1,4};
        yy                = str2double(temp2{1}(1:2));
        yyyy              = 2000 + yy;
        start             = datenum([yyyy 0 0 0 0 0]);
        secs              = str2double(temp2{1}(3:length(temp2{1})))*24*3600;
        date1             = datevec(addtodate(start,floor(secs),'second'));
        remainder         = [0 0 0 0 0 mod(secs,1)];
        OrbitData.date{j} = datestr(date1+remainder,'dd-mmm-yyyy HH:MM:SS.FFF');

        % Compute ballistic coefficient in SI units
        temp3 = txt_data_first{1,7};
        if length(temp3{1}) == 7
            base  = str2double(temp3{1}(1:5));
            expo  = str2double(temp3{1}(6:7));
        elseif length(temp3{1}) == 8
            base  = str2double(temp3{1}(2:6));
            expo  = str2double(temp3{1}(7:8));
        else
            fprintf('Error in ballistic coefficient calculation\n')
            CreateStruct.Interpreter = 'tex';
            CreateStruct.WindowStyle = 'modal';
            msgbox('Error in ballistic coefficient calculation\n','Error',CreateStruct);            
            error('End program')
        end
        
        OrbitData.Bstar(j) = base*1e-5*10^expo;
        OrbitData.BC(j) = 1/12.741621/OrbitData.Bstar(j); 
        
    end
    
end

% Simulation Parameters menu
if extra_menus == 1   
    input_simulation_list = {'From Now to Tomorrow (24h simulation) and 4320 time divisions', 'Other'};
    [indx,tf] = listdlg('ListString',input_simulation_list,'Name','Simulation Time','PromptString','Select a UTC time for your analysis:',...
                        'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');
    if tf == 0
        disp('User selected Quit');
        return
    end
else
    indx = 1;
end

disp('Starting InterLink...')

if indx == 1
    % Simulation Parameters
    start_time = datetime('now', 'TimeZone', 'UTC');
    
    start_time_unix = posixtime(datetime(start_time));
    fprintf('Conversion of the simulation start time: %s is %d in Unix time\n', start_time, start_time_unix);                       % Command window print
    start_time_to_log = sprintf('Conversion of the simulation start time: %s is %d in Unix time', start_time, start_time_unix);
    
    end_time = datetime('now', 'TimeZone', 'UTC') + days(1);
    
    end_time_unix = posixtime(datetime(end_time));
    fprintf('Conversion of the simulation end time: %s is %d in Unix time\n', end_time, end_time_unix);                             % Command window print
    end_time_to_log = sprintf('Conversion of the simulation end time: %s is %d in Unix time', end_time, end_time_unix);
    
    time_divisions = 4320; %4320 is every 20 seconds for a 24h simulation
     
else
    prompt = {'Simulation start:', 'Simulation end:', 'Time divisions (steps):'};
    dlgtitle = 'Simulation Time. Example: 22-Jan-2019 13:22:22';
    dims = [1 70; 1 70; 1,70];
    simulation_answer = inputdlg(prompt,dlgtitle,dims);
    start_time = simulation_answer{1};
    end_time = simulation_answer{2};
    time_divisions = round(str2double(simulation_answer{3}));
  
    start_time_unix = posixtime(datetime(start_time));
    fprintf('Conversion of the simulation start time: %s is %d in Unix time\n', start_time, start_time_unix);                       % Command window print
    start_time_to_log = sprintf('Conversion of the simulation start time: %s is %d in Unix time', start_time, start_time_unix);
    end_time_unix = posixtime(datetime(end_time));
    fprintf('Conversion of the simulation end time: %s is %d in Unix time\n', end_time, end_time_unix);                             % Command window print
    end_time_to_log = sprintf('Conversion of the simulation end time: %s is %d in Unix time', end_time, end_time_unix);
       
end

increment = (end_time_unix-start_time_unix)/time_divisions;                                                                         % Time increment [s]
num_steps = time_divisions+1;                                                                                                       % Number of time steps

% Satellite orbit parameters

for i=1:num_satellites
    OrbitData.epoch(i) = posixtime(datetime(char(OrbitData.date(i)),'InputFormat','dd-MMM-yyyy HH:mm:ss.SSS','Locale','en_US'));
    OrbitData.T(i) = OrbitData.epoch(i)-OrbitData.M(i)/OrbitData.n(i);
    OrbitData.q(i) = OrbitData.a(i)*(1-OrbitData.e(i));
end

num_pairs=0;
for sat1=1:num_satellites-1
    for sat2=sat1+1:num_satellites    
        num_pairs = num_pairs +1; 
    end
end

% Preallocated variables
max_windows = 1000;                                                          % Maximum number of visibility windows stored per pair
n = zeros(1, num_satellites);                                           % Unperturbed mean motion [rad/s]
M = zeros(1, num_satellites);                                           % Mean anomaly [rad]
Fn = zeros(1, num_satellites);                                          % Eccentric anomaly from Kepler's Equation for hyperbolic orbit (n) [rad]
Fn1 = zeros(1, num_satellites);                                         % Eccentric anomaly from Kepler's Equation for hyperbolic orbit (n+1) [rad] 
f = zeros(1, num_satellites);                                           % True Anomaly [rad]
A = zeros(1, num_satellites);                                           % Barker's Equation parameter
B = zeros(1, num_satellites);                                           % Barker's Equation parameter
C = zeros(1, num_satellites);                                           % Barker's Equation parameter
Px = zeros(1, num_satellites);                                          % First component of the unit orientation vector (dynamical center-periapsis) [m] 
Py = zeros(1, num_satellites);                                          % Second component of the unit orientation vector (dynamical center-periapsis) [m] 
Pz = zeros(1, num_satellites);                                          % Third component of the unit orientation vector (dynamical center-periapsis) [m] 
Qx = zeros(1, num_satellites);                                          % First component of the unit orientation vector (advanced to P by a right angle in the motion direction) [m] 
Qy = zeros(1, num_satellites);                                          % Second component of the unit orientation vector (advanced to P by a right angle in the motion direction) [m] 
Qz = zeros(1, num_satellites);                                          % Third component of the unit orientation vector (advanced to P by a right angle in the motion direction) [m] 
r = zeros(1, num_satellites);                                           % Magnitude of the vector from the center of the primary body to the satellite [m]
xi = zeros(1, num_satellites);                                          % Component of r_vector in the periapsis line [m]
eta = zeros(1, num_satellites);                                         % Component of r_vector in the descending node line [m]
r_vector = zeros(num_steps, 3, num_satellites);                         % Vector from the center of the primary body to each satellite in each time step [m]
parameter = zeros(1, num_satellites);                                   % Semi-parameter of the orbit [m]
Rv = zeros(num_steps, num_pairs);                                       % Distance from earth (+ extra distance) to satellite-satellite line [m]
if csv_module == 1
    csv_satellite = cell(num_steps, num_satellites);                    % CSV columns that only depend on one satellite, in text
end
WindowsData = struct('start', zeros(num_satellites, num_satellites, max_windows), 'end', zeros(num_satellites, num_satellites, max_windows), 'time', zeros(num_satellites, num_satellites, max_windows));
WindowsDataFirst = struct('start', zeros(num_satellites, num_satellites, max_windows), 'end', zeros(num_satellites, num_satellites, max_windows), 'time', zeros(num_satellites, num_satellites, max_windows));

%% Log file module
if extra_menus == 1
    prompt = 'Name this analysis: Log file format will be yyyymmddHHMMSS-Name.txt';
    dlgtitle = 'Log file name';
    dims = [1 69];
    name_log = inputdlg(prompt,dlgtitle,dims);

    if isempty(name_log)
        disp('User selected Cancel');
        return
    end
else 
    name_log = {'DebugTest'};
end

date_log = datestr(now,'yyyymmddHHMMSS');
full_name_log = sprintf('%s-%s.txt',date_log,name_log{1});

fopen(fullfile([pwd, '/logs'], full_name_log), 'w'); % Create log file overwriting old one
fid_log = fopen(fullfile([pwd, '/logs'], full_name_log), 'a'); % Setting log file to append mode
if fid_log == -1
  error('Cannot open log file.');
end

fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Starting InterLink...');
fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), start_time_to_log);         % Appending simulation start time to log file
fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), end_time_to_log);           % Appending simulation end time to log file
fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'TLE data collected. Format: ID-designation-PRN-i-RAAN-omega-M-n-a-e-date-BC-epoch-T-q'); % Log file print
for i=1:num_satellites
    tle_log_print = strcat(OrbitData.ID{i},'-',OrbitData.designation{i},'-',OrbitData.PRN{i},'-',num2str(OrbitData.i(i)),'-',num2str(OrbitData.RAAN(i)),'-',num2str(OrbitData.omega(i)),'-',...
                            num2str(OrbitData.M(i)),'-',num2str(OrbitData.n(i)),'-',num2str(OrbitData.a(i)),'-',num2str(OrbitData.e(i)),'-',OrbitData.date{i},'-',num2str(OrbitData.BC(i)),'-',...
                            num2str(OrbitData.epoch(i)),'-',num2str(OrbitData.T(i)),'-',num2str(OrbitData.q(i)));
    fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), tle_log_print); % Log file print
end
disp('TLE data collected:'); % Command window print
disp(OrbitData); % Command window print

% Print TLE parameters in command window

% Log file is closed with "fclose" function once the algorithm is ended

%% Satellites names for the CSV

for m=1:num_satellites
    current_sat_name = strcat(OrbitData.ID{m},OrbitData.designation{m});
    if m == 1
        all_sat_names = current_sat_name;
    else
        all_sat_names = strcat(all_sat_names,'-',current_sat_name);
    end
end

%% 3D Visuals module

% Add path to the Earth plotting function and TLE data preparation
addpath([pwd, '\Plot Earth']);
addpath([pwd, '\TLE Plotter']);

% Simulation Start Date
simStart = start_time;

% Compute sidereal time
GMST = utc2gmst(datetime(simStart)); % [rad]

% Create a time vector
tSim = linspace(start_time_unix, end_time_unix, num_steps);

% Allocate space
RSave = NaN(length(tSim), 3, num_satellites);

%% Visibility Algorithm

addpath([pwd, '\SGP4']);

OrbitDataProp = OrbitData;

sim_times = start_time_unix:increment:end_time_unix; % Simulation time and time discretization

tic; % Runtime start

% Positions of each satellite. They do not depend on the pair, so they are calculated only once
for i=1:num_satellites

    satellite_name = strcat(OrbitData.ID{i},OrbitData.designation{i});
    fprintf('Calculating positions of satellite %d of %d: %s\n', i, num_satellites, satellite_name); % Command window print

    for step_count=1:num_steps

        t = sim_times(step_count);

        if sgp4_enabled == 1
            % Time since the epoch of this satellite's TLE
            tsince = (t - OrbitData.epoch(i))/60; % from [s] to [min] for sgp4 function
            [pos, vel, OrbitDataProp] = sgp4(tsince, OrbitData, i);
        end
        OrbitDataProp.a(i) = ( mu / OrbitDataProp.n(i)^2 )^(1/3);
        OrbitDataProp.q(i) = OrbitDataProp.a(i)*(1-OrbitDataProp.e(i));

        % Step 1 - Finding unperturbed mean motion
        if OrbitDataProp.e(i) >= 0 
            n(i) = OrbitDataProp.n(i);
        else
            error('Eccentricity cannot be a negative value')
        end

        % Step 2 - Solving Mean Anomaly
        if sgp4_enabled == 1
            M(i) = OrbitDataProp.M(i); % Includes the secular J2 drift, which n(i)*(t-T(i)) leaves out
        else
            M(i) = n(i)*(t-OrbitData.T(i));
        end

        % Step 3 - Finding true anomaly 
        if OrbitDataProp.e(i) > 1
            Fn(i) = 6*M(i);
            error = 1;
            while error > 1e-8
                Fn1(i) = Fn(i) + (M(i)-OrbitDataProp.e(i)*sinh(Fn(i))+Fn(i))/(OrbitDataProp.e(i)*cosh(Fn(i))-1);
                error = abs(Fn1(i)-Fn(i));
                Fn(i) = Fn1(i);
            end

            f(i) = atan((-sinh(Fn(i))*sqrt(OrbitDataProp.e(i)^2-1))/(cosh(Fn(i))-OrbitDataProp.e(i)));

        elseif OrbitDataProp.e(i) == 1
            A(i) = (3/2)*M(i);
            B(i) = (sqrt(A(i)^2+1)+A(i))^(1/3);
            C(i) = B(i)-1/B(i);
            f(i) = 2*atan(C(i));

        elseif OrbitDataProp.e(i) < 1 && OrbitDataProp.e(i) >= 0
            % Convert mean anomaly to true anomaly.
            % First, compute the eccentric anomaly.
            Ea = Keplers_Eqn(M(i),OrbitDataProp.e(i));

            % Compute the true anomaly f.
            y = sin(Ea)*sqrt(1-OrbitDataProp.e(i)^2)/(1-OrbitDataProp.e(i)*cos(Ea));
            z = (cos(Ea)-OrbitDataProp.e(i))/(1-OrbitDataProp.e(i)*cos(Ea));

            f(i) = atan2(y,z);

        else
            error('Eccentricity cannot be a negative value')
        end

        % Step 4 - Finding primary body center to satellite distance
        r(i) = (1+OrbitDataProp.e(i))*OrbitDataProp.q(i)/(1+OrbitDataProp.e(i)*cos(f(i)));

        % Step 5 - Finding standard orientation vectors
        Px(i) = cos(OrbitDataProp.omega(i))*cos(OrbitDataProp.RAAN(i))-sin(OrbitDataProp.omega(i))*sin(OrbitDataProp.RAAN(i))*cos(OrbitDataProp.i(i));
        Py(i) = cos(OrbitDataProp.omega(i))*sin(OrbitDataProp.RAAN(i))+sin(OrbitDataProp.omega(i))*cos(OrbitDataProp.RAAN(i))*cos(OrbitDataProp.i(i));
        Pz(i) = sin(OrbitDataProp.omega(i))*sin(OrbitDataProp.i(i));
        Qx(i) = -sin(OrbitDataProp.omega(i))*cos(OrbitDataProp.RAAN(i))-cos(OrbitDataProp.omega(i))*sin(OrbitDataProp.RAAN(i))*cos(OrbitDataProp.i(i));
        Qy(i) = -sin(OrbitDataProp.omega(i))*sin(OrbitDataProp.RAAN(i))+cos(OrbitDataProp.omega(i))*cos(OrbitDataProp.RAAN(i))*cos(OrbitDataProp.i(i));
        Qz(i) = cos(OrbitDataProp.omega(i))*sin(OrbitDataProp.i(i));

        % Step 6 - Finding components of the primary body center to satellite vector in the orbital plane
        xi(i) = r(i)*cos(f(i));
        eta(i) = r(i)*sin(f(i));

        % Step 7 - Finding primary body center to satellite vector
        if sgp4_enabled == 1
            r_fullvector = pos*1000; % SGP4 position, from [km] to [m]. Includes drag and periodic terms
        else
            r_fullvector = xi(i)*[Px(i) Py(i) Pz(i)] + eta(i)*[Qx(i) Qy(i) Qz(i)];
        end
        r_vector(step_count,:,i) = r_fullvector;

        % Step 8 - Finding Parameter or Semi-parameter
        parameter(i) = OrbitDataProp.a(i)*(1-OrbitDataProp.e(i)^2);

        % Step 9 - Transformation for 3D visuals
        % Adjust RAAN such that we are consistent with Earth's current
        % orientation. This is a conversion to Longitude of the
        % Ascending Node (LAN). 
        RAAN2 = OrbitDataProp.RAAN(i) - GMST;

        % Convert to ECI and save the data.
        [X,~] = COE2RV(OrbitDataProp.a(i), OrbitDataProp.e(i), OrbitDataProp.i(i), RAAN2, OrbitDataProp.omega(i), M(i));
        RSave(step_count,:,i) = X';

        % CSV columns of this satellite
        if csv_module == 1
            csv_satellite{step_count,i} = sprintf('%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s', satellite_name, OrbitData.PRN{i},...
                                                    OrbitDataProp.i(i), OrbitDataProp.RAAN(i), OrbitDataProp.omega(i), M(i), OrbitDataProp.n(i), OrbitDataProp.a(i), OrbitDataProp.e(i),...
                                                    OrbitData.date{i}, OrbitData.Bstar(i), OrbitData.BC(i), f(i), xi(i), eta(i), parameter(i), r(i));
        end

    end

end

% Visibility of each pair, for all the time steps at once
step_dates = cellstr(datestr(datetime(sim_times(:),'ConvertFrom','posixtime'),'dd-mmm-yyyy HH:MM:SS')); % For the log file
total_pairs = num_pairs;
num_pairs = 0;

for sat1=1:num_satellites-1

    for sat2=sat1+1:num_satellites

        num_pairs = num_pairs + 1;

        % Step 10 - Solving visibility equation

        % Closest point to the primary body center on the segment that joins both satellites
        r1 = r_vector(:,:,sat1);
        r2 = r_vector(:,:,sat2);
        r12 = r2 - r1;
        k_segment = min(1, max(0, -sum(r1.*r12,2)./sum(r12.^2,2)));
        k_segment(sum(r12.^2,2) == 0) = 0; % Both satellites are at the same position

        % Margin between the segment and the primary body plus the extra radius. Positive means visibility
        Rv(:,num_pairs) = sqrt(sum((r1 + k_segment.*r12).^2,2)) - S;

        % Pathfinder feed. A window ends in the first step without visibility or in the last step of the simulation
        visible = Rv(:,num_pairs) > 0;
        window_start = find(visible & ~[false; visible(1:end-1)]);
        window_end = min(find(visible & ~[visible(2:end); false]) + 1, num_steps);
        num_windows = length(window_start);

        % Step 11 - Print results for this pair
        pair_result = sprintf('Pair %d of %d: %s%s and %s%s - %.1f%% visible, %d windows', num_pairs, total_pairs, OrbitData.ID{sat1}, OrbitData.designation{sat1},...
                                OrbitData.ID{sat2}, OrbitData.designation{sat2}, 100*mean(visible), num_windows);
        fprintf('%s\n', pair_result); % Command window print
        log_date = datestr(datetime('now', 'TimeZone', 'UTC'));
        if detailed_log == 1
            for k=1:num_steps
                if visible(k)
                    step_result = '--- Direct line of sight';
                else
                    step_result = '--- Non-visibility';
                end
                result_to_log = sprintf('The result for %s%s and %s%s at %s is %d %s', OrbitData.ID{sat1}, OrbitData.designation{sat1}, OrbitData.ID{sat2}, OrbitData.designation{sat2}, step_dates{k}, Rv(k,num_pairs), step_result);
                fprintf('%s\n', result_to_log); % Command window print
                fprintf(fid_log, '%s: %s\n', log_date, result_to_log); % Log print
            end
        end
        fprintf(fid_log, '%s: %s\n', log_date, pair_result); % Log print
        for k=1:num_windows
            WindowsData.start(sat1,sat2,k) = sim_times(window_start(k));
            WindowsData.end(sat1,sat2,k) = sim_times(window_end(k));
            WindowsData.time(sat1,sat2,k) = WindowsData.end(sat1,sat2,k) - WindowsData.start(sat1,sat2,k);
            WindowsData.start(sat2,sat1,k) = WindowsData.start(sat1,sat2,k);
            WindowsData.end(sat2,sat1,k) = WindowsData.end(sat1,sat2,k);
            WindowsData.time(sat2,sat1,k) = WindowsData.time(sat1,sat2,k);
            fprintf(fid_log, '%s: Window %d. Start: %s - End: %s\n', log_date, k, step_dates{window_start(k)}, step_dates{window_end(k)}); % Log print
        end

    end

end

toc; % Runtime end

%% CSV output file module
if csv_module == 1
    if isfile(fullfile([pwd, '\Data Output Files'],'InterlinkData.csv'))
    else
        disp('Creating CSV file...') % Command window print
        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Creating CSV file...'); % Log print
        fid_csv = fopen(fullfile([pwd, '\Data Output Files'],'InterlinkData.csv'), 'w');
        if fid_csv == -1
            error('Cannot open file');
        end
        headers = {'Simulation ID', 'Analysis', 'Simulation Date Time', 'Simulation Unix Time', 'Satellite 1', 'Satellite 2', 'Satellites Number', 'Satellites Names', 'R_Visibility', 'R_Margin', 'Satellite ID', 'PRN', ...
                    'Inclination', 'RAAN', 'Argument periapsis', 'Mean Anomaly', 'Mean Motion', 'Semimajor axis', 'Eccentricity', 'TLE Date', 'Bstar', 'Ballistic Coefficient', 'True Anomaly', 'Xi', 'Eta', 'Parameter', 'R_vector'};
        fprintf(fid_csv,'%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s\n', headers{1:27});
        fclose(fid_csv);
    end

    disp('Inserting data to CSV file...') % Command window print
    fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Inserting data to CSV file...'); % Log print
    fid_csv = fopen(fullfile([pwd, '\Data Output Files'],'InterlinkData.csv'), 'a');
    if fid_csv>0
        % Columns 3 and 4, the same for all pairs
        csv_time = cell(1, num_steps);
        for i=1:num_steps
            csv_time{i} = sprintf('%s;%s', datetime(sim_times(i),'ConvertFrom','posixtime'), sim_times(i));
        end

        num_pairs = 0;
        for sat1=1:num_satellites-1
            for sat2=sat1+1:num_satellites
                num_pairs = num_pairs + 1;
                % Two rows per time step, one per satellite. Rows have the start of the row, the visibility values and the satellite columns
                pair_names = sprintf('%s;%s;%d;%s', strcat(OrbitData.ID{sat1},OrbitData.designation{sat1}), strcat(OrbitData.ID{sat2},OrbitData.designation{sat2}), num_satellites, all_sat_names);
                csv_rows = cell(5, 2, num_steps);
                csv_rows(1,1,:) = csv_time;
                csv_rows(2,:,:) = {pair_names};
                csv_rows(3,1,:) = num2cell(-Rv(:,num_pairs)); % Negative means visibility
                csv_rows(4,1,:) = num2cell(Rv(:,num_pairs));
                csv_rows(5,1,:) = csv_satellite(:,sat1);
                csv_rows(1,2,:) = csv_rows(1,1,:);
                csv_rows(3:4,2,:) = csv_rows(3:4,1,:);
                csv_rows(5,2,:) = csv_satellite(:,sat2);
                fprintf(fid_csv, [strrep(strrep(full_name_log,'\','\\'),'%','%%'), ';Visibility Analysis;%s;%s;%s;%s;%s\n'], csv_rows{:});
            end
        end
    end

    fclose(fid_csv); % Closing InterlinkData csv file
    fclose(fid_log); % Closing log file
end

%% Plot the orbit
if plot_module == 1
    % Plot the Earth
    % If you want a color Earth, use 'neomap', 'BlueMarble'
    % If you want a black and white Earth, use 'neomap', 'BlueMarble_bw'
    % A smaller sample step gives a finer resolution Earth
    disp('Opening plot module...') % Command window print

    fid_log = fopen(fullfile([pwd, '/logs'], full_name_log), 'a'); % Setting log file to append mode

    if fid_log == -1
      error('Cannot open log file.');
    end

    fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Opening plot module...');
    fclose(fid_log); % Closing log file

    % Simulation Unix time vector converted to DateTimes strings inside a cell
    tSim_strings = cell(1, num_steps);
    for t=1:num_steps
        tSim_strings{t} = datestr(datetime(tSim(t),'ConvertFrom','posixtime'));
    end

    plot_list = {'Static Plot', 'Live Plots. See color legend in 1 vs 1 plot to identify satellites. It may take a lot of time. MP4 Animation will be created in Data Output Files (Warning: do not move the figure windows while recording).'};
    [indx,~] = listdlg('ListString',plot_list,'Name','3D Plot','PromptString','Select a plot mode:','SelectionMode','single','ListSize',[1000,300],'OKString','Plot','CancelString','Quit');

    colors = lines(num_satellites);

    if indx == 2
        % Static plot
        h1 = plotearth('neomap', 'BlueMarble_bw', 'SampleStep', 4);
        for i=1:num_satellites
            plot3(RSave(:,1,i) / body_radius, RSave(:,2,i) / body_radius, RSave(:,3,i) / body_radius,...
                  'color', colors(i,:), 'LineWidth', 1, 'DisplayName', strcat(OrbitData.ID{i}, OrbitData.designation{i}, ' - Orbit'))
            plot3(RSave(1,1,i) / body_radius, RSave(1,2,i) / body_radius, RSave(1,3,i) / body_radius,...
                  '.', 'color', colors(i,:), 'MarkerSize', 30, 'DisplayName', strcat(OrbitData.ID{i}, OrbitData.designation{i}, ' - Starting Point'))
        end
        lgd2 = legend('AutoUpdate', 'off');

        % Live 3D plot
        disp('Do not maximize Live Plot window (animation being recorded)') % Command window print

        fid_log = fopen(fullfile([pwd, '/logs'], full_name_log), 'a'); % Setting log file to append mode

        if fid_log == -1
          error('Cannot open log file.');
        end

        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Do not maximize Live Plot window (animation being recorded)');
        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'The video''s width and height has been padded to be a multiple of two as required by the H.264 codec');
        fclose(fid_log); % Closing log file

        num_pairs = 0;
        % Create the video writer with the desired fps
        writerObj = VideoWriter(fullfile([pwd, '\Data Output Files'],sprintf('LivePlot-%s.mp4',sprintf('%s-%s',date_log,name_log{1}))), 'MPEG-4');
        writerObj.FrameRate = 10;
        % Set the seconds per image
        % Open the video writer
        open(writerObj);

        h2 = plotearth('neomap', 'BlueMarble_bw', 'SampleStep', 4);
        for sat1=1:num_satellites-1

            for sat2=sat1+1:num_satellites
                num_pairs = num_pairs + 1;
                hold on

                for t=1:num_steps
                        i = sat1;
                        for x=1:2
                            if Rv(t, num_pairs) > 0 && i == sat1
                                curve = animatedline('LineWidth',2,'color', [100, 255, 110] / 255, 'DisplayName', 'Visibility', 'HandleVisibility', 'on'); % Green color
                            elseif Rv(t, num_pairs) <= 0 && i == sat1
                                curve = animatedline('LineWidth',2,'color', [225, 90, 90] / 255, 'DisplayName', 'Non-visibility', 'HandleVisibility', 'on'); % Red color
                            elseif Rv(t, num_pairs) > 0 && i == sat2
                                curve = animatedline('LineWidth',2,'color', [100, 255, 110] / 255, 'DisplayName', 'Visibility', 'HandleVisibility', 'off'); % Green color
                            elseif Rv(t, num_pairs) <= 0 && i == sat2
                                curve = animatedline('LineWidth',2,'color', [225, 90, 90] / 255, 'DisplayName', 'Non-visibility', 'HandleVisibility', 'off'); % Red color
                            end
                            if i == sat1
                                head1 = scatter3(RSave(t,1,sat1) / body_radius, RSave(t,2,sat1) / body_radius, RSave(t,3,sat1) / body_radius, 'filled', 'MarkerFaceColor', colors(sat1,:),... 
                                            'DisplayName', strcat(OrbitData.ID{sat1}, OrbitData.designation{sat1}), 'HandleVisibility', 'on');
                            elseif i == sat2
                                head2 = scatter3(RSave(t,1,sat2) / body_radius, RSave(t,2,sat2) / body_radius, RSave(t,3,sat2) / body_radius, 'filled', 'MarkerFaceColor', colors(sat2,:),... 
                                        'DisplayName', strcat(OrbitData.ID{sat2}, OrbitData.designation{sat2}), 'HandleVisibility', 'on');
                            end
                            addpoints(curve, RSave(1:t,1,i) / body_radius, RSave(1:t,2,i) / body_radius, RSave(1:t,3,i) / body_radius);
                            drawnow;
                            F = getframe(gcf);
                            writeVideo(writerObj, F);
                            pause(0.01)
                            i = sat2;
                        end

                        lgd = legend(tSim_strings{t});
                        lgd.FontSize = 15;
                        delete(head1);
                        delete(head2);
                end

            end

        end

        % Close the writer object
        close(writerObj);

    elseif indx == 1
        % Static plot
        h1 = plotearth('neomap', 'BlueMarble_bw', 'SampleStep', 4);
        for i=1:num_satellites
            plot3(RSave(:,1,i) / body_radius, RSave(:,2,i) / body_radius, RSave(:,3,i) / body_radius,...
                  'color', colors(i,:), 'LineWidth', 1, 'DisplayName', strcat(OrbitData.ID{i}, OrbitData.designation{i}, ' - Orbit'))
            plot3(RSave(1,1,i) / body_radius, RSave(1,2,i) / body_radius, RSave(1,3,i) / body_radius,...
                  '.', 'color', colors(i,:), 'MarkerSize', 30, 'DisplayName', strcat(OrbitData.ID{i}, OrbitData.designation{i}, ' - Starting Point'))
        end
        lgd2 = legend();
    end
end

%% Pathfinder Algorithm
if pathfinding_module == 1
    pause(2)
    path_tle_list = cell(1,num_satellites);

    for i=1:num_satellites
        satellite_string = strcat(OrbitData.ID{i},OrbitData.designation{i});
        path_tle_list{i} = satellite_string;
    end

    [indx,tf] = listdlg('ListString',path_tle_list,'Name','Pathfinder. Satellite sender','PromptString','Select sender',...
                        'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');

    if tf == 0
        disp('User selected Quit');
    else
        start_sat = indx;

        [indx,~] = listdlg('ListString',path_tle_list,'Name','Pathfinder. Satellite receiver','PromptString','Select receiver',...
                            'SelectionMode','single','ListSize',[500,300],'OKString','Next','CancelString','Quit');

        end_sat = indx;

        prompt = {'Transfer duration [s]:'};
        dlgtitle = 'Pathfinder transfer time';
        dims = [1 70];
        pathfinder_answer = inputdlg(prompt,dlgtitle,dims);
        transfer_time = str2double(pathfinder_answer{1});

        fid_log = fopen(fullfile([pwd, '/logs'], full_name_log), 'a'); % Setting log file to append mode

        if fid_log == -1
          error('Cannot open log file.');
        end

        pathfinder_selection = sprintf('Sender satellite selected: %s - Receiver satellite selected: %s - Transfer duration [s]: %s',strcat(OrbitData.ID{start_sat},OrbitData.designation{start_sat}),...
                                        strcat(OrbitData.ID{end_sat},OrbitData.designation{end_sat}),pathfinder_answer{1});

        fprintf('%s\n',pathfinder_selection); % Command window print

        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), pathfinder_selection); % Log print

        % Windows per pair able to transfer the required data
        for sat1=1:num_satellites-1

            for sat2=sat1+1:num_satellites
                i=sat1;
                j=sat2;
                for x=1:2
                    y = 0;
                    for num_windows=1:max_windows
                        if WindowsData.time(i,j,num_windows) >= transfer_time && WindowsData.start(i,j,num_windows) > 0
                            y = y + 1;
                            WindowsDataFirst.start(i,j,y) = WindowsData.start(i,j,num_windows);
                            WindowsDataFirst.end(i,j,y) = WindowsData.end(i,j,num_windows);
                            WindowsDataFirst.time(i,j,y) = WindowsData.time(i,j,num_windows);
                        end
                    end

                    i=sat2;
                    j=sat1;

                end

            end

        end

        % Path Solution

        PathSolution1 = struct('sat_start', zeros(1, 1), 'sat_end', zeros(1, 1), 'start', zeros(1, 1), 'end', zeros(1, 1), 'total_time', zeros(1, 1));
        PathSolution2 = struct('sat_start', zeros(num_satellites-2, 2), 'sat_end', zeros(num_satellites-2, 2), 'start', zeros(num_satellites-2, 2), 'end', zeros(num_satellites-2, 2), 'total_time', zeros(num_satellites-2, 2));
        PathSolution3 = struct('sat_start', zeros((num_satellites-2)*((num_satellites-2)-1), 3), 'sat_end', zeros((num_satellites-2)*((num_satellites-2)-1), 3), 'start', zeros((num_satellites-2)*((num_satellites-2)-1), 3), 'end', zeros((num_satellites-2)*((num_satellites-2)-1), 3), 'total_time', zeros((num_satellites-2)*((num_satellites-2)-1), 3));

        % One Jump Path
        PathSolution1.sat_start(1,1) = start_sat;
        PathSolution1.sat_end(1,1) = end_sat;
        PathSolution1.start(1,1) = WindowsDataFirst.start(start_sat,end_sat,1);
        PathSolution1.end(1,1) = WindowsDataFirst.start(start_sat,end_sat,1) + transfer_time;
        PathSolution1.total_time(1,1) = PathSolution1.end(1,1) - start_time_unix;

        % Two Jumps Path
        if num_satellites > 2
            index_count = 0;
            for x=1:num_satellites
                y = x;
                while y == end_sat || y == start_sat
                    y = y+1;
                end
                if y > num_satellites
                else
                    index_count = index_count + 1;
                    PathSolution2.sat_start(index_count,1) = start_sat;
                    PathSolution2.sat_end(index_count,1) = y;
                    PathSolution2.start(index_count,1) = WindowsDataFirst.start(start_sat,y,1);
                    PathSolution2.end(index_count,1) = WindowsDataFirst.start(start_sat,y,1) + transfer_time;
                    PathSolution2.total_time(index_count,1) = PathSolution2.end(index_count,1) - start_time_unix;

                    num_windows = 1;
                    k = num_windows;
                    while num_windows <= max_windows && WindowsDataFirst.end(y,end_sat,num_windows)-transfer_time < PathSolution2.end(index_count,1)
                        num_windows = num_windows + 1;
                        k = num_windows;
                    end
                    if k > max_windows
                    else
                        PathSolution2.sat_start(index_count,2) = y;
                        PathSolution2.sat_end(index_count,2) = end_sat;
                        if PathSolution2.end(index_count,1) < WindowsDataFirst.start(y,end_sat,k)
                            PathSolution2.start(index_count,2) = WindowsDataFirst.start(y,end_sat,k);
                        else
                            PathSolution2.start(index_count,2) = PathSolution2.end(index_count,1);
                        end
                        PathSolution2.end(index_count,2) = PathSolution2.start(index_count,2) + transfer_time;
                        PathSolution2.total_time(index_count,2) = PathSolution2.end(index_count,2) - start_time_unix;
                    end
                end
            end
        end

        % Three Jumps Path
        if num_satellites > 3
            index_count = 0;
            for x=1:num_satellites
                y = x;
                while y == end_sat || y == start_sat
                    y = y+1;
                end
                if y > num_satellites
                else
                    for z=1:num_satellites
                        q = z;
                        while q == end_sat || q == start_sat || q == y
                            q = q+1;
                        end
                        if q > num_satellites
                        else
                            index_count = index_count + 1;
                            PathSolution3.sat_start(index_count,1) = start_sat;
                            PathSolution3.sat_end(index_count,1) = y;
                            PathSolution3.start(index_count,1) = WindowsDataFirst.start(start_sat,y,1);
                            PathSolution3.end(index_count,1) = WindowsDataFirst.start(start_sat,y,1) + transfer_time;
                            PathSolution3.total_time(index_count,1) = PathSolution3.end(index_count,1) - start_time_unix;

                            num_windows=1;
                            k = num_windows;
                            while num_windows <= max_windows && WindowsDataFirst.end(y,q,num_windows)-transfer_time < PathSolution3.end(index_count,1)
                                num_windows = num_windows + 1;
                                k = num_windows;
                            end
                            if k > max_windows
                            else                        
                                PathSolution3.sat_start(index_count,2) = y;
                                PathSolution3.sat_end(index_count,2) = q;
                                if PathSolution3.end(index_count,1) < WindowsDataFirst.start(y,q,k)
                                    PathSolution3.start(index_count,2) = WindowsDataFirst.start(y,q,k);
                                else
                                    PathSolution3.start(index_count,2) = PathSolution3.end(index_count,1);
                                end
                                PathSolution3.end(index_count,2) = PathSolution3.start(index_count,2) + transfer_time;
                                PathSolution3.total_time(index_count,2) = PathSolution3.end(index_count,2) - start_time_unix;
                            end

                            num_windows=1;
                            m = num_windows;
                            while num_windows <= max_windows && WindowsDataFirst.end(q,end_sat,num_windows)-transfer_time < PathSolution3.end(index_count,2)
                                num_windows = num_windows + 1;
                                m = num_windows;
                            end
                            if m > max_windows
                            else
                                PathSolution3.sat_start(index_count,3) = q;
                                PathSolution3.sat_end(index_count,3) = end_sat;
                                if PathSolution3.end(index_count,2) < WindowsDataFirst.start(q,end_sat,m)
                                    PathSolution3.start(index_count,3) = WindowsDataFirst.start(q,end_sat,m);
                                else
                                    PathSolution3.start(index_count,3) = PathSolution3.end(index_count,2);
                                end                            
                                PathSolution3.end(index_count,3) = PathSolution3.start(index_count,3) + transfer_time;
                                PathSolution3.total_time(index_count,3) = PathSolution3.end(index_count,3) - start_time_unix;
                            end
                        end
                    end
                end
            end
        end

        % Quickest Path with any number of jumps
        % Row k contains the earliest arrival time to each satellite with a maximum of k-1 jumps
        arrival = inf(num_satellites, num_satellites);
        previous_sat = zeros(num_satellites, num_satellites);
        jump_start = zeros(num_satellites, num_satellites);
        arrival(1,start_sat) = start_time_unix;

        for k=2:num_satellites
            arrival(k,:) = arrival(k-1,:);
            for sat1=1:num_satellites
                if isinf(arrival(k-1,sat1))
                    continue
                end
                for sat2=1:num_satellites
                    % First window with enough time left to transfer the data
                    possible_start = max(WindowsDataFirst.start(sat1,sat2,:), arrival(k-1,sat1));
                    window = find(WindowsDataFirst.end(sat1,sat2,:) - possible_start >= transfer_time, 1);
                    if ~isempty(window) && possible_start(window) + transfer_time < arrival(k,sat2)
                        arrival(k,sat2) = possible_start(window) + transfer_time;
                        previous_sat(k,sat2) = sat1;
                        jump_start(k,sat2) = possible_start(window);
                    end
                end
            end
            if isequal(arrival(k,:), arrival(k-1,:))
                break % More jumps do not improve any arrival time
            end
        end

        % Going back from the receiver to the sender. Between equally quick paths, the one with fewer jumps is chosen
        QuickestPath = struct('sat_start', [], 'sat_end', [], 'start', [], 'end', [], 'total_time', []);
        [quickest_arrival, k] = min(arrival(:,end_sat));
        if ~isinf(quickest_arrival)
            sat2 = end_sat;
            while sat2 ~= start_sat
                while previous_sat(k,sat2) == 0
                    k = k-1;
                end
                QuickestPath.sat_start = [previous_sat(k,sat2), QuickestPath.sat_start];
                QuickestPath.sat_end = [sat2, QuickestPath.sat_end];
                QuickestPath.start = [jump_start(k,sat2), QuickestPath.start];
                QuickestPath.end = [arrival(k,sat2), QuickestPath.end];
                sat2 = previous_sat(k,sat2);
                k = k-1;
            end
            QuickestPath.total_time = QuickestPath.end - start_time_unix;
        end

        % Best one jump path
        satellite1_name = strcat(OrbitData.ID{PathSolution1.sat_start},OrbitData.designation{PathSolution1.sat_start});
        satellite2_name = strcat(OrbitData.ID{PathSolution1.sat_end},OrbitData.designation{PathSolution1.sat_end});
        fprintf(sprintf('One-jump path from %s to %s is:\n',satellite1_name,satellite2_name)); % Command window print
        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), sprintf('One-jump path from %s to %s is:',satellite1_name,satellite2_name)); % Log print
        date1 = datestr(datetime(PathSolution1.start,'ConvertFrom','posixtime'));
        date2 = datestr(datetime(PathSolution1.end,'ConvertFrom','posixtime'));

        if PathSolution1.total_time <= 0
            disp('Path is not possible') % Command window print
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Path is not possible'); % Log print
        else
            fprintf(sprintf('Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite1_name,...
                        satellite2_name, date1, date2, num2str(PathSolution1.total_time))); % Command window print
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),...
                    sprintf('Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',... 
                    satellite1_name, satellite2_name, date1, date2, num2str(PathSolution1.total_time))); % Log print
        end

        % Best two-jumps path
        if num_satellites > 2
            quick_path2 = start_time_unix;
            for i=1:size(PathSolution2.total_time,1)
                if PathSolution2.total_time(i,1) > 0
                    if PathSolution2.total_time(i,2) > 0
                        if PathSolution2.total_time(i,2) < quick_path2
                            quick_path2 = PathSolution2.total_time(i,2);
                            quick_path2_id = i;
                        end
                    end
                end
            end

            satellite_start_name = strcat(OrbitData.ID{start_sat},OrbitData.designation{start_sat});
            satellite_end_name = strcat(OrbitData.ID{end_sat},OrbitData.designation{end_sat});
            fprintf(sprintf('Quickest two-jump path from %s to %s is:\n',satellite_start_name,satellite_end_name)); % Command window print
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), sprintf('Quickest two-jump path from %s to %s is:',satellite_start_name,satellite_end_name)); % Log print

            if quick_path2 == start_time_unix
                disp('Path is not possible') % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Path is not possible'); % Log print
            else
                satellite1_name = strcat(OrbitData.ID{PathSolution2.sat_start(quick_path2_id,1)},OrbitData.designation{PathSolution2.sat_start(quick_path2_id,1)});
                satellite2_name = strcat(OrbitData.ID{PathSolution2.sat_end(quick_path2_id,1)},OrbitData.designation{PathSolution2.sat_end(quick_path2_id,1)});
                satellite3_name = strcat(OrbitData.ID{PathSolution2.sat_start(quick_path2_id,2)},OrbitData.designation{PathSolution2.sat_start(quick_path2_id,2)});
                satellite4_name = strcat(OrbitData.ID{PathSolution2.sat_end(quick_path2_id,2)},OrbitData.designation{PathSolution2.sat_end(quick_path2_id,2)});
                date1 = datestr(datetime(PathSolution2.start(quick_path2_id,1),'ConvertFrom','posixtime'));
                date2 = datestr(datetime(PathSolution2.end(quick_path2_id,1),'ConvertFrom','posixtime'));
                date3 = datestr(datetime(PathSolution2.start(quick_path2_id,2),'ConvertFrom','posixtime'));
                date4 = datestr(datetime(PathSolution2.end(quick_path2_id,2),'ConvertFrom','posixtime'));

                fprintf(sprintf('First Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite1_name,...
                                satellite2_name, date1, date2, num2str(PathSolution2.total_time(quick_path2_id,1)))); % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),... 
                            sprintf('First Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',... 
                            satellite1_name, satellite2_name, date1, date2, num2str(PathSolution2.total_time(quick_path2_id,1)))); % Log print
                fprintf(sprintf('Second Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite3_name,...
                                satellite4_name, date3, date4, num2str(PathSolution2.total_time(quick_path2_id,2)))); % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),...
                            sprintf('Second Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',... 
                            satellite3_name, satellite4_name, date3, date4, num2str(PathSolution2.total_time(quick_path2_id,2)))); % Log print
            end
        end

        % Best three-jumps path

        if num_satellites > 3
            quick_path3 = start_time_unix;
            for i=1:size(PathSolution3.total_time,1)
                if PathSolution3.total_time(i,1) > 0
                    if PathSolution3.total_time(i,2) > 0
                        if PathSolution3.total_time(i,3) > 0
                            if PathSolution3.total_time(i,3) < quick_path3
                                quick_path3 = PathSolution3.total_time(i,3);
                                quick_path3_id = i;
                            end
                        end
                    end
                end
            end

            satellite_start_name = strcat(OrbitData.ID{start_sat},OrbitData.designation{start_sat});
            satellite_end_name = strcat(OrbitData.ID{end_sat},OrbitData.designation{end_sat});
            fprintf(sprintf('Quickest three-jump path from %s to %s is:\n',satellite_start_name,satellite_end_name)); % Command window
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), sprintf('Quickest three-jump path from %s to %s is:',satellite_start_name,satellite_end_name)); % Log print

            if quick_path3 == start_time_unix
                disp('Path is not possible') % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Path is not possible'); % Log print
            else
                satellite1_name = strcat(OrbitData.ID{PathSolution3.sat_start(quick_path3_id,1)},OrbitData.designation{PathSolution3.sat_start(quick_path3_id,1)});
                satellite2_name = strcat(OrbitData.ID{PathSolution3.sat_end(quick_path3_id,1)},OrbitData.designation{PathSolution3.sat_end(quick_path3_id,1)});
                satellite3_name = strcat(OrbitData.ID{PathSolution3.sat_start(quick_path3_id,2)},OrbitData.designation{PathSolution3.sat_start(quick_path3_id,2)});
                satellite4_name = strcat(OrbitData.ID{PathSolution3.sat_end(quick_path3_id,2)},OrbitData.designation{PathSolution3.sat_end(quick_path3_id,2)});
                satellite5_name = strcat(OrbitData.ID{PathSolution3.sat_start(quick_path3_id,3)},OrbitData.designation{PathSolution3.sat_start(quick_path3_id,3)});
                satellite6_name = strcat(OrbitData.ID{PathSolution3.sat_end(quick_path3_id,3)},OrbitData.designation{PathSolution3.sat_end(quick_path3_id,3)});
                date1 = datestr(datetime(PathSolution3.start(quick_path3_id,1),'ConvertFrom','posixtime'));
                date2 = datestr(datetime(PathSolution3.end(quick_path3_id,1),'ConvertFrom','posixtime'));
                date3 = datestr(datetime(PathSolution3.start(quick_path3_id,2),'ConvertFrom','posixtime'));
                date4 = datestr(datetime(PathSolution3.end(quick_path3_id,2),'ConvertFrom','posixtime'));
                date5 = datestr(datetime(PathSolution3.start(quick_path3_id,3),'ConvertFrom','posixtime'));
                date6 = datestr(datetime(PathSolution3.end(quick_path3_id,3),'ConvertFrom','posixtime'));

                fprintf(sprintf('First Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite1_name,...
                                satellite2_name, date1, date2, num2str(PathSolution3.total_time(quick_path3_id,1)))); % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),...
                            sprintf('First Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',...
                            satellite1_name, satellite2_name, date1, date2, num2str(PathSolution3.total_time(quick_path3_id,1)))); % Log print
                fprintf(sprintf('Second Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite3_name,...
                                satellite4_name, date3, date4, num2str(PathSolution3.total_time(quick_path3_id,2)))); % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),...
                            sprintf('Second Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',...
                            satellite3_name, satellite4_name, date3, date4, num2str(PathSolution3.total_time(quick_path3_id,2)))); % Log print
                fprintf(sprintf('Third Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s\n', satellite5_name,...
                                satellite6_name, date5, date6, num2str(PathSolution3.total_time(quick_path3_id,3)))); % Command window print
                fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')),...
                            sprintf('Third Jump. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',...
                            satellite5_name, satellite6_name, date5, date6, num2str(PathSolution3.total_time(quick_path3_id,3)))); % Log print                          
            end
        end

        % Quickest path with any number of jumps
        path_result = sprintf('Quickest path from %s to %s with any number of jumps is:', path_tle_list{start_sat}, path_tle_list{end_sat});
        fprintf('%s\n', path_result); % Command window print
        fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), path_result); % Log print

        if isempty(QuickestPath.sat_start)
            disp('Path is not possible') % Command window print
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'Path is not possible'); % Log print
        end
        for i=1:length(QuickestPath.sat_start)
            path_result = sprintf('Jump %d. Sender Satellite: %s - Receiver Satellite: %s - Start date time %s - End date time: %s - Total time since Simulation start: %s',...
                                i, path_tle_list{QuickestPath.sat_start(i)}, path_tle_list{QuickestPath.sat_end(i)},...
                                datestr(datetime(QuickestPath.start(i),'ConvertFrom','posixtime')), datestr(datetime(QuickestPath.end(i),'ConvertFrom','posixtime')),...
                                num2str(QuickestPath.total_time(i)));
            fprintf('%s\n', path_result); % Command window print
            fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), path_result); % Log print
        end
        fclose(fid_log); % Closing log file   
    end
end
%% The End

disp('InterLink ended successfully') % Command window print

fid_log = fopen(fullfile([pwd, '/logs'], full_name_log), 'a'); % Setting log file to append mode

if fid_log == -1
  error('Cannot open log file.');
end

fprintf(fid_log, '%s: %s\n', datestr(datetime('now', 'TimeZone', 'UTC')), 'InterLink ended successfully');
fclose(fid_log); % Closing log file
