"""Minimal AVM2 ABC (actionscript bytecode) reader/writer + merger.

Only what we need: parse an .abc into python structures, serialise it back
byte-identically, and merge several .abc files into one (used to turn the
handful-of-classes-per-DoABC playerglobal swc into a single importable abc).
"""

# ---------------------------------------------------------------- opcodes ---
# opcode -> list of operand kinds, kinds:
#   'u30' 'u8' 'off'(s24) 'string' 'int' 'uint' 'double' 'ns' 'mn' 'method'
#   'class' 'exc' 'switch'
SHAPES = {}


def _op(code, *kinds):
    SHAPES[code] = list(kinds)


_op(0x01, )  # Breakpoint
_op(0x02, )  # Nop
_op(0x03, )  # Throw
_op(0x04, 'mn')  # GetSuper
_op(0x05, 'mn')  # SetSuper
_op(0x06, 'string')  # Dxns
_op(0x07, )  # DxnsLate
_op(0x08, 'u30')  # Kill
_op(0x09, )  # Label
_op(0x0c, 'off')  # IfNlt
_op(0x0d, 'off')  # IfNle
_op(0x0e, 'off')  # IfNgt
_op(0x0f, 'off')  # IfNge
_op(0x10, 'off')  # Jump
_op(0x11, 'off')  # IfTrue
_op(0x12, 'off')  # IfFalse
_op(0x13, 'off')  # IfEq
_op(0x14, 'off')  # IfNe
_op(0x15, 'off')  # IfLt
_op(0x16, 'off')  # IfLe
_op(0x17, 'off')  # IfGt
_op(0x18, 'off')  # IfGe
_op(0x19, 'off')  # IfStrictEq
_op(0x1a, 'off')  # IfStrictNe
_op(0x1b, 'switch')  # LookupSwitch
_op(0x1c, )  # PushWith
_op(0x1d, )  # PopScope
_op(0x1e, )  # NextName
_op(0x1f, )  # HasNext
_op(0x20, )  # PushNull
_op(0x21, )  # PushUndefined
_op(0x23, )  # NextValue
_op(0x24, 'u8')  # PushByte
_op(0x25, 'u30')  # PushShort
_op(0x26, )  # PushTrue
_op(0x27, )  # PushFalse
_op(0x28, )  # PushNan
_op(0x29, )  # Pop
_op(0x2a, )  # Dup
_op(0x2b, )  # Swap
_op(0x2c, 'string')  # PushString
_op(0x2d, 'int')  # PushInt
_op(0x2e, 'uint')  # PushUint
_op(0x2f, 'double')  # PushDouble
_op(0x30, )  # PushScope
_op(0x31, 'ns')  # PushNamespace
_op(0x32, 'u30', 'u30')  # HasNext2
_op(0x35, )  # LoadInt8
_op(0x36, )  # LoadInt16
_op(0x37, )  # LoadInt32
_op(0x38, )  # LoadFloat32
_op(0x39, )  # LoadFloat64
_op(0x3a, )  # StoreInt8
_op(0x3b, )  # StoreInt16
_op(0x3c, )  # StoreInt32
_op(0x3d, )  # StoreFloat32
_op(0x3e, )  # StoreFloat64
_op(0x40, 'method')  # NewFunction
_op(0x41, 'u30')  # Call
_op(0x42, 'u30')  # Construct
_op(0x43, 'u30', 'u30')  # CallMethod
_op(0x44, 'method', 'u30')  # CallStatic
_op(0x45, 'mn', 'u30')  # CallSuper
_op(0x46, 'mn', 'u30')  # CallProperty
_op(0x47, )  # ReturnVoid
_op(0x48, )  # ReturnValue
_op(0x49, 'u30')  # ConstructSuper
_op(0x4a, 'mn', 'u30')  # ConstructProp
_op(0x4c, 'mn', 'u30')  # CallPropLex
_op(0x4e, 'mn', 'u30')  # CallSuperVoid
_op(0x4f, 'mn', 'u30')  # CallPropVoid
_op(0x50, )  # SignExtend1
_op(0x51, )  # SignExtend8
_op(0x52, )  # SignExtend16
_op(0x53, 'u30')  # ApplyType
_op(0x55, 'u30')  # NewObject
_op(0x56, 'u30')  # NewArray
_op(0x57, )  # NewActivation
_op(0x58, 'class')  # NewClass
_op(0x59, 'mn')  # GetDescendants
_op(0x5a, 'exc')  # NewCatch
_op(0x5d, 'mn')  # FindPropStrict
_op(0x5e, 'mn')  # FindProperty
_op(0x5f, 'mn')  # FindDef
_op(0x60, 'mn')  # GetLex
_op(0x61, 'mn')  # SetProperty
_op(0x62, 'u30')  # GetLocal
_op(0x63, 'u30')  # SetLocal
_op(0x64, )  # GetGlobalScope
_op(0x65, 'u8')  # GetScopeObject
_op(0x66, 'mn')  # GetProperty
_op(0x68, 'mn')  # InitProperty
_op(0x6a, 'mn')  # DeleteProperty
_op(0x6c, 'u30')  # GetSlot
_op(0x6d, 'u30')  # SetSlot
_op(0x6e, 'u30')  # GetGlobalSlot
_op(0x6f, 'u30')  # SetGlobalSlot
_op(0x70, )  # ConvertString
_op(0x71, )  # EscXElem
_op(0x72, )  # EscXAttr
_op(0x73, )  # ConvertInt
_op(0x74, )  # ConvertUint
_op(0x75, )  # ConvertDouble
_op(0x76, )  # ConvertBoolean
_op(0x77, )  # ConvertObject
_op(0x78, )  # CheckFilter
_op(0x80, 'mn')  # Coerce
_op(0x81, )  # CoerceBoolean
_op(0x82, )  # CoerceAny
_op(0x83, )  # CoerceInt
_op(0x84, )  # CoerceDouble
_op(0x85, )  # CoerceString
_op(0x86, 'mn')  # AsType
_op(0x87, )  # AsTypeLate
_op(0x88, )  # CoerceUint
_op(0x89, )  # CoerceObject
_op(0x90, )  # Negate
_op(0x91, )  # Increment
_op(0x92, 'u30')  # IncLocal
_op(0x93, )  # Decrement
_op(0x94, 'u30')  # DecLocal
_op(0x95, )  # TypeOf
_op(0x96, )  # Not
_op(0x97, )  # BitNot
_op(0xa0, )  # Add
_op(0xa1, )  # Subtract
_op(0xa2, )  # Multiply
_op(0xa3, )  # Divide
_op(0xa4, )  # Modulo
_op(0xa5, )  # LShift
_op(0xa6, )  # RShift
_op(0xa7, )  # URShift
_op(0xa8, )  # BitAnd
_op(0xa9, )  # BitOr
_op(0xaa, )  # BitXor
_op(0xab, )  # Equals
_op(0xac, )  # StrictEquals
_op(0xad, )  # LessThan
_op(0xae, )  # LessEquals
_op(0xaf, )  # GreaterThan
_op(0xb0, )  # GreaterEquals
_op(0xb1, )  # InstanceOf
_op(0xb2, 'mn')  # IsType
_op(0xb3, )  # IsTypeLate
_op(0xb4, )  # In
_op(0xc0, )  # IncrementInt
_op(0xc1, )  # DecrementInt
_op(0xc2, 'u30')  # IncLocalInt
_op(0xc3, 'u30')  # DecLocalInt
_op(0xc4, )  # NegateInt
_op(0xc5, )  # AddInt
_op(0xc6, )  # SubtractInt
_op(0xc7, )  # MultiplyInt
_op(0xd0, )  # GetLocal0
_op(0xd1, )  # GetLocal1
_op(0xd2, )  # GetLocal2
_op(0xd3, )  # GetLocal3
_op(0xd4, )  # SetLocal0
_op(0xd5, )  # SetLocal1
_op(0xd6, )  # SetLocal2
_op(0xd7, )  # SetLocal3
_op(0xef, 'u8', 'string', 'u8', 'u30')  # Debug
_op(0xf0, 'u30')  # DebugLine
_op(0xf1, 'string')  # DebugFile
_op(0xf2, 'u30')  # BreakpointLine
_op(0xf3, 'u30')  # Timestamp


