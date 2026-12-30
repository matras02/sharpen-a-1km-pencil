"""Read back the generated, rounded Luau data. No Blender installation needed."""
from collections import defaultdict
from pathlib import Path
import math
import re

BASE = Path(__file__).resolve().parents[1] / 'src' / 'shared'


def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))


def cross(a,b):
    x,y,z=a
    u,v,w=b
    return y*w-z*v, z*u-x*w, x*v-y*u


def dot(a,b):
    return sum(x*y for x,y in zip(a,b))


def values(s,cast,n):
    numbers = [cast(x.strip()) for x in s.strip().rstrip(',').split(',')]
    assert len(numbers)%n == 0
    return list(zip(*[iter(numbers)]*n))


def validate(name,v,f,c):
    assert all(math.isfinite(x) for vert in v for x in vert), name
    edges = {}
    neighbors = defaultdict(set)
    volumes = defaultdict(float)
    for i,j,k,m in f:
        assert 1 <= m <= len(c), name
        assert min(i,j,k) > 0 and max(i,j,k) <= len(v), name
        for a,b in [(i,j),(j,k),(k,i)]:
            assert (a,b) not in edges, (name,a,b)
            edges[a,b] = True
            neighbors[a].add(b)
        p,q,r = v[i-1],v[j-1],v[k-1]
        assert math.dist((0,0,0),cross(sub(q,p),sub(r,p))) > 1e-8, (name,i,j,k)
        volumes[i] += dot(p,cross(q,r))/6
    assert len(neighbors) == len(v)
    assert all((b,a) in edges for a,b in edges)
    todo = set(neighbors)
    components = 0
    while todo:
        queue = {next(iter(todo))}
        closed = set()
        while queue:
            point = queue.pop()
            closed.add(point)
            queue.update(neighbors[point]-closed)
        assert sum(volumes[i] for i in closed) > 0, (name, min(closed))
        todo.difference_update(closed)
        components += 1
    print(f'{name:10} {len(v):5} vertices {len(f):5} triangles {components:3} closed shells')
    return [(min(xs),max(xs)) for xs in zip(*v)]


def run():
    data = {}
    pattern = (r'(\w+) = \{\s+c = \{([^}]+)\},\s+v = \{([^}]+)\}, '
               r'f = \{([^}]+)\}\},')
    index = (BASE/'MeshData.luau').read_text(encoding='utf-8')
    for module in re.findall(r'require\(script\.Parent\.(\w+)\)',index):
        source = (BASE/(module+'.luau')).read_text(encoding='utf-8')
        for name,c,v,f in re.findall(pattern,source):
            assert name not in data and f'{name} = {module}.{name},' in index
            colors = [int(x,16) for x in c.split(',')]
            assert all(0 <= col <= 0xFFFFFF for col in colors)
            data[name] = validate(name,values(v,float,3),values(f,int,4),colors)
    assert sorted(data) == sorted('Plane Bag Lamp Vise Wood Gold Paint Graphite Pencil Tail'.split())
    assert data['Plane'][1][0]==0 and data['Plane'][2]==(-1.2,1.2)
    assert data['Pencil'][0]==(0,96) and data['Tail'][0]==(78.71,96)
    for key in ['Wood','Paint','Gold','Graphite']:
        assert all(abs(lo+hi)<.0002 for lo,hi in data[key]), key
    print('Passed. All rounded triangles nondegenerate, watertight and outward-facing per shell.')


if __name__ == '__main__':
    run()
