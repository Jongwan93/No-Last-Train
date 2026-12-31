"""게임 스크립트에서 화면에 나올 한국어 글을 모두 뽑아요.
이어 붙인 글("가" + x + "나")과 채워 넣는 글("%s 문" % x)은 빈자리가 {0} {1}인 한 줄로 모으고, 괄호 속의 갈래(a if c else b)는 갈래마다 풀어요.
쓰는 법: python tools/lang/extract.py          아직 영어가 없는 글을 lang/todo.json에 적어요
        python tools/lang/extract.py check    빠진 번역과 맞지 않는 빈자리를 찾아요"""
import glob, itertools, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
TOKEN = re.compile(r'''(?P<doc>"""[\s\S]*?""")|(?P<str>[&^]?"(?:[^"\\]|\\[\s\S])*"|'(?:[^'\\]|\\[\s\S])*')|(?P<com>\#[^\n]*)|(?P<nl>\n)|(?P<sp>[ \t\r]+|\\\r?\n)|(?P<id>[A-Za-z_가-힣][\w가-힣]*)|(?P<num>\d[\w.]*)|(?P<op>:=|==|!=|<=|>=|\+=|-=|\*=|/=|%=|&&|\|\||->|\*\*|<<|>>|[^\s])''')
SPEC = re.compile(r"%(?:%|[-+0]*[\d.]*[sdfx])")
HANGUL = re.compile("[가-힣]")
BREAK = {",", ":", ";", "=", ":=", "+=", "-=", "==", "!=", "<", ">", "<=", ">=", "%=", "->", "&&", "||"}
WORDS = {"return", "if", "else", "elif", "and", "or", "not", "in", "is", "match", "while", "for", "var", "const", "as", "when"}
MUTE = {"push_warning", "create_from_string", "push_error", "print", "printerr", "assert"}
ANY, NUM = "\ue000", "\ue001"           # 빈자리: 아무 글 / 수


def tokens(src):
    out = []
    for m in TOKEN.finditer(src):
        kind = m.lastgroup
        if kind in ("com", "sp") or kind in ("doc", "str") and ("shader_type" in m[0] or re.search(r"^\s*//", m[0], re.M)):      # 셰이더의 설명글은 화면에 안 나와요
            continue
        if kind == "doc":                # 여러 줄짜리 글
            out.append(("str", '"' + m[0][3:-3] + '"', src.count("\n", 0, m.start()) + 1)); continue
        out.append((kind, m[0], src.count("\n", 0, m.start()) + 1 if kind == "str" and HANGUL.search(m[0]) else 0))
    return out


def tree(toks):
    """괄호마다 한 겹씩 묶어요"""
    root = []; stack = [root]
    for t in toks:
        if t[1] in "([{" and t[0] == "op":
            g = ("group", t[1], []); stack[-1].append(g); stack.append(g[2])
        elif t[1] in ")]}" and t[0] == "op":
            if len(stack) > 1: stack.pop()
        elif t[0] == "nl" and len(stack) > 1:
            continue
        else:
            stack[-1].append(t)
    return root


def raw(s):
    s = s.lstrip("&^")[1:-1]
    return re.sub(r"\\(u[0-9a-fA-F]{4}|[\s\S])", lambda m: {"n": "\n", "t": "\t", '"': '"', "'": "'", "\\": "\\", "\n": ""}.get(m[1], m[1] if m[1][0] != "u" else chr(int(m[1][1:], 16))), s)


def holes(s):
    return SPEC.sub(lambda m: "%" if m[0] == "%%" else (NUM if m[0][-1] in "dfx" else ANY), s)


