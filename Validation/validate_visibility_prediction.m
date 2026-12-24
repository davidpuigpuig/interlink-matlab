% Validation of the predicted visibility windows between TRMM and Terra
% Predicts one day of windows from TLEs that are 1, 3 and 7 days old, and compares
% them with the windows given by the TLEs closest in time to each step.
% Writes visibility_results.csv. Run it from the Validation folder.

addpath(fullfile(pwd, '..', 'SGP4'));

S = 6.378e3 + 20;                       % Earth radius plus extra radius [km], as in Interlink_Code.m
ages = [1 3 7];                         % TLE age at the start of the predicted day [days]
days_jd = 2453015.5 + (20:30:350);      % First day of each test (2004) [JD]
time_step = 1/1440;                     % [days]

data = dlmread('visibility_tles.csv', ',', 1, 0);
sats = [1 3];
fid = fopen('visibility_results.csv', 'w');
fprintf(fid, 'day_jd,age_d,agreement_pct,ref_windows,pred_windows,matched_edges,median_edge_error_s\n');

for day=days_jd
    time = day:time_step:day+1;
    ref = zeros(numel(time), 3, 2);
    for s=1:2
        tle = data(data(:,1)==sats(s), :);
        for k=1:numel(time)
            [~, row] = min(abs(tle(:,2)-time(k)));
            ref(k,:,s) = position_from_row(tle(row,:), time(k));
        end
    end
    Rv_ref = segment_margin(ref, S);

    for age=ages
        pred = zeros(numel(time), 3, 2);
        for s=1:2
            tle = data(data(:,1)==sats(s), :);
            row = find(tle(:,2) <= day-age, 1, 'last');
            for k=1:numel(time)
                pred(k,:,s) = position_from_row(tle(row,:), time(k));
            end
        end
        Rv_pred = segment_margin(pred, S);

        edges_ref = crossings(time, Rv_ref);
        edges_pred = crossings(time, Rv_pred);
        errors = [];
        for k=1:size(edges_ref,1)
            same = edges_pred(edges_pred(:,2)==edges_ref(k,2), 1);
            gap = min(abs(same-edges_ref(k,1)))*86400;
            if ~isempty(gap) && gap < 600   % edges further apart than 10 min belong to different windows
                errors(end+1) = gap; %#ok<SAGROW>
            end
        end
        fprintf(fid, '%.1f,%d,%.3f,%d,%d,%d,%.2f\n', day, age, 100*mean((Rv_ref>0)==(Rv_pred>0)), ...
                sum(edges_ref(:,2)==1), sum(edges_pred(:,2)==1), numel(errors), median(errors));
    end
end
fclose(fid);
disp(fileread('visibility_results.csv'));

function r = position_from_row(row, time)
    TLE.i = row(3); TLE.RAAN = row(4); TLE.e = row(5); TLE.omega = row(6);
    TLE.M = row(7); TLE.n = row(8); TLE.Bstar = row(9);
    r = sgp4((time-row(2))*1440, TLE, 1)';
end

function Rv = segment_margin(r, S)
    r1 = r(:,:,1);
    r12 = r(:,:,2) - r1;
    k = min(1, max(0, -sum(r1.*r12,2)./sum(r12.^2,2)));
    Rv = sqrt(sum((r1 + k.*r12).^2, 2)) - S;
end

function edges = crossings(time, Rv)
    % Times where the margin changes sign, and direction (1 rise, -1 set)
    k = find((Rv(1:end-1)>0) ~= (Rv(2:end)>0));
    t = time(k)' - Rv(k).*(time(k+1)-time(k))'./(Rv(k+1)-Rv(k));
    edges = [t, 2*(Rv(k+1)>0)-1];
end
