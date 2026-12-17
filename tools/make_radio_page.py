"""The page to listen to all of Energy FM: assets/audio/originals/energy_fm.html. Run install_radio_voices.py first."""
import html, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
said = dict(re.findall(r'^\t"((?:[^"\\]|\\.)*)": \["(\w+)"', (ROOT / "scripts/road/radio_voices.gd").read_text(encoding="utf-8"), re.M))
g = (ROOT / "scripts/road/radio_lines.gd").read_text(encoding="utf-8")
q, n = r'"((?:[^"\\]|\\.)*)"', g.index("const NEWS")
talk = [re.findall(q, l) for l in re.search(r'"energy": \[(.*?)\n\t\]', g[:n], re.S).group(1).split("\n") if l.strip()[:1] == "["]
news = [re.findall(q, r) for r in re.findall(r'"energy", \[(.*?)\]\]', g[n:])]
out, k = "", 0
for title, items in [("Jokes", talk), ("News about the player", news)]:
    out += f"<h2>{title}</h2>"
    for i in items:
        k += 1
        name = said[" / ".join(i)]
        out += (f'<div class="b"><p>{k}. {html.escape(" ".join(i), False)}</p><audio controls preload="none" src="../radio/{name}.ogg"></audio>'
                f'<a href="voices/radio_energy/{name}.mp3" target="_blank">clean</a></div>')
(ROOT / "assets/audio/originals/energy_fm.html").write_text('''<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Energy FM</title><style>
body{background:#1d1a26;color:#eee8dc;font:16px/1.45 Georgia,serif;max-width:680px;margin:0 auto;padding:32px 20px 70px}h1{font-size:28px;margin:0;color:#f2cc59}h2{font-size:18px;color:#d9b45b;margin:30px 0 4px}
.b{display:grid;grid-template-columns:1fr auto;gap:4px 12px;align-items:center;padding:10px;border-top:1px solid #3a3449}.b p{grid-column:1/-1;margin:0}.b.on{background:#2e2940}audio{width:100%;height:36px}a{color:#b9aed6;font-size:14px}
button{font:inherit;background:#4b5b3c;color:inherit;border:0;border-radius:4px;padding:8px 20px;margin-top:14px;cursor:pointer}button:hover{filter:brightness(1.2)}button:focus-visible,a:focus-visible{outline:2px solid #f2cc59}</style>
<h1>Energy FM</h1><p>All ''' + str(k) + ''' bits, the way the car radio plays them.</p><button>Play all</button>''' + out + '''<script>
const a=[...document.querySelectorAll('audio')],b=document.querySelector('button');let all=false;
const label=()=>b.textContent=all?'Stop':'Play all';
b.onclick=()=>{all=!all;label();a.forEach(x=>x.pause());if(all){a[0].currentTime=0;a[0].play()}};
a.forEach((x,i)=>{x.onplay=()=>{a.forEach(y=>y!==x&&y.pause());document.querySelectorAll('.on').forEach(e=>e.classList.remove('on'));x.parentNode.classList.add('on');if(all)x.parentNode.scrollIntoView({block:'center',behavior:'smooth'})};
x.onended=()=>{if(!all)return;if(a[i+1])setTimeout(()=>{if(all){a[i+1].currentTime=0;a[i+1].play()}},700);else{all=false;label()}}});
</script></html>''', encoding="utf-8")
print(k, "bits")
