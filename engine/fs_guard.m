function count=fs_guard(root,V)
% Compare every original lookup entry with the version-pinned extraction.
items=jsondecode(fileread(fullfile(root,'source','template_tables.json')));
P=V.Powertrain.Power; count=0;
for i=1:numel(items)
    ref=items(i).value;
    keys=strsplit(items(i).path,'.');field=P;
    for k=1:numel(keys),field=field.(keys{k});end
    x=double(field.Value);
    if isvector(ref) && isvector(x),ref=ref(:);x=x(:);end
    assert(isequal(size(x),size(ref)) && all(isfinite(x(:))) && ...
        all(abs(x(:)-ref(:))<=8*eps(max(1,abs(ref(:))))), ...
        'Original template value mismatch in %s. Check workspace and project.',items(i).path);
    count=count+numel(ref);
end
assert(numel(items)==19 && count==490,'Incomplete reference tables.');
end
