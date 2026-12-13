import sys, struct

# Minimal DEX debug_info_item inspector: for each class prints its source_file, and for each method its
# parameter names and line-table / local-variable debug entries (decoded from the state machine).
data = open(sys.argv[1], 'rb').read()
def u16(o): return struct.unpack_from('<H', data, o)[0]
def u32(o): return struct.unpack_from('<I', data, o)[0]

S = u32(56); Soff = u32(60); T = u32(64); Toff = u32(68)
M = u32(88); Moff = u32(92); C = u32(96); Coff = u32(100)

def string(idx):
    if idx == 0xffffffff: return '<none>'
    o = u32(Soff + idx*4); p = o
    while data[p] & 0x80: p += 1
    p += 1; e = data.index(b'\x00', p)
    return data[p:e].decode('utf-8', 'replace')
def tdesc(idx): return string(u32(Toff + idx*4))
def mname(idx): return string(u32(Moff + idx*8 + 4))
def mclass(idx): return tdesc(u16(Moff + idx*8))
def mproto(idx): return u32(Moff + idx*8) >> 16

def uleb(p):
    r = 0; s = 0
    while True:
        b = data[p]; p += 1; r |= (b & 0x7f) << s
        if not (b & 0x80): break
        s += 7
    return r, p
def sleb(p):
    r = 0; s = 0
    while True:
        b = data[p]; p += 1; r |= (b & 0x7f) << s; s += 7
        if not (b & 0x80):
            if (b & 0x40): r |= -(1 << s)
            break
    return r, p

DBG_END_SEQUENCE = 0x00
DBG_ADVANCE_PC = 0x01
DBG_ADVANCE_LINE = 0x02
DBG_START_LOCAL = 0x03
DBG_START_LOCAL_EXTENDED = 0x04
DBG_END_LOCAL = 0x05
DBG_RESTART_LOCAL = 0x06
DBG_SET_PROLOGUE_END = 0x07
DBG_SET_EPILOGUE_BEGIN = 0x08
DBG_SET_FILE = 0x09

def read_code_off_for_method(class_data_off, want_method_idx):
    if class_data_off == 0: return None
    p = class_data_off
    sf, p = uleb(p); inf, p = uleb(p); dm, p = uleb(p); vm, p = uleb(p)
    # skip fields
    for _ in range(sf + inf):
        _, p = uleb(p); _, p = uleb(p)
    # encoded methods: direct then virtual; method_idx is diff-encoded per list
    for listcount in (dm, vm):
        idx = 0
        for _ in range(listcount):
            diff, p = uleb(p); acc, p = uleb(p); code_off, p = uleb(p)
            idx += diff
            if idx == want_method_idx:
                return code_off
    return None

def parse_debug(off):
    # returns (line_start, param_names, events[list of (addr, line, text)])
    p = off
    line_start, p = uleb(p)
    nparams, p = uleb(p)
    params = []
    for _ in range(nparams):
        s, p = uleb(p); params.append(string(s - 1) if s else '')
    addr = 0; line = line_start
    events = []
    while True:
        op, p = uleb(p)
        if op == DBG_END_SEQUENCE: break
        elif op == DBG_ADVANCE_PC:
            d, p = uleb(p); addr += d
        elif op == DBG_ADVANCE_LINE:
            d, p = sleb(p); line += d
        elif op == DBG_START_LOCAL:
            reg, p = uleb(p); nm, p = uleb(p); ty, p = uleb(p)
            events.append((addr, line, 'START %s reg%d %s' % (string(nm-1) if nm else '?', reg, tdesc(ty-1) if ty else '?')))
        elif op == DBG_START_LOCAL_EXTENDED:
            reg, p = uleb(p); nm, p = uleb(p); ty, p = uleb(p); sg, p = uleb(p)
            events.append((addr, line, 'STARTX %s reg%d %s' % (string(nm-1) if nm else '?', reg, tdesc(ty-1) if ty else '?')))
        elif op == DBG_END_LOCAL:
            reg, p = uleb(p); events.append((addr, line, 'END reg%d' % reg))
        elif op == DBG_RESTART_LOCAL:
            reg, p = uleb(p); events.append((addr, line, 'RESTART reg%d' % reg))
        elif op == DBG_SET_PROLOGUE_END: pass
        elif op == DBG_SET_EPILOGUE_BEGIN: pass
        elif op == DBG_SET_FILE:
            s, p = uleb(p); events.append((addr, line, 'FILE %s' % (string(s-1) if s else '')))
        else:
            adj = op - 0x0a
            addr += adj // 15; line += -4 + (adj % 15)
    return line_start, params, events

print('classes:', C)
for ci in range(C):
    base = Coff + ci*32
    class_idx = u32(base); src_idx = u32(base + 16); class_data_off = u32(base + 24)
    cname = tdesc(class_idx)
    print('\n=== class %s  source_file=%s ===' % (cname, string(src_idx)))
    # iterate all method_ids that belong to this class
    for mi in range(M):
        if mclass(mi) != cname: continue
        code_off = read_code_off_for_method(class_data_off, mi)
        if not code_off: 
            print('  method %s: (abstract/native, no code)' % mname(mi)); continue
        dbg_off = u32(code_off + 8)
        regs = u16(code_off)
        if dbg_off == 0:
            print('  method %s: regs=%d  NO DEBUG INFO' % (mname(mi), regs)); continue
        ls, params, events = parse_debug(dbg_off)
        print('  method %s: regs=%d line_start=%d params=%s' % (mname(mi), regs, ls, params))
        for (a, l, t) in events:
            print('     [pc=%d line=%d] %s' % (a, l, t))
