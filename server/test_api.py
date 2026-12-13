"""API sinovi. Faqat mahalliy server uchun: python test_api.py"""
import base64, http.server, io, json, os, threading, random, re, shutil, sqlite3, subprocess, sys, tempfile, time, urllib.request, urllib.error
from PIL import Image, ImageDraw
PHP = os.environ.get('PHP', 'C:/xampp/php/php.exe')
here = os.path.dirname(os.path.abspath(__file__))
data = tempfile.mkdtemp()
srv = subprocess.Popen([PHP, '-S', '127.0.0.1:8099', os.path.join(here, 'aslida', 'index.php')], env={**os.environ, 'ASLIDA_DATA': data, 'ASLIDA_AI_URL': 'http://127.0.0.1:8098/'}, stderr=open(data + '/err', 'w'))
B = 'http://127.0.0.1:8099/aslida/api/'
class Claude(http.server.BaseHTTPRequestHandler):
    """Soxta AI: so'rov shaklini tekshiradi va berilgan ballni qaytaradi."""
    mode, seen, score = 'ok', [], 88
    def log_message(self, *a): pass
    def do_POST(self):
        q = json.loads(self.rfile.read(int(self.headers['Content-Length']))); Claude.seen.append(q)
        code, stop = {'busy': (529, ''), 'refusal': (200, 'refusal')}.get(self.mode, (200, 'end_turn'))
        if self.headers['x-api-key'] != 'sinov-kalit' or not self.headers['anthropic-version']: code = 401
        for b in q['messages'][0]['content']:
            if b['type'] == 'image': assert max(Image.open(io.BytesIO(base64.b64decode(b['source']['data']))).size) <= 1024
        assert q['model'] == 'claude-haiku-5-5' and 'fallbacks' not in q and not self.headers['anthropic-beta']
        names = [k for k in q['output_config']['format']['schema']['required'] if k != 'summary']
        out = {n: {'score': self.score, 'issues': ['Stul yo‘q.'] if i == 1 else []} for i, n in enumerate(names)} | {'summary': 'Joyida.'}
        d = json.dumps({'stop_reason': stop, 'content': [{'type': 'thinking', 'thinking': ''}, {'type': 'text', 'text': json.dumps(out)}] if stop == 'end_turn' else []}).encode()
        x = sqlite3.connect(data + '/aslida.sqlite', timeout=1); x.execute('BEGIN IMMEDIATE'); x.rollback(); x.close()  # AI o'ylaganda baza qulflanmasligi kerak
        self.send_response(code); self.send_header('Content-Length', str(len(d))); self.end_headers(); self.wfile.write(d)
threading.Thread(target=http.server.ThreadingHTTPServer(('127.0.0.1', 8098), Claude).serve_forever, daemon=True).start()
def call(path, body=None, tok=None, raw=None, ctype='application/json'):
    d = raw if raw is not None else (None if body is None else json.dumps(body).encode())
    r = urllib.request.Request(B + path, d, {'Content-Type': ctype, **({'Authorization': 'Bearer ' + tok} if tok else {})})
    try:
        with urllib.request.urlopen(r) as x: return x.status, json.load(x)
    except urllib.error.HTTPError as e: return e.code, json.load(e)
def room(seed, dx=0, bed=True, hue=0):
    i = Image.new('RGB', (900, 675), (225, 220 - hue, 210)); d = ImageDraw.Draw(i)
    d.rectangle((0, 470, 900, 675), fill=(120, 85 + hue, 60)); d.rectangle((530 + dx, 80, 760 + dx, 280), fill=(90, 150, 210))
    if bed: d.rectangle((80 + dx, 350, 460 + dx, 560), fill=(30, 110, 100))
    for x in range(0, 900, 22): d.line((x, 470, x, 675), fill=(70, 45, 30), width=2)
    r = random.Random(seed)
    for _ in range(300): i.putpixel((r.randrange(900), r.randrange(675)), (r.randrange(256),) * 3)
    return i
def bad(seed):
    i = Image.new('RGB', (900, 675), (30, 120, 40)); ImageDraw.Draw(i).ellipse((200, 100, 700, 600), fill=(240, 230, 60))
    i.putpixel((seed, 0), (seed, 0, 0)); return i
def up(tok, im, expect=200):
    f = io.BytesIO(); im.save(f, 'JPEG', quality=92)
    raw = b'--B\r\nContent-Disposition: form-data; name="file"; filename="a.jpg"\r\nContent-Type: image/jpeg\r\n\r\n' + f.getvalue() + b'\r\n--B--\r\n'
    s, j = call('photos', tok=tok, raw=raw, ctype='multipart/form-data; boundary=B'); assert s == expect, (s, j)
    return j.get('photo')
def login(mail):
    s, j = call('auth/code', {'email': mail}); assert s == 200, j
    code = re.findall(re.escape(mail) + r'\|ASLIDA kodi: (\d{6})', open(data + '/mail.log', encoding='utf8').read())[-1]
    wrong = '111111' if code != '111111' else '222222'
    s, j = call('auth/verify', {'email': mail, 'code': wrong}); assert s == 422 and '4' in j['error'], j
    s, j = call('auth/verify', {'email': mail, 'code': code}); assert s == 200, j
    return j['token'], j['state']
