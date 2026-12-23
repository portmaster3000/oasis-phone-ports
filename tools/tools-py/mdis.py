# Minimal MIPS (R5900) lister for study: python mdis.py <state> <start hex> <end hex>. PS2STATE v10: guest address A at file offset 0x5C4+A.
import struct,sys
R='zero at v0 v1 a0 a1 a2 a3 t0 t1 t2 t3 t4 t5 t6 t7 s0 s1 s2 s3 s4 s5 s6 s7 t8 t9 k0 k1 gp sp fp ra'.split()
def d(pc,w):
    op=w>>26; rs=(w>>21)&31; rt=(w>>16)&31; rd=(w>>11)&31; sh=(w>>6)&31; fn=w&63; im=w&0xFFFF; s=im-65536 if im&0x8000 else im
    if w==0: return 'nop'
    I={8:'addi',9:'addiu',10:'slti',11:'sltiu',12:'andi',13:'ori',14:'xori',24:'daddi',25:'daddiu'}
    M={32:'lb',33:'lh',35:'lw',36:'lbu',37:'lhu',39:'lwu',40:'sb',41:'sh',43:'sw',55:'ld',63:'sd',30:'lq',31:'sq'}
    if op in I: return '%s %s,%s,%d (0x%X)'%(I[op],R[rt],R[rs],s,im)
    if op==15: return 'lui %s,0x%04X'%(R[rt],im)
    if op in M: return '%s %s,%d(%s)'%(M[op],R[rt],s,R[rs])
    if op==49: return 'lwc1 f%d,%d(%s)'%(rt,s,R[rs])
    if op==57: return 'swc1 f%d,%d(%s)'%(rt,s,R[rs])
    if op in (2,3): return '%s 0x%08X'%('j' if op==2 else 'jal',(pc&0xF0000000)|((w&0x3FFFFFF)<<2))
    if op in (4,5,20,21): return '%s %s,%s,0x%X'%({4:'beq',5:'bne',20:'beql',21:'bnel'}[op],R[rs],R[rt],pc+4+s*4)
    if op in (6,7): return '%s %s,0x%X'%('blez' if op==6 else 'bgtz',R[rs],pc+4+s*4)
    if op==1: return 'regimm%d %s,0x%X'%(rt,R[rs],pc+4+s*4)
    if op==0:
        S={33:'addu',35:'subu',36:'and',37:'or',42:'slt',43:'sltu',45:'daddu',38:'xor',39:'nor'}
        if fn in S: return '%s %s,%s,%s'%(S[fn],R[rd],R[rs],R[rt])
        if fn==8: return 'jr %s'%R[rs]
        if fn==9: return 'jalr %s'%R[rs]
        if fn in (0,2,3): return '%s %s,%s,%d'%({0:'sll',2:'srl',3:'sra'}[fn],R[rd],R[rt],sh)
        return 'special fn%d rs=%s rt=%s rd=%s'%(fn,R[rs],R[rt],R[rd])
    if op==17:
        if rs==0: return 'mfc1 %s,f%d'%(R[rt],rd)
        if rs==4: return 'mtc1 %s,f%d'%(R[rt],rd)
        if rs==8: return 'bc1%s 0x%X'%('t' if rt&1 else 'f',pc+4+s*4)
        if rs==16:
            F={0:'add.s',1:'sub.s',2:'mul.s',3:'div.s',4:'sqrt.s',5:'abs.s',6:'mov.s',7:'neg.s',24:'adda.s',26:'mula.s',28:'madd.s',36:'cvt.w.s',50:'c.eq.s',52:'c.lt.s',54:'c.le.s',40:'max.s',41:'min.s'}
            return '%s f%d,f%d,f%d'%(F.get(fn,'fpu%d'%fn),sh,rd,rt)
        if rs==20: return 'cvt.s.w f%d,f%d'%(sh,rd)
    return '.word 0x%08X'%w
if __name__=='__main__':
    a=open(sys.argv[1],'rb').read(); b=int(sys.argv[2],16); e=int(sys.argv[3],16)
    for pc in range(b,e,4):
        w=struct.unpack_from('<I',a,0x5C4+pc)[0]; print('%08X: %08X  %s'%(pc,w,d(pc,w)))
