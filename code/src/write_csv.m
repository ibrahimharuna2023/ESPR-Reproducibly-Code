function write_csv(fname, header, rows)
%WRITE_CSV  Write a cell array of rows to CSV (MATLAB and Octave).
fid = fopen(fname, 'w');
if fid < 0, error('write_csv:open', 'Cannot open %s', fname); end
fprintf(fid, '%s\n', strjoin(header, ','));
for i = 1:size(rows,1)
    c = rows(i,:);
    for j = 1:numel(c)
        v = c{j};
        if ischar(v), s = v;
        elseif islogical(v), s = sprintf('%d', v);
        elseif isempty(v) || (isnumeric(v) && isnan(v)), s = 'NaN';
        else, s = sprintf('%.10g', v); end
        if j < numel(c), fprintf(fid, '%s,', s); else, fprintf(fid, '%s\n', s); end
    end
end
fclose(fid);
end
