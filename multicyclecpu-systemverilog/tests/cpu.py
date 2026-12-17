"""Compare both CPU implementations at every clock/reset transition."""
from check import build, root, run, source, leaves, ports
import re

dp='multi_cycle_datapath'
ctrl='multi_cycle_controller'
cpu='multi_cycle_riscv'
rtl=leaves+[ctrl,dp,cpu]
main='multi_cycle_riscv_tb'
halt='halt_tb'
signals=['result']+['datapath.'+n for n,_,_ in ports(dp)]
signals+=['datapath.'+n for n in
          'pc pc_old instruction imm_ext rs1_data rs2_data read_data rs1_reg rs2_reg alu_reg alu_result src_a src_b address result_mux_o data_reg dp_alu.negative_flag dp_alu.borrow_flag'.split()]
extra=['control_unit.observed','datapath.dp_regfile.observed','datapath.dp_memory.observed']

def observed(name,text):
    # VCD omits VHDL arrays and enums. Add passive, single-driver views in build/ only.
    if name==ctrl:
        declaration='signal observed: std_logic_vector(3 downto 0);'
        body="observed <= std_logic_vector(to_unsigned(state_type'pos(current_state),4));"
    elif name in ('combined_mem','register_file'):
        array,count,width=('RAM',1024,8) if name=='combined_mem' else ('reg_file',32,32)
        declaration=f'signal observed: std_logic_vector({count*width-1} downto 0);'
        body=f'''view_array: for i in 0 to {count-1} generate
            observed((i+1)*{width}-1 downto i*{width}) <= {array}(i);
        end generate;'''
    else:
        return text
    before,after=text.split('\nBEGIN\n',1)
    return before+'\n'+declaration+'\nBEGIN\n'+body+'\n'+after

def vhdl(folder,bench,p,probe,late):
    folder.mkdir(parents=True,exist_ok=True)
    files=[]
    for m in rtl+[bench]:
        f=source(m)
        if probe:
            text=observed(m,f.read_text(encoding='latin1'))
            if m==dp:
                assert 'PROGRAM_SELECT => 4' in text
                text=text.replace('PROGRAM_SELECT => 4',f'PROGRAM_SELECT => {p}')
            if late and m==halt:
                text,n=re.subn('WAIT FOR 30 ns','WAIT FOR 300 ns',text,flags=re.I)
                assert n==1
            f=folder/f.name
            f.write_text(text,encoding='latin1')
        files.append(f)
    run(folder,'ghdl','-a','--std=08',*files)
    run(folder,'ghdl','-r','--std=08',bench,'--stop-time=406ns','--vcd=cpu.vcd','--assert-level=error')
    names=signals+(extra if probe else [])
    paths=[bench+'.clock',bench+'.reset']+[bench+'.dut.'+s for s in names]
    ids,scope,values,events={},[],{},{}
    for line in (folder/'cpu.vcd').read_text().splitlines():
        if line.startswith('$scope '):
            scope.append(line.split()[2])
        elif line.startswith('$upscope'):
            scope.pop()
        elif line.startswith('$var '):
            _,_,_,key,n,*_=line.split()
            ids['.'.join(scope+[n.split('[')[0]])]=key
        elif line.startswith('#'):
            t=int(line[1:])//1000000  # GHDL default fs to ns
        elif line and not line.startswith('$') and line[0] in 'b01xXzZuU':
            val,key=line[1:].split() if line.startswith('b') else (line[0],line[1:])
            values[key]=val.lower().replace('u','x')
            events[t]=values.copy()
    result={}
    last=None
    for t,s in events.items():
        data=[s[ids[path]] for path in paths]
        if data[:2]!=last:
            result[t]=data
            last=data[:2]
    assert len(result)>200
    return result