VALID = set(SHAPES)


class ABCError(Exception):
    pass


class Reader(object):
    def __init__(self, data, pos=0):
        self.d = data
        self.p = pos

    def u8(self):
        v = self.d[self.p]
        self.p += 1
        return v

    def u16(self):
        v = self.d[self.p] | (self.d[self.p + 1] << 8)
        self.p += 2
        return v

    def u30(self):
        v = 0
        shift = 0
        while True:
            b = self.d[self.p]
            self.p += 1
            v |= (b & 0x7f) << shift
            if not b & 0x80:
                return v
            shift += 7

    def s32(self):
        v = self.u30()
        return v - (1 << 32) if v & 0x80000000 else v

    def d64(self):
        import struct
        v = self.d[self.p:self.p + 8]
        self.p += 8
        return v

    def bytes(self, n):
        v = self.d[self.p:self.p + n]
        self.p += n
        return v

    def utf8(self):
        n = self.u30()
        v = self.d[self.p:self.p + n]
        self.p += n
        return v


def w_u30(v):
    out = bytearray()
    while True:
        b = v & 0x7f
        v >>= 7
        if v:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def w_s32(v):
    return w_u30(v & 0xffffffff)


def w_str(s):
    if isinstance(s, str):
        s = s.encode('utf-8', 'surrogateescape')
    return w_u30(len(s)) + s


