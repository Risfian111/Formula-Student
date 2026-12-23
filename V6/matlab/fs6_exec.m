function out=fs6_exec(action,varargin)
% Local process, tokenised arguments. No shell when starting the actual worker.
switch action
    case 'python'
        assert(usejava('jvm'),'V6 requires MATLAB with the JVM enabled.');
        if ispc,commands={'py -3','python','python3'};else,commands={'python3','python'};end
        exe=getenv('FS6_PYTHON');
        if isempty(exe),exe=getenv('FS5_PYTHON');end
        if ~isempty(exe)
            assert(isfile(exe),'FS6_PYTHON must name a Python executable.');
            [s,ver]=system(['"' exe '" -B -c "import sys; print(int(sys.version_info>=(3,10)))"']);
            assert(s==0 && strcmp(strtrim(ver),'1'),'FS6:PythonVersion','FS6_PYTHON must point to Python 3.10 or newer.');
            out=exe;return
        end
        for i=1:numel(commands)
            [status,name]=system([commands{i} ' -B -c "import sys; assert sys.version_info>=(3,10); print(sys.executable)"']);
            if status==0 && isfile(strtrim(name)),out=strtrim(name);return;end
        end
        error('FS6:Python','Python 3.10+ not found. Set FS6_PYTHON to python.exe or try START_V6(''WEB'').');
    case {'spawn','run'}
        args=varargin{1};folder=varargin{2};logfile=varargin{3};
        tokens=java.util.ArrayList();
        for k=1:numel(args),tokens.add(java.lang.String(char(args{k})));end
        builder=java.lang.ProcessBuilder(tokens);
        builder.directory(java.io.File(folder));
        environment=builder.environment();
        environment.put(java.lang.String('PYTHONUTF8'),java.lang.String('1'));
        environment.put(java.lang.String('PYTHONOPTIMIZE'),java.lang.String('0'));
        builder.redirectError(java.io.File(logfile));
        if strcmp(action,'run')
            builder.redirectOutput(java.io.File([logfile '.out']));
            task=builder.start();
            cleaner=onCleanup(@()kill(task)); %#ok<NASGU>
            while task.isAlive(),pause(.10);end
            out=task.exitValue();
            if out~=0
                err=fileread(logfile);
                error('FS6:Run','Worker failed. See %s\n%s',logfile,err);
            end
        else
            out.proc=builder.start();
            out.in=java.io.BufferedInputStream(out.proc.getInputStream());
            out.canBatch=any(strcmp(methods(out.in),'readNBytes'));
            out.tx=java.io.PrintWriter(java.io.OutputStreamWriter(out.proc.getOutputStream(),'UTF-8'),true);
            out.log=logfile;
        end
    case 'receive'
        conn=varargin{1};line='';timerStart=tic;
        while true
            n=double(conn.in.available());
            if n==0
                if ~conn.proc.isAlive()
                    error('FS6:Pipe','Worker disconnected. See %s\n%s',conn.log,fileread(conn.log));
                end
                if toc(timerStart)>90,error('FS6:Timeout','No worker response within 90 seconds. See %s.',conn.log);end
                java.lang.Thread.sleep(1);continue
            end
            if conn.canBatch
                raw=conn.in.readNBytes(int32(min(n,65536)));
                line=[line char(raw(:).')]; %#ok<AGROW>
            else
                line(end+1)=char(conn.in.read()); %#ok<AGROW>
            end
            cut=find(line==char(10),1);
            % One request has exactly one reply. CLOSED can follow its terminal reply.
            if ~isempty(cut),out=strtrim(line(1:cut-1));return;end
            assert(numel(line)<131072,'Unexpected worker packet length.');
        end
    case 'end'
        conn=varargin{1};
        if conn.proc.isAlive()
            conn.tx.println(java.lang.String('END'));
            t=tic;while conn.proc.isAlive() && toc(t)<45,pause(.02);end
        end
        kill(conn.proc);
        conn.in.close();conn.tx.close();
        out=[];
    otherwise,error('Unknown process action.');
end
end
function kill(p)
if p.isAlive(),p.destroyForcibly();end
end