class Bag:
    def __init__(self):
        self.found = {}

    def add(self, s, where):
        for key in pieces(s):
            self.found.setdefault(key, where)

    def walk(self, seq, file):
        """한 겹의 글을 갈라 가며 뽑아요"""
        part = []
        for t in seq + [("nl", "\n", 0)]:
            if t[0] == "nl" or t[0] == "op" and t[1] in BREAK or t[0] == "id" and t[1] in WORDS:
                self.part(part, file); part = []
            else:
                part.append(t)

    def part(self, part, file):
        if not part: return
        got = self.value(part, file)
        if got is None:
            return
        for s, line in got:
            if HANGUL.search(s): self.add(s, f"{file}:{line}")

    def value(self, part, file):
        """이어 붙인 글 하나 → [(글, 줄)] 갈래들. 글이 아니면 None (속에 든 글은 따로 뽑아 둬요)"""
        terms = [[]]
        for t in part:
            if t[0] == "op" and t[1] == "+" and terms[-1]: terms.append([])
            else: terms[-1].append(t)
        ways = [self.term(t, file) for t in terms]
        if not any(w for w in ways):
            return None
        total = 1
        for w in ways: total *= len(w) if w else 1
        if total > 24:
            for w in ways:
                for s, line in w or []:
                    if HANGUL.search(s): self.add(s, f"{file}:{line}")
            ways = [None if w and len(w) > 1 else w for w in ways]
        out = []
        for mix in itertools.product(*[w or [(ANY, 0)] for w in ways]):
            out.append(("".join(s for s, _ in mix), next((l for _, l in mix if l), 0)))
        return out

    def term(self, t, file):
        mod = next((i for i, x in enumerate(t) if x[0] == "op" and x[1] == "%"), -1)
        head = t if mod < 0 else t[:mod]
        if mod >= 0:
            self.walk(t[mod + 1:], file)
        if len(head) == 1 and head[0][0] == "str":
            return [(holes(raw(head[0][1])), head[0][2])]
        if len(head) == 1 and head[0][0] == "group" and head[0][1] == "(":
            got = self.choice(head[0][2], file)
            return got
        for i, x in enumerate(head):                 # 부르는 말, 목록, 사전의 속
            if x[0] == "group":
                if i and head[i - 1][1] in MUTE: continue
                self.walk(x[2], file)
            elif x[0] == "str" and HANGUL.search(x[1]):
                self.add(holes(raw(x[1])), f"{file}:{x[2]}")
        return None

    def choice(self, seq, file):
        """(가 if 조건 else 나)의 갈래들"""
        parts, cur, cond = [], [], False
        for x in seq:
            if x[0] == "id" and x[1] == "if": parts.append(cur); cur = []; cond = True
            elif x[0] == "id" and x[1] == "else":
                self.walk(cur, file); cur = []; cond = False
            else: cur.append(x)
        parts.append(cur)
        out = []
        if any(y[0] == "op" and y[1] in BREAK for p in parts for y in p):
            self.walk(seq, file); return None
        for p in parts:
            got = self.value(p, file) if p else None
            out += got if got else [(ANY, 0)]
        return out if any(s != ANY for s, _ in out) else None


def pieces(s):
    """한 줄, 한 칸씩. 게임이 글을 가르는 방법(lang.gd의 t)과 같아야 해요"""
    for row in s.split("\n"):
        for bit in re.split(r"\t| {3,}", row):
            bit = bit.strip()
            if not HANGUL.search(bit): continue
            bit = re.sub(f"(?:{ANY})+", ANY, bit)
            n = itertools.count()
            yield re.sub(f"[{ANY}{NUM}]", lambda m: "{%d%s}" % (next(n), "#" if m[0] == NUM else ""), bit)


def scan():
    bag = Bag()
    for f in sorted(glob.glob(ROOT + "/scripts/*.gd")):
        if f.endswith("lang.gd"): continue
        bag.walk(tree(tokens(open(f, encoding="utf-8").read())), os.path.basename(f))
    return {k: v for k, v in bag.found.items() if k not in ("을를", "이가", "은는", "과와")}      # items.gd의 ko()에 주는 토씨


def load():
    book = {}
    for f in sorted(glob.glob(ROOT + "/lang/en*.json")):
        book.update(json.load(open(f, encoding="utf-8")))
    return book


def wrong(key, en):
    if HANGUL.search(en): return "한글이 남아 있음"
    a, b = set(re.findall(r"\{(\d+)#?\}", key)), re.findall(r"\{([^}]*)\}", en)
    if not set(b) <= a: return "없는 빈자리"
    return ""


if __name__ == "__main__":
    found, book = scan(), load()
    todo = {k: v for k, v in found.items() if k not in book}
    bad = {k: wrong(k, v) for k, v in book.items() if wrong(k, v)}
    print(len(found), "글", len(todo), "아직", len(bad), "잘못됨")
    if "check" in sys.argv:
        for k in list(todo)[:40]: print("없음", todo[k], k)
        for k in list(bad)[:40]: print("틀림", bad[k], k, "=>", book[k])
        sys.exit(1 if todo or bad else 0)
    json.dump(todo, open(ROOT + "/lang/todo.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=0)
