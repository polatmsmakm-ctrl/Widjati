"""يولّد Shared/Ayat.swift من quran.json (الاستخدام: python3 tools/make_ayat.py path/to/quran.json)"""
import json, sys
q = json.load(open(sys.argv[1]))['surahs']
refs = "94:5 94:6 2:152 13:28 14:7 20:114 93:5 93:11 55:60 2:153 3:139 16:128 29:69 40:60 50:16 3:8 2:201 25:74 14:40 14:41 20:25 23:118 1:5 1:6 99:7 33:41 33:56 2:45 3:200 51:22 51:56 67:1 87:1 93:3 93:4 94:7 103:3 108:1 112:1 21:107 24:56 7:56 15:49 15:98 17:9 6:17 10:62 47:7 26:80 26:62 30:17 11:115 73:8 52:48 41:34 49:10 17:24 20:46 21:83 28:16 59:18".split()
rows = []
for r in refs:
    a, b = map(int, r.split(':'))
    s = q[a - 1]
    assert s['n'] == a
    t = s['a'][b - 1]
    if len(t) <= 175:
        rows.append((t, s['name'], b))
with open('Shared/Ayat.swift', 'w') as f:
    f.write('// مولّد من نص القرآن (quran-json 3.1.2، CC-BY-4.0) بـ tools/make_ayat.py. لا يُعدّل يدوياً.\n')
    f.write('struct Ayah {\n    let text: String\n    let surah: String\n    let number: Int\n    var ref: String { "\\(surah): \\(number)" }\n\n    static let all: [Ayah] = [\n')
    for t, n, b in rows:
        f.write(f'        Ayah(text: {json.dumps(t, ensure_ascii=False)}, surah: {json.dumps(n, ensure_ascii=False)}, number: {b}),\n')
    f.write('    ]\n}\n')
print(len(rows))