def simulate(bench,p,late=False):
    folder=build/(bench+str(p)+('_late' if late else ''))
    trace=vhdl(folder,bench,p,True,late)
    if p==4 and not late:
        original=vhdl(folder/'original',bench,p,False,False)
        assert original=={t:data[:-3] for t,data in trace.items()}
    sv=[]
    for m in rtl:
        f=root/'sv'/(m+'.sv')
        if m==dp and p!=4:
            text=f.read_text().replace('.program_select(4)',f'.program_select({p})')
            f=folder/f.name
            f.write_text(text)
        sv.append(f)
    # Replay the actual VHDL bench drive times, sampling after delta cycles settle.
    fields=['dut.'+s for s in signals]+['dut.control_unit.current_state','regs','ram']
    with (folder/'stim.txt').open('w') as stim:
        prev=0
        for t,(clk,rst,*_) in trace.items():
            print((t-prev)*1000-(1 if t else 0),clk,rst,file=stim)
            prev=t
    (folder/'tb.sv').write_text(f"""
`timescale 1ps/1ps
module tb;
    logic clock,reset,c,r;
    wire [31:0] result;
    multi_cycle_riscv dut(.clock(clock),.reset(reset),.result(result));
    wire [1023:0] regs;
    wire [8191:0] ram;
    for (genvar i=0;i<32;i++) assign regs[i*32+:32]=dut.datapath.dp_regfile.reg_file[i];
    for (genvar j=0;j<1024;j++) assign ram[j*8+:8]=dut.datapath.dp_memory.RAM[j];
    integer fd,out,delay_ps;
    initial begin
        fd=$fopen("stim.txt","r");
        out=$fopen("sv.txt","w");
        while ($fscanf(fd,"%d %b %b",delay_ps,c,r)==3) begin
            #(delay_ps);
            clock=c; reset=r;
            #1;
            $fdisplay(out,"{' '.join(['%b']*len(fields))}",{','.join(fields)});
        end
        $fclose(out);
    end
endmodule
""")
    run(folder,'iverilog','-g2012','-s','tb','-o','sim',*sv,'tb.sv')
    run(folder,'vvp','sim')
    lines=(folder/'sv.txt').read_text().splitlines()
    halts=[]
    previous=None
    for (t,(clk,rst,*ref)),line in zip(trace.items(),lines,strict=True):
        for field,a,b in zip(fields,ref,line.split(),strict=True):
            if a!=b:
                raise ValueError(f'{bench} program {p} at {t} ns {field}: VHDL {a[-128:]} SV {b[-128:]}')
        state=int(ref[-3],2)
        if state==9 and previous!=9:
            halts.append(t)
        if previous==9 and rst=='0':
            assert state==9
        previous=state
        if late and t==301:
            assert state==0 and halts==[258]
    assert halts
    regs=int(ref[-2],2)
    ram=int(ref[-1],2)
    def reg(i):
        return (regs>>(32*i))&0xffffffff
    if not late:
        assert state==9 and reg(0)==0
        expected=[{7:4,8:-4,9:0,10:-7},{7:12,8:10,9:7},
                  {7:42,8:11,9:9,10:10},{7:10,8:4,9:10,10:42,11:11,12:12,13:13},
                  {10:8,13:3,15:5,16:1}][p]
        if bench==halt:
            # Reset at 31 ns interrupts the pending ADDI x7,x0,3.
            expected={7:0,10:8,13:0,15:8,16:1}
            assert halts==[254]
        elif p==4:
            assert halts==[258]
        for i,value in expected.items():
            assert reg(i)==value%2**32,(i,reg(i),value)
        if p==3:
            assert (ram>>(256*8))&0xffffffff==10
    print('PASS',bench,'late reset' if late else '',p,len(lines),'samples, HALT ns',halts,
          'x15',reg(15),'x16',reg(16),'RAM[256:259]',(ram>>2048)&0xffffffff,flush=True)

if __name__=='__main__':
    simulate(main,4)
    simulate(halt,4)
    for p in range(4):
        simulate(main,p)
    simulate(halt,4,True)