# ------------------------------------------------------------------ model ---
class ABC(object):
    def __init__(self):
        self.minor = 16
        self.major = 46
        self.ints = [0]
        self.uints = [0]
        self.doubles = [b'\x00' * 8]
        self.strings = [None]
        self.namespaces = [(0, 0)]      # (kind, name idx) - idx0 is "any"
        self.nssets = [[]]
        self.multinames = [(0, 0, 0)]   # placeholder (kind 0)
        self.methods = []
        self.metadatas = []
        self.instances = []
        self.classes = []
        self.scripts = []
        self.bodies = []


def parse_ns(r):
    kind = r.u8()
    name = r.u30()
    return (kind, name)


def parse_multiname(r):
    kind = r.u8()
    if kind in (0x07, 0x0d):            # QName / QNameA
        return (kind, r.u30(), r.u30())
    if kind in (0x0f, 0x10):            # RTQName / RTQNameA
        return (kind, r.u30())
    if kind in (0x11, 0x12):            # RTQNameL / RTQNameLA
        return (kind,)
    if kind in (0x09, 0x0e):            # Multiname / MultinameA
        return (kind, r.u30(), r.u30())
    if kind in (0x1b, 0x1c):            # MultinameL / MultinameLA
        return (kind, r.u30())
    if kind == 0x1d:                    # TypeName: name, count, types
        name = r.u30()
        cnt = r.u30()
        return (kind, name, cnt) + tuple(r.u30() for _ in range(cnt))
    raise ABCError('bad multiname kind %#x at %d' % (kind, r.p))


def read_traits(r):
    n = r.u30()
    out = []
    for _ in range(n):
        name = r.u30()
        kind = r.u8()
        k = kind & 0x0f
        t = {'name': name, 'kind': kind}
        if k in (0, 6):                 # slot / const
            t['slot_id'] = r.u30()
            t['type'] = r.u30()
            t['vindex'] = r.u30()
            t['vkind'] = r.u8() if t['vindex'] != 0 else 0
        elif k in (1, 2, 3):            # method/getter/setter
            t['disp_id'] = r.u30()
            t['method'] = r.u30()
        elif k == 4:                    # class
            t['slot_id'] = r.u30()
            t['classi'] = r.u30()
        elif k == 5:                    # function
            t['slot_id'] = r.u30()
            t['function'] = r.u30()
        else:
            raise ABCError('bad trait kind %d' % k)
        if kind & 0x40:
            m = r.u30()
            t['metadata'] = [r.u30() for _ in range(m)]
        out.append(t)
    return out


