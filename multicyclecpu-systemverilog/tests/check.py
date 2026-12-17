"""Generate paired benches from original entity declarations. Run from repository root."""
import re, subprocess, sys, random
from pathlib import Path
from itertools import product

leaves = "mux_2to1 mux_3to1 tri_state_buffer register_32 pc combined_mem alu register_file extension_unit".split()
root = Path.cwd()
sources = root.parent/'multicyclecpu'/'multicyclecpu.srcs'
build = root/'build'
def source(name):
    file = {'pc':'program_counter','combined_mem':'combined_memory'}.get(name,name)
    path, = sources.rglob(file+'.vhd*')
    return path

def ports(name):
    body = re.sub('--.*','',source(name).read_text(encoding='latin1')).lower()
    return [(n,d,int(h)-int(l)+1 if h else 1) for n,d,h,l in re.findall(
        r'(\w+)\s*:\s*(in|out)\s+std_logic(?:_vector\((\d+)\s+downto\s+(\d+)\))?',body)]

def run(folder,*args):
    subprocess.run(args,cwd=folder,check=True)

def compare(name,rows,parameter=None,deps=()):
    folder = build/name
    folder.mkdir(parents=True,exist_ok=True)
    vdecl, sdecl, inputs, outputs, names = [],[],[],[],[]
    for n,d,w in ports(name):
        names.append(n)
        (inputs if d=='in' else outputs).append((n,w))
        vt = 'std_logic' if w==1 else f'std_logic_vector({w-1} downto 0)'
        vdecl.append(f'signal {n}: {vt};')
        sdecl.append(f'{"logic" if d=="in" else "wire"} [{w-1}:0] {n};')
    vg = '' if parameter is None else f'generic map ({parameter})'
    sg = '' if parameter is None else f'#({parameter})'
    vi = ' & '.join(n for n,w in inputs)
    vo = ' & '.join(n for n,w in outputs)
    width = sum(w for n,w in inputs)
    start = width
    drives = []
    for n,w in inputs:
        end = start-w
        sl = str(end) if w==1 else f'{start-1} downto {end}'
        drives.append(f'{n} <= v({sl});')
        start = end
    (folder/'ref.vhd').write_text(f"""
library ieee; use ieee.std_logic_1164.all; use std.textio.all;
entity ref is end;
architecture sim of ref is
    {' '.join(vdecl)}
begin
    dut: entity work.{name} {vg} port map ({','.join(names)});
    process
        file stim: text open read_mode is "stim.txt";
        file trace: text open write_mode is "ref.txt";
        variable row: line;
        variable v: std_logic_vector({width-1} downto 0);
    begin
        while not endfile(stim) loop
            readline(stim,row); read(row,v);
            {' '.join(drives)}
            wait for 1 ns;
            write(row, to_string(std_logic_vector'({vo})));
            writeline(trace,row);
        end loop;
        wait;
    end process;
end;
""")
    si = ','.join(n for n,w in inputs)
    so = ','.join(n for n,w in outputs)
    (folder/'tb.sv').write_text(f"""
module tb;
    {' '.join(sdecl)}
    logic [{width-1}:0] v;
    integer stim, trace;
    {name} {sg} dut ({','.join(names)});
    initial begin
        stim=$fopen("stim.txt","r");
        trace=$fopen("sv.txt","w");
        while ($fscanf(stim,"%b",v)==1) begin
            {{{si}}}=v;
            #1;
            $fdisplay(trace,"%b",{{{so}}});
        end
        $fclose(trace);
    end
endmodule
""")
    def bits(x,w):
        return x.upper() if isinstance(x,str) else format(x & ((1<<w)-1),f'0{w}b')
    vectors = [''.join(bits(x,w) for x,(n,w) in zip(row,inputs,strict=True)) for row in rows]
    assert vectors and all(len(v)==width for v in vectors)
    (folder/'stim.txt').write_text('\n'.join(vectors)+'\n')
    modules = [*deps,name]
    run(folder,'ghdl','-a','--std=08',*map(source,modules),'ref.vhd')
    run(folder,'ghdl','-r','--std=08','ref','--assert-level=error')
    run(folder,'iverilog','-g2012','-Wall','-s','tb','-o','sim',*[root/'sv'/(m+'.sv') for m in modules],'tb.sv')
    run(folder,'vvp','sim')
    def read(file):
        return (folder/file).read_text().lower().replace('u','x').splitlines()
    ref,sv=read('ref.txt'),read('sv.txt')
    for i,(v,a,b) in enumerate(zip(vectors,ref,sv,strict=True)):
        if a!=b:
            raise ValueError(f'{name} vector {i}: {v} VHDL {a} SV {b}')
    print('PASS',name,parameter if parameter is not None else '',len(vectors))

