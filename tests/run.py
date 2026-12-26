"""Runs the addon in a small stand-in for the game (Lua 5.1), as the .toc lists it."""
import os, sys, lupa.lua51 as lua
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); A = os.path.join(ROOT, 'CatToy')
def boot():
    L = lua.LuaRuntime(unpack_returned_tuples=True)
    L.execute(open(os.path.join(ROOT, 'tests/mock.lua')).read())
    L.execute('NS = {}')
    load = L.eval('function(s, n) local f, e = loadstring(s, "@" .. n) if not f then error(e) end f("CatToy", NS) end')
    files = [l.strip() for l in open(os.path.join(A, 'CatToy.toc')) if l.strip() and not l.startswith('##')]
    for f in files: load(open(os.path.join(A, f)).read(), f)
    return L
if __name__ == '__main__':
    L = boot()
    L.execute(open(os.path.join(ROOT, 'tests/tests.lua')).read())
    bad = L.eval('RunAll()')
    toc = open(os.path.join(A, 'CatToy.toc')).read(); core = open(os.path.join(A, 'Core.lua')).read()
    v = toc.split('## Version:')[1].split()[0]
    if f'"{v}"' not in core: print('FAIL  version in Core.lua differs from the toc'); bad += 1
    for p in L.globals().PATHS:
        if not os.path.exists(os.path.join(ROOT, p.replace('Interface\\AddOns\\', '').replace('\\', '/') + '.tga')): print('FAIL  missing picture', p); bad += 1
    sys.exit(1 if bad else 0)
