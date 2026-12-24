function fs6_json(file,data)
fid=fopen(file,'w','n','UTF-8');
assert(fid>=0,'Cannot write %s',file);
finish=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s\n',jsonencode(data,'PrettyPrint',true));
end
