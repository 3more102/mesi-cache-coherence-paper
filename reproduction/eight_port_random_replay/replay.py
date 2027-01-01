#!/usr/bin/env python3
"""Replay the parent-qualified native generic gate netlist with its hash bound to the exact candidate."""
from pathlib import Path
import argparse,csv,hashlib,os,json,subprocess,concurrent.futures
ROOT=Path(__file__).resolve().parent.parent
BASE=ROOT/'eight_port_synthesis'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def check(args,cwd,log,timeout):
    try:
        proc=subprocess.run(args,cwd=cwd,capture_output=True,text=True,timeout=timeout)
    except subprocess.TimeoutExpired as e:
        log.write_text('TIMEOUT\n'+(e.stdout or b'').decode(errors='replace')+(e.stderr or b'').decode(errors='replace'))
        raise RuntimeError('TIMEOUT') from e
    log.write_text(proc.stdout+proc.stderr)
    if proc.returncode:raise RuntimeError(f'{log.name}: native process exited {proc.returncode}')
    return proc.stdout
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--gates',type=Path,required=True,help='existing parent directed synthesis output directory')
    p.add_argument('--out',type=Path,required=True,help='new directory for replay logs')
    p.add_argument('--latencies',type=int,choices=(1,3),nargs='+',default=[1,3])
    p.add_argument('--jobs',type=int,choices=(1,2),default=1)
    p.add_argument('--timeout',type=int,default=600)
    a=p.parse_args();out=a.out.resolve();gates=a.gates.resolve()
    if a.timeout<=0:p.error('timeout must be positive')
    rows={r['case']:r for r in csv.DictReader((BASE/'resources.csv').open())}
    jobs=sorted(set(a.latencies))
    for l in jobs:
        name=f'p8-w2-l{l}';gate=gates/name/'gate.v'
        if sha(gate)!=rows[name]['netlist_sha256']:raise RuntimeError(f'{name}: exact parent gate hash mismatch')
    out.mkdir(parents=True,exist_ok=False)
    def run(l):
        name=f'p8-w2-l{l}';d=out/name;d.mkdir()
        gate=gates/name/'gate.v'
        (d/'gate.v').write_bytes(gate.read_bytes())
        if sha(d/'gate.v')!=rows[name]['netlist_sha256']:raise RuntimeError(f'{name}: gate changed while copying')
        (d/'reference.sv').write_bytes((ROOT/'rtl/mesi_multi.sv').read_bytes())
        (d/'tb_gate8.sv').write_bytes((BASE/'tb_gate8.sv').read_bytes())
        check([os.getenv('IVERILOG','iverilog'),'-g2012','-s','tb_gate8','-Ptb_gate8.LINE_WORDS=2',f'-Ptb_gate8.BUS_CYCLES={l}','-o','random.sim','reference.sv','gate.v','tb_gate8.sv'],d,d/'compile.log',a.timeout)
        log=check([os.getenv('VVP','vvp'),'random.sim'],d,d/'random.log',a.timeout)
        result=[x for x in log.splitlines() if x.startswith('PASS ')]
        if len(result)!=1:raise RuntimeError(f'{name}: no unique PASS line')
        data=dict(x.split('=',1) for x in result[0].split()[1:])
        assert (data['ports'],data['words'],data['latency'],data['seed'],data['cycles'],data['read_mask'],data['write_mask'])==('8','2',str(l),'1','1120','ff','ff')
        assert int(data['grants'])==int(data['completions'])+int(data['reset_cancels'])
        return {'case':name,'netlist_sha256':sha(d/'gate.v'),'rtl_sha256':sha(d/'reference.sv'),'bench_sha256':sha(d/'tb_gate8.sv'),'native_pass':result[0]}
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:results=list(ex.map(run,jobs))
    (out/'receipts.json').write_text(json.dumps(results,indent=2)+'\n')
    (out/'random.txt').write_text(''.join(r['native_pass']+'\n' for r in results))
if __name__=='__main__':main()
