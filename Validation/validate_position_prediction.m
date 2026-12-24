% Validation of the predicted satellite position against later TLEs
% Reads validation_pairs.csv, predicts with SGP4/sgp4.m (the propagator used by
% Interlink_Code.m) and writes the errors to validation_results.csv.
% Run it from the Validation folder.

addpath(fullfile(pwd, '..', 'SGP4'));

names = {'TRMM', 'ISS (Zarya)', 'Terra', 'LAGEOS 1', 'GPS IIA-20', 'GOES 12'};
data = dlmread('validation_pairs.csv', ',', 1, 0);
num_pairs = size(data,1);
result = zeros(num_pairs, 8); % sat, horizon [h], elapsed [h], radial, along-track, cross-track, total, library total [km]

for k=1:num_pairs
    TLE.i = data(k,5); TLE.RAAN = data(k,6); TLE.e = data(k,7); TLE.omega = data(k,8);
    TLE.M = data(k,9); TLE.n = data(k,10); TLE.Bstar = data(k,11);

    [pos, vel, prop] = sgp4(data(k,3), TLE, 1);

    ref = data(k,12:14);
    ref_vel = data(k,15:17);
    radial = ref/norm(ref);
    cross_track = cross(ref, ref_vel)/norm(cross(ref, ref_vel));
    along_track = cross(cross_track, radial);

    diff_pos = pos(:)' - ref;
    result(k,:) = [data(k,1), data(k,2), data(k,3)/60, dot(diff_pos,radial), dot(diff_pos,along_track), ...
                   dot(diff_pos,cross_track), norm(diff_pos), norm(data(k,18:20)-ref)];
end

fid = fopen('validation_results.csv', 'w');
fprintf(fid, 'sat,horizon_h,elapsed_h,radial_km,along_km,cross_km,total_km,library_total_km\n');
fprintf(fid, '%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', result');
fclose(fid);

fprintf('%-12s %9s %6s %12s %12s\n', 'Satellite', 'Horizon', 'Pairs', 'Median [km]', '90% [km]');
for s=1:numel(names)
    for h=unique(data(:,2))'
        e = sort(result(result(:,1)==s & result(:,2)==h, 7));
        if ~isempty(e)
            fprintf('%-12s %7d h %6d %12.2f %12.2f\n', names{s}, h, numel(e), median(e), e(ceil(0.9*numel(e))));
        end
    end
end
