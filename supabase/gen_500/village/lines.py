import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', '..', 'gen_part2', 'village_lines_50.md')

NATURE = {'무뚝뚝': 'blunt', '수다': 'chatty', '느긋': 'easy', '깐깐': 'fussy', '다정': 'warm', '허풍': 'brag', '수줍': 'shy', '씩씩': 'brave'}
JOB = {'뱃사공': 'boat', '약초꾼': 'herb', '대장장이': 'smith', '악사': 'music', '요리사': 'cook', '글쟁이': 'scribe', '뜨개꾼': 'knit', '별지기': 'star'}
KIND = {'비금': 'bird', '금주': 'ward', '천상': 'sky', '갑각': 'shell', '독충': 'venom', '파봉': 'breaker', '거괴': 'giant',
        '군충': 'swarm', '은형': 'shadow', '목령': 'wood', '수귀': 'water', '경요': 'mirror', '영귀': 'ghost'}
VILLAGE = {'구름성': 'gureum', '대추샘': 'pulbaram', '밤울림골': 'bamul', '너울끝섬': 'neoul'}
SCENE = {'평소': 'usual', '이사날': 'move', '친밀도': 'bond', '이별': 'bye'}
SLOT = {'집재료': 'mat', '살림': 'home', '손보태기': 'hand', '뱃짐': 'ship'}
TIME = {'해돋이': 'dawn', '한낮': 'noon', '땅거미': 'dusk', '삼경': 'night', '청명': 'clear', '담운': 'cloudy', '장우': 'rain', '세우': 'drizzle',
        '농무': 'fog', '삭풍': 'wind', '설한': 'snow', '혈무': 'bloodmist'}
STATE = {'지쳐보임': 'tired', '침식이짙음': 'erosion', '먼길옴': 'far', '오래안옴': 'long', '오늘처음': 'first', '선물받은날': 'gift', '부탁마친날': 'ask', '이사다음날': 'moved'}


def key_of(head):
    a, b = [x.strip() for x in head.split('/')]
    if a.startswith('성격:'):
        n = NATURE[a[3:]]
        if b == '잡담':
            return f'z:{n}'
        part, sc = b.split(':')
        return f"{'o' if part == '여는말' else 'c'}:{n}:{SCENE[sc]}"
    if a.startswith('일:'):
        return f"j:{JOB[a[2:]]}:{'story' if b == '사정' else 'ask'}"
    if a.startswith('갈래:'):
        return f'k:{KIND[a[3:]]}'
    if a == '공통':
        g, v = b.split(':', 1)
        if g == '마을':
            vn, st = v.split(':')
            return f'v:{VILLAGE[vn]}:{st}'
        if g == '보탠칸':
            return f's:{SLOT[v]}'
        if g == '때':
            return f't:{TIME[v]}'
        if g == '이웃':
            return f'e:{KIND[v]}'
    if a == '말걸기':
        g, v = b.split(':', 1)
        if g in ('때', '날씨'):
            return f'w:{TIME[v]}'
        if g == '처지':
            return f'w:{STATE[v]}'
    raise ValueError(head)


def parse():
    out, cur = {}, None
    with open(SRC, encoding='utf-8') as f:
        for ln in f:
            ln = ln.rstrip('\n')
            if ln.startswith('## '):
                cur = key_of(ln[3:])
                if cur in out:
                    raise ValueError('겹친 머리 ' + ln)
                out[cur] = []
            elif ln.startswith('- ') and cur:
                t = ln[2:].strip()
                if t.startswith('(') and t.endswith(')'):
                    t = t[1:-1]
                out[cur].append(t)
    bad = [k for k, v in out.items() if not v]
    if bad:
        raise ValueError('빈 칸 ' + ','.join(bad))
    return out


if __name__ == '__main__':
    d = parse()
    print(len(d), sum(len(v) for v in d.values()))