def read_code(r, length):
    code = r.bytes(length)
    insns = []
    pos = 0
    while pos < length:
        op = code[pos]
        start = pos
        pos += 1
        shape = SHAPES.get(op)
        if shape is None:
            raise ABCError('unknown opcode %#x at %d' % (op, start))
        ops = []
        for kind in shape:
            if kind == 'switch':
                off = int.from_bytes(code[pos:pos + 3], 'little', signed=True)
                pos += 3
                cnt = 0
                shift = 0
                while True:
                    b = code[pos]
                    pos += 1
                    cnt |= (b & 0x7f) << shift
                    if not b & 0x80:
                        break
                    shift += 7
                cases = [int.from_bytes(code[pos + 3 * i:pos + 3 * i + 3], 'little', signed=True)
                         for i in range(cnt + 1)]
                pos += 3 * (cnt + 1)
                ops.append((off, cases))
            elif kind == 'u30':
                v = 0
                shift = 0
                while True:
                    b = code[pos]
                    pos += 1
                    v |= (b & 0x7f) << shift
                    if not b & 0x80:
                        break
                    shift += 7
                ops.append(v)
            elif kind == 'u8':
                ops.append(code[pos])
                pos += 1
            elif kind == 'off':
                ops.append(int.from_bytes(code[pos:pos + 3], 'little', signed=True))
                pos += 3
            else:
                v = 0
                shift = 0
                while True:
                    b = code[pos]
                    pos += 1
                    v |= (b & 0x7f) << shift
                    if not b & 0x80:
                        break
                    shift += 7
                ops.append(v)
        insns.append([op, ops])
    return insns


def write_code(insns):
    out = bytearray()
    for op, ops in insns:
        out.append(op)
        shape = SHAPES[op]
        for kind, val in zip(shape, ops):
            if kind == 'switch':
                off, cases = val
                out += off.to_bytes(3, 'little', signed=True)
                out += w_u30(len(cases) - 1)
                for c in cases:
                    out += c.to_bytes(3, 'little', signed=True)
            elif kind == 'u30':
                out += w_u30(val)
            elif kind == 'u8':
                out.append(val)
            elif kind == 'off':
                out += val.to_bytes(3, 'little', signed=True)
            else:
                out += w_u30(val)
    return bytes(out)