def test(name):
    rng=random.Random(410)
    words=[0,-1,0x80000000,0x7fffffff,0x55555555,0xaaaaaaaa]
    if name=='mux_3to1':
        compare(name,[(a,b,c,s+t) for a,b,c in zip(words,words[1:]+[0],words[2:]+[0,-1]) for s,t in product('01XZ',repeat=2)])
    elif name=='tri_state_buffer':
        compare(name,product('01XZ',words+['XZ01'*8]))
    elif name in ('register_32','pc'):
        compare(name,[(clk,en,value) for en,data in product('01XZ',words)
                      for clk,value in [(0,data),(1,data),(1,~data),(0,~data)]])
    elif name=='combined_mem':
        rows=[(0,0,a,0) for a in range(1021)]
        for a in [0,1,256,1020,1025,0xfffff800]:
            rows.extend([(0,1,a,0x89abcdef),(1,1,a,0x89abcdef),(1,1,a,0),
                         (0,0,a,0),(1,0,a,0),(0,0,a%1024,0)])
        rows.extend((0,0,a,0) for a in range(1021))
        for p in [0,1,2,3,4,99]:
            compare(name,rows,p)
    elif name=='alu':
        pairs=list(product(words+[1,2,'X'*32],repeat=2))
        pairs.extend((rng.getrandbits(32),rng.getrandbits(32)) for _ in range(256))
        compare(name,[(a,b,ctrl) for a,b in pairs for ctrl in [*range(8),'0X1']])
    elif name=='register_file':
        scan=[(0,i,31-i,0,0,0) for i in range(32)]
        rows=scan.copy()
        for en,i in product([1,0],range(32)):
            data=rng.getrandbits(32)
            rows.extend([(0,i,i,i,data,en),(1,i,i,i,data,en),
                         (1,i,0,i,~data,en),(0,0,i,i,~data,en)])
        compare(name,rows+scan+[(0,'X1010','1Z000',0,0,0)])
    elif name=='extension_unit':
        data=words+[1<<i for i in range(25)]+[rng.getrandbits(25) for _ in range(128)]
        compare(name,product(data,[*range(8),'X01']))
    elif name=='multi_cycle_controller':
        rows=[]
        for op,z in product([*range(128),'XXXXXXX'],[0,1,'X']):
            fields=(op,rng.randrange(8),rng.randrange(2),z)
            rows.extend([(0,1,*fields),(0,0,*fields)])
            rows.extend((clk,0,*fields) for clk in [1,0]*7)
            rows.append((0,1,*fields))
        compare(name,rows)
    elif name=='multi_cycle_datapath':
        rows=[]
        def cycle(adr=0,pc=0,ir=0,mem=0,reg=0,en=1,res=1,imm=7,a=1,b=2,ctrl=4):
            for clk in [0,1,0]:
                rows.append((clk,adr,pc,ir,mem,reg,en,res,imm,a,b,ctrl))
        for i in range(19):
            cycle(pc=1,ir=1)
            cycle()
            cycle(reg=int(i<6),imm=2,a=2,b=1)
            cycle(en=0)
        cycle(adr=1,mem=1)
        cycle(adr=1,res=2)
        for res,imm,a,b in product(range(4),range(8),range(4),range(4)):
            cycle(res=res,imm=imm,a=a,b=b,ctrl=rng.randrange(8))
        compare(name,rows,deps=leaves)
    else:
        raise ValueError(name)

if __name__=='__main__':
    for name in sys.argv[1:]:
        test(name)