def ok(r, code=200):
    assert r[0] == code, r
    return r[1]
C = ['Kirish', 'Yotoqxona', 'Oshxona', 'Hojatxona', 'Hovli']
find = lambda st, i: next((p for p in st['places'] if p['id'] == i), None)
try:
    for _ in range(50):
        try: ok(call('health')); break
        except urllib.error.URLError: time.sleep(.1)
    st = ok(call('state'))['state']
    assert len(st['places']) == 4 and not st['tasks'] and st['email'] is None and 'qr' not in st['places'][0]
    adm, s = login('admin@example.com'); assert s['roles'] == ['guest', 'owner', 'admin'] and len(s['places']) == 7 and len(s['tasks']) == 5
    own, s = login('ali@example.com'); assert s['roles'] == ['guest', 'owner'] and not s['tasks']
    g1, _ = login('guest.a@example.com'); g2, _ = login('vali@example.com'); st2, _ = login('jasur@example.com')
    # 5 xato -> blok
    ok(call('auth/code', {'email': 'x@example.com'}))
    for i in range(5): r = call('auth/verify', {'email': 'x@example.com', 'code': '000000'})
    ok(r, 429); ok(call('auth/code', {'email': 'x@example.com'}), 429)
    ok(call('auth/code', {'email': 'a@b.com\r\nBcc: z@z.uz'}), 422)
    # joy qo'shish
    P = dict(name='Sinov dacha', type='Dacha', addr='Chorvoq', price=500000, guests=5, rooms=2, desc='', am=['Wi-Fi', 'yolgon'], lat=41.6, lng=69.97, phone='+998 90 123 45 67')
    ok(call('places', P), 401); ok(call('places', P, own), 422)
    base = {c: up(own, room(i, hue=i * 12)) for i, c in enumerate(C)}
    ok(call('places', {**P, 'base': base}, g1), 422)  # begona rasm
    s = ok(call('places', {**P, 'base': base}, own))['state']; pid = s['places'][0]['id']; p = find(s, pid)
    assert p['st'] == 'moderation' and p['mine'] and p['am'] == ['Wi-Fi']
    img = urllib.request.urlopen(p['base']['Hovli']).read(); assert Image.open(io.BytesIO(img)).size == (900, 675)
    assert not find(ok(call('state'))['state'], pid)
    ok(call(f'places/{pid}/rate', {}, own), 503)  # kalit yo'q
    open(data + '/ai.key', 'w').write('sinov-kalit\n')
    ok(call(f'places/{pid}/rate', {}, g1), 403)
    Claude.mode = 'refusal'; ok(call(f'places/{pid}/rate', {}, own), 503)
    Claude.mode = 'ok'; Claude.score = 55; p = find(ok(call(f'places/{pid}/rate', {}, own))['state'], pid)
    assert p['st'] == 'returned' and p['why'] == 'AI bali 55. Yotoqxona: Stul yo‘q.', p
    ok(call(f'places/{pid}/resubmit', {}, own), 422); Claude.score = 88
    b2 = {c: up(own, room(20 + i, hue=i * 12)) for i, c in enumerate(C)}
    p = find(ok(call(f'places/{pid}/resubmit', {'base': b2}, own))['state'], pid); assert p['st'] == 'moderation' and p['score'] is None and 'ai' not in p
    base = b2; p = find(ok(call(f'places/{pid}/rate', {}, own))['state'], pid)
    assert p['st'] == 'active' and p['due'] and p['score'] == 88 and p['ai'] == {'s': 88, 'by': [88] * 5, 'i': ['Yotoqxona: Stul yo‘q'], 'n': 'Joyida.'}, p
    n = len(Claude.seen); ok(call(f'places/{pid}/rate', {}, own)); assert len(Claude.seen) == n
    assert len([b for b in Claude.seen[-1]['messages'][0]['content'] if b['type'] == 'image']) == 5
    ok(call(f'places/{pid}/approve', {}, own), 403); ok(call(f'places/{pid}/approve', {}, adm), 409)
    # AI qaytargan joyni admin qabul qila oladi
    Claude.score = 30; s = ok(call('places', {**P, 'name': 'Ikkinchi', 'base': {c: up(own, room(300 + i, hue=i * 9)) for i, c in enumerate(C)}}, own))['state']; pid2 = s['places'][0]['id']
    assert find(ok(call(f'places/{pid2}/rate', {}, own))['state'], pid2)['st'] == 'returned'; assert not find(ok(call('state'))['state'], pid2)
    assert find(ok(call(f'places/{pid2}/approve', {}, adm))['state'], pid2)['st'] == 'active'
    assert find(ok(call('state'))['state'], pid)
    # tekshiruv
    up(own, room(0), 409)  # o'sha rasm qayta
    def check(mk):
        return ok(call(f'places/{pid}/checks', {'shots': {c: up(own, mk(i)) for i, c in enumerate(C)}}, own))
    ok(call(f'places/{pid}/checks', {'shots': base}, own), 422); ok(call(f'places/{pid}/checks', {}, g1), 403)
    assert 'ai' not in find(ok(call('state'))['state'], pid)
    Claude.score = 61; r = check(lambda i: room(50 + i, dx=9, hue=i * 12)); assert r['report']['score'] == 61 and r['report']['ai'] and r['report']['note'] == 'Joyida.'
    assert find(r['state'], pid)['st'] == 'warning' and find(r['state'], pid)['checks'][0]['n'] == 'Yotoqxona: Stul yo‘q.'
    assert len([b for b in Claude.seen[-1]['messages'][0]['content'] if b['type'] == 'image']) == 10
    Claude.score = 95; assert find(check(lambda i: room(60 + i, dx=5, hue=i * 12))['state'], pid)['st'] == 'active'
    Claude.mode = 'busy'  # AI ishlamasa, oddiy solishtirish
    ok(call(f'places/{pid}/left', {}, own))
    r = check(lambda i: room(100 + i, dx=12, hue=i * 12)); print('yaxshi', r['report']['by']); assert r['report']['score'] >= 70
    assert find(r['state'], pid)['st'] == 'active' and find(r['state'], pid)['left'] is None
    t0 = time.time(); r = check(lambda i: bad(i + 1)); print('yomon', r['report']['by'], round(time.time() - t0, 1), 's'); assert r['report']['score'] < 40 and find(r['state'], pid)['st'] == 'hidden'
    # apellyatsiya, xodim
    s = ok(call('staff', {'email': 'jasur@example.com', 'name': 'Jasur T.'}, adm))['state']; assert s['staff'] == ['Jasur T.']
    ok(call('staff', {'email': 'ali@example.com', 'name': 'Ali'}, own), 403)
    ok(call(f'places/{pid}/appeal', {'text': 'Devor bo‘yalgan'}, own))
    s = ok(call('state', tok=st2))['state']; assert len(s['tasks']) == 1 and s['me'] == 'Jasur T.' and find(s, pid)
    t = s['tasks'][0]['id']
    ok(call(f'tasks/{t}/decide', {'result': 'ok', 'why': ''}, own), 403); ok(call(f'tasks/{t}/decide', {'result': 'fix', 'why': ''}, st2), 422)
    ok(call(f'tasks/{t}/decide', {'result': 'ok', 'why': ''}, st2))
    # baho
    qr = find(ok(call('state', tok=own))['state'], pid)['qr']
    assert 'qr' not in find(ok(call('state', tok=g1))['state'], pid)
    ok(call(f'places/{pid}/review', {'stars': 5}, g1), 403); ok(call('visit', {'place': pid, 'qr': f'aslida:joy:{pid}'}, g1), 422); ok(call('visit', {'place': pid, 'qr': qr}, own), 403)
    assert pid in ok(call('visit', {'place': pid, 'qr': qr}, g1))['state']['visits']; ok(call('visit', {'place': pid, 'qr': qr}, g2))
    ok(call(f'places/{pid}/review', {'stars': 5, 'text': 'Zo‘r', 'tags': ['Toza'], 'match': 'Ha', 'photo': up(g1, room(999, hue=48))}, g1))
    ok(call(f'places/{pid}/review', {'stars': 5}, g1), 403); ok(call('visit', {'place': pid, 'qr': qr}, g1), 409)
    s = ok(call(f'places/{pid}/review', {'stars': 1, 'text': 'Yomon'}, g2))['state']; p = find(s, pid)
    assert p['st'] == 'checking' and p['rev'][0]['s'] == 1 and 'uid' not in p['rev'][0] and p['checks'][0]['by'] == 'guest'
    s = ok(call(f'places/{pid}/reply', {'review': p['rev'][0]['id'], 'text': 'Uzr'}, own))['state']; assert find(s, pid)['rev'][0]['r'] == 'Uzr'
    s = ok(call('state', tok=st2))['state']; t = [x for x in s['tasks'] if not x['c']][0]; ok(call(f"tasks/{t['id']}/decide", {'result': 'out', 'why': 'Eski'}, st2))
    assert not find(ok(call('state'))['state'], pid)
    s = ok(call('places/chorvoq/save', {'on': True}, g1))['state']; assert s['saved'] == ['chorvoq']
    ok(call('places/chorvoq/complaint', {'why': 'Firibgarlik'}, g1)); ok(call('places/chorvoq/complaint', {'why': 'Firibgarlik'}, g1), 429)
    s = ok(call('samples/clear', {}, adm))['state']; assert all(x['id'] in (pid, pid2) for x in s['places'])
    ok(call('logout', {}, g1)); ok(call('places/x/save', {}, g1), 401); ok(call('yoq', {}, adm), 404)
    print('HAMMASI O‘TDI')
finally:
    srv.terminate(); srv.wait()
    print([l for l in open(data + '/err', errors='replace') if 'ASLIDA:' in l or 'Warning' in l or 'Deprecated' in l or 'Fatal' in l][:10]); shutil.rmtree(data, ignore_errors=True)