def parse(data):
    r = Reader(data)
    a = ABC()
    a.minor = r.u16()
    a.major = r.u16()

    n = r.u30()
    a.ints = [0] + [r.s32() for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.uints = [0] + [r.u30() for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.doubles = [b'\x00' * 8] + [r.d64() for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.strings = [None] + [r.utf8().decode('utf-8', 'surrogateescape') for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.namespaces = [(0, 0)] + [parse_ns(r) for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.nssets = [[]] + [[r.u30() for _ in range(r.u30())] for _ in range(n - 1 if n else 0)]
    n = r.u30()
    a.multinames = [(0, 0, 0)] + [parse_multiname(r) for _ in range(n - 1 if n else 0)]

    n = r.u30()
    a.methods = []
    for _ in range(n):
        pc = r.u30()
        ret = r.u30()
        params = [r.u30() for _ in range(pc)]
        name = r.u30()
        flags = r.u8()
        opts = None
        if flags & 0x08:
            oc = r.u30()
            opts = [(r.u30(), r.u8()) for _ in range(oc)]
        pnames = None
        if flags & 0x80:
            pnames = [r.u30() for _ in range(pc)]
        a.methods.append({'params': params, 'ret': ret, 'name': name,
                          'flags': flags, 'opts': opts, 'pnames': pnames})

    n = r.u30()
    a.metadatas = []
    for _ in range(n):
        name = r.u30()
        cnt = r.u30()
        a.metadatas.append((name, [(r.u30(), r.u30()) for _ in range(cnt)]))

    n = r.u30()
    a.instances = []
    for _ in range(n):
        iname = r.u30()
        isuper = r.u30()
        iflags = r.u8()
        iprot = r.u30() if iflags & 0x08 else 0
        a.instances.append({
            'name': iname, 'super': isuper, 'flags': iflags,
            'protected': iprot,
            'interfaces': [r.u30() for _ in range(r.u30())],
            'iinit': r.u30(), 'traits': read_traits(r)})
    a.classes = []
    for _ in range(n):
        a.classes.append({'cinit': r.u30(), 'traits': read_traits(r)})

    n = r.u30()
    a.scripts = []
    for _ in range(n):
        a.scripts.append({'init': r.u30(), 'traits': read_traits(r)})

    n = r.u30()
    a.bodies = []
    for _ in range(n):
        b = {}
        b['method'] = r.u30()
        b['max_stack'] = r.u30()
        b['local_count'] = r.u30()
        b['init_scope'] = r.u30()
        b['max_scope'] = r.u30()
        clen = r.u30()
        b['code'] = read_code(r, clen)
        exc = []
        for _ in range(r.u30()):
            e = {'from': r.u30(), 'to': r.u30(), 'target': r.u30(),
                 'type': r.u30(), 'var': r.u30()}
            exc.append(e)
        b['exceptions'] = exc
        b['traits'] = read_traits(r)
        a.bodies.append(b)
    if r.p != len(data):
        raise ABCError('trailing bytes: %d/%d' % (r.p, len(data)))
    return a


def write_traits(tr):
    out = bytearray(w_u30(len(tr)))
    for t in tr:
        out += w_u30(t['name'])
        out.append(t['kind'])
        k = t['kind'] & 0x0f
        if k in (0, 6):
            out += w_u30(t['slot_id']) + w_u30(t['type']) + w_u30(t['vindex'])
            if t['vindex'] != 0:
                out.append(t['vkind'])
        elif k in (1, 2, 3):
            out += w_u30(t['disp_id']) + w_u30(t['method'])
        elif k == 4:
            out += w_u30(t['slot_id']) + w_u30(t['classi'])
        elif k == 5:
            out += w_u30(t['slot_id']) + w_u30(t['function'])
        if t['kind'] & 0x40:
            out += w_u30(len(t['metadata']))
            for m in t['metadata']:
                out += w_u30(m)
    return bytes(out)


def write_multiname(m):
    kind = m[0]
    out = bytearray([kind])
    for v in m[1:]:
        out += w_u30(v)
    return bytes(out)


def write(a):
    out = bytearray()
    out += a.minor.to_bytes(2, 'little') + a.major.to_bytes(2, 'little')
    out += w_u30(len(a.ints) if len(a.ints) > 1 else 0)
    for v in a.ints[1:]:
        out += w_s32(v)
    out += w_u30(len(a.uints) if len(a.uints) > 1 else 0)
    for v in a.uints[1:]:
        out += w_u30(v)
    out += w_u30(len(a.doubles) if len(a.doubles) > 1 else 0)
    for v in a.doubles[1:]:
        out += v
    out += w_u30(len(a.strings) if len(a.strings) > 1 else 0)
    for s in a.strings[1:]:
        out += w_str(s)
    out += w_u30(len(a.namespaces) if len(a.namespaces) > 1 else 0)
    for kind, name in a.namespaces[1:]:
        out.append(kind)
        out += w_u30(name)
    out += w_u30(len(a.nssets) if len(a.nssets) > 1 else 0)
    for s in a.nssets[1:]:
        out += w_u30(len(s))
        for v in s:
            out += w_u30(v)
    out += w_u30(len(a.multinames) if len(a.multinames) > 1 else 0)
    for m in a.multinames[1:]:
        out += write_multiname(m)

    out += w_u30(len(a.methods))
    for m in a.methods:
        out += w_u30(len(m['params'])) + w_u30(m['ret'])
        for p in m['params']:
            out += w_u30(p)
        out += w_u30(m['name'])
        out.append(m['flags'])
        if m['flags'] & 0x08:
            out += w_u30(len(m['opts']))
            for v, k in m['opts']:
                out += w_u30(v)
                out.append(k)
        if m['flags'] & 0x80:
            for v in (m['pnames'] or []):
                out += w_u30(v)

    out += w_u30(len(a.metadatas))
    for name, items in a.metadatas:
        out += w_u30(name) + w_u30(len(items))
        for k, v in items:
            out += w_u30(k) + w_u30(v)

    out += w_u30(len(a.instances))
    for i in a.instances:
        out += w_u30(i['name']) + w_u30(i['super'])
        out.append(i['flags'])
        if i['flags'] & 0x08:
            out += w_u30(i['protected'])
        out += w_u30(len(i['interfaces']))
        for v in i['interfaces']:
            out += w_u30(v)
        out += w_u30(i['iinit'])
        out += write_traits(i['traits'])
    for c in a.classes:
        out += w_u30(c['cinit'])
        out += write_traits(c['traits'])

    out += w_u30(len(a.scripts))
    for s in a.scripts:
        out += w_u30(s['init'])
        out += write_traits(s['traits'])

    out += w_u30(len(a.bodies))
    for b in a.bodies:
        code = write_code(b['code'])
        out += w_u30(b['method']) + w_u30(b['max_stack']) + w_u30(b['local_count'])
        out += w_u30(b['init_scope']) + w_u30(b['max_scope'])
        out += w_u30(len(code)) + code
        out += w_u30(len(b['exceptions']))
        for e in b['exceptions']:
            out += w_u30(e['from']) + w_u30(e['to']) + w_u30(e['target'])
            out += w_u30(e['type']) + w_u30(e['var'])
        out += write_traits(b['traits'])
    return bytes(out)


# ------------------------------------------------------------------ merge ---
POOL_KIND = {}


def merge(abcs, major=None):
    out = ABC()
    out.minor = max([a.minor for a in abcs] + [16])
    out.major = major if major else max([a.major for a in abcs] + [46])

    str_index = {}
    int_index = {}
    uint_index = {}
    dbl_index = {}
    ns_index = {}
    nsset_index = {}
    mn_index = {}

    def add_str(s):
        if s is None:
            return 0
        if isinstance(s, int):
            return s
        if s not in str_index:
            str_index[s] = len(out.strings)
            out.strings.append(s)
        return str_index[s]

    def add_ns(ns):
        if isinstance(ns, int):
            return ns
        if ns is None or ns == (None, None):
            return 0
        key = (ns[0], add_str(ns[1]))
        if key not in ns_index:
            ns_index[key] = len(out.namespaces)
            out.namespaces.append(key)
        return ns_index[key]

    def add_nsset(s):
        if isinstance(s, int):
            return s
        if s is None:
            return 0
        key = tuple(add_ns(x) for x in s)
        if key not in nsset_index:
            nsset_index[key] = len(out.nssets)
            out.nssets.append(list(key))
        return nsset_index[key]

    def add_mn(m):
        if isinstance(m, int):
            return m
        if m is None:
            return 0
        kind = m[0]
        parts = list(m[1:])
        if kind in (0x07, 0x0d):
            parts = [add_ns(parts[0]), add_str(parts[1])]
        elif kind in (0x0f, 0x10):
            parts = [add_str(parts[0])]
        elif kind in (0x09, 0x0e):
            parts = [add_str(parts[0]), add_nsset(parts[1])]
        elif kind in (0x1b, 0x1c):
            parts = [add_nsset(parts[0])]
        elif kind == 0x1d:
            parts = [add_mn(parts[0]), parts[1]] + [add_mn(x) for x in parts[2:]]
        key = (kind,) + tuple(parts)
        if key not in mn_index:
            mn_index[key] = len(out.multinames)
            out.multinames.append(key)
        return mn_index[key]

    method_off = 0
    meta_off = 0
    class_off = 0
    for a in abcs:
        m_str = {0: 0}
        for i in range(1, len(a.strings)):
            m_str[i] = add_str(a.strings[i])
        m_int = {0: 0}
        for i in range(1, len(a.ints)):
            v = a.ints[i]
            if v not in int_index:
                int_index[v] = len(out.ints)
                out.ints.append(v)
            m_int[i] = int_index[v]
        m_uint = {0: 0}
        for i in range(1, len(a.uints)):
            v = a.uints[i]
            if v not in uint_index:
                uint_index[v] = len(out.uints)
                out.uints.append(v)
            m_uint[i] = uint_index[v]
        m_dbl = {0: 0}
        for i in range(1, len(a.doubles)):
            v = a.doubles[i]
            if v not in dbl_index:
                dbl_index[v] = len(out.doubles)
                out.doubles.append(v)
            m_dbl[i] = dbl_index[v]
        m_ns = {0: 0}
        for i in range(1, len(a.namespaces)):
            kind, name = a.namespaces[i]
            m_ns[i] = add_ns((kind, m_str[name]))
        m_nsset = {0: 0}
        for i in range(1, len(a.nssets)):
            m_nsset[i] = add_nsset([m_ns[x] for x in a.nssets[i]])
        m_mn = {0: 0}
        for i in range(1, len(a.multinames)):
            mn = a.multinames[i]
            kind = mn[0]
            parts = list(mn[1:])
            if kind in (0x07, 0x0d):
                parts = [m_ns[parts[0]], m_str[parts[1]]]
            elif kind in (0x0f, 0x10):
                parts = [m_str[parts[0]]]
            elif kind in (0x09, 0x0e):
                parts = [m_str[parts[0]], m_nsset[parts[1]]]
            elif kind in (0x1b, 0x1c):
                parts = [m_nsset[parts[0]]]
            elif kind == 0x1d:
                parts = [m_mn[parts[0]], parts[1]] + [m_mn[x] for x in parts[2:]]
            m_mn[i] = add_mn((kind,) + tuple(parts))

        def M(i):
            return m_mn[i]

        def S(i):
            return m_str[i]

        def T(i):
            return M(i)

        def fix_trait(t):
            n = dict(t)
            n['name'] = M(t['name'])
            k = t['kind'] & 0x0f
            if k in (0, 6):
                n['type'] = M(t['type'])
                if t['vkind'] == 0x03:
                    n['vindex'] = m_int[t['vindex']]
                elif t['vkind'] == 0x04:
                    n['vindex'] = m_uint[t['vindex']]
                elif t['vkind'] == 0x06:
                    n['vindex'] = m_dbl[t['vindex']]
                elif t['vkind'] == 0x01:
                    n['vindex'] = S(t['vindex'])
                if t['vkind'] and 'vindex2' in t:
                    pass
            elif k in (1, 2, 3):
                n['method'] = t['method'] + method_off
            elif k == 4:
                n['classi'] = t['classi'] + class_off
            elif k == 5:
                n['function'] = t['function'] + method_off
            if t['kind'] & 0x40:
                n['metadata'] = [x + meta_off for x in t['metadata']]
            return n

        def fix_traits(tr):
            return [fix_trait(t) for t in tr]

        # methods
        for m in a.methods:
            out.methods.append({'params': [M(x) for x in m['params']],
                                'ret': M(m['ret']), 'name': S(m['name']),
                                'flags': m['flags'],
                                'opts': [(m_int[v] if k == 0x03 else m_uint[v] if k == 0x04 else m_dbl[v] if k == 0x06 else S(v), k)
                                         for v, k in m['opts']] if m['opts'] else None,
                                'pnames': [S(v) for v in m['pnames']] if m['pnames'] else None})
        # metadatas
        for name, items in a.metadatas:
            out.metadatas.append((S(name), [(S(k), S(v)) for k, v in items]))
        # instances/classes
        for i in a.instances:
            out.instances.append({'name': M(i['name']), 'super': M(i['super']),
                                  'flags': i['flags'],
                                  'protected': m_ns[i['protected']],
                                  'interfaces': [M(x) for x in i['interfaces']],
                                  'iinit': i['iinit'] + method_off,
                                  'traits': fix_traits(i['traits'])})
        for c in a.classes:
            out.classes.append({'cinit': c['cinit'] + method_off,
                                'traits': fix_traits(c['traits'])})
        for s in a.scripts:
            out.scripts.append({'init': s['init'] + method_off,
                                'traits': fix_traits(s['traits'])})
        # bodies
        for b in a.bodies:
            code = []
            for op, ops in b['code']:
                shape = SHAPES[op]
                newops = []
                for kind, val in zip(shape, ops):
                    if kind == 'string':
                        newops.append(S(val))
                    elif kind == 'int':
                        newops.append(m_int[val])
                    elif kind == 'uint':
                        newops.append(m_uint[val])
                    elif kind == 'double':
                        newops.append(m_dbl[val])
                    elif kind == 'ns':
                        newops.append(m_ns[val])
                    elif kind == 'mn':
                        newops.append(m_mn[val])
                    elif kind == 'method':
                        newops.append(val + method_off)
                    elif kind == 'class':
                        newops.append(val + class_off)
                    else:
                        newops.append(val)
                code.append([op, newops])
            exc = [{'from': e['from'], 'to': e['to'], 'target': e['target'],
                    'type': M(e['type']), 'var': M(e['var'])} for e in b['exceptions']]
            out.bodies.append({'method': b['method'] + method_off,
                               'max_stack': b['max_stack'],
                               'local_count': b['local_count'],
                               'init_scope': b['init_scope'],
                               'max_scope': b['max_scope'],
                               'code': code, 'exceptions': exc,
                               'traits': fix_traits(b['traits'])})
        method_off += len(a.methods)
        meta_off += len(a.metadatas)
        class_off += len(a.instances)
    return out


def class_names(a):
    names = []
    for i in a.instances:
        mn = a.multinames[i['name']]
        if mn[0] in (0x07, 0x0d):
            ns = a.namespaces[mn[1]]
            name = a.strings[mn[2]]
            pkg = a.strings[ns[1]] if ns[1] else ''
            names.append((pkg or '') + '.' + (name or '') if pkg else (name or ''))
        else:
            names.append(repr(mn))
    return names


if __name__ == '__main__':
    import sys
    d = open(sys.argv[1], 'rb').read()
    a = parse(d)
    print('ok', write(a) == d, len(class_names(a)), 'classes')
