"""Build the iPhone screens from ../design-system: index.html, SCREENS.md and screens.json.
Run: python3 build.py          add --png to export png/<id>-<light|dark>.png (needs Google Chrome, macOS)"""
import base64,html as H,json,pathlib,re,subprocess,sys,tempfile
D=pathlib.Path(__file__).resolve().parent; S=D.parent/"design-system"
SH={"go":'<path d="M-60 420H250V322L396 470 250 618V520H-60z" fill="var(--shape)" stroke="var(--shape)" stroke-width="44" stroke-linejoin="round"/>',
"easy":'<path d="M-70 520C20 330 110 330 195 450S370 570 470 360" fill="none" stroke="var(--shape)" stroke-width="124" stroke-linecap="round"/>',
"rest":'<circle cx="268" cy="452" r="232" fill="var(--shape)"/>',
"neutral":'<circle cx="268" cy="452" r="190" fill="none" stroke="var(--shape)" stroke-width="46" stroke-linecap="round" stroke-dasharray="0 74.6"/>'}
ST='<div class="island"></div><div class="status"><span>6:12</span><svg viewBox="0 0 27 14"><rect x="1" y="1" width="22" height="12" rx="4" fill="none" stroke="currentColor" stroke-width="1.6"/><rect x="3.5" y="3.5" width="15" height="7" rx="2" fill="currentColor"/><rect x="24.5" y="5" width="2" height="4" rx="1" fill="currentColor"/></svg></div>'
TICK='<svg class="tick" viewBox="0 0 32 32" aria-hidden="true"><circle cx="16" cy="16" r="16" fill="var(--text)"/><path d="M9.5 16.5l4.5 4.5 8.500-9" fill="none" stroke="var(--bg)" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/></svg>'
BANG='<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="11" fill="var(--text)"/><path d="M12 6v7M12 17v.1" stroke="var(--bg)" stroke-width="3" stroke-linecap="round"/></svg>'
SP='<div class="sp"></div>'
def big(t): return f'<svg class="shape" viewBox="0 0 390 844" preserveAspectRatio="xMidYMin meet" aria-hidden="true">{SH[t]}</svg>'
def date(b=""): return f'<div class="date"><span class="body soft">Wednesday 16 December</span>{b}</div>'
def tabs(i): return f'<div class="tabs"><span class="{"on" if i==0 else ""}">Today</span><span class="{"on" if i==1 else ""}">Week</span></div>'
def btn(x,c=""): return f'<button class="btn {c}">{x}</button>'
def panel(h,b,ch=()): return f'<div class="panel wide"><div class="heading">{h}</div><p class="body">{b}</p>'+('<div class="chips">'+"".join(f'<span class="chip">{x}</span>' for x in ch)+'</div>' if ch else '')+'</div>'
def choices(xs,on,cls,lab=None): return f'<div class="choices {cls}">'+"".join(f'<button class="choice" aria-pressed="{str(i in on).lower()}"'+(f' aria-label="{lab[i]}"' if lab else "")+f'>{x}</button>' for i,x in enumerate(xs))+'</div>'
DN=["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"]
def steps(n,b=""): return f'<div class="steprow"><div class="steps" role="img" aria-label="Step {n} of 3">'+"".join(f'<i class="{"on" if i<n else ""}"></i>' for i in range(3))+f'</div>{b}</div>'
def disp(a,b,c): return f'<h3 class="display">{a}<br>{b}</h3><p class="cheer">{c}</p>'
DEMO='<span class="badge">Demo</span>'
NOTE='<p class="label soft">Experimental guidance, not medical advice.</p>'
def off(d): return f'<div class="day off"><b>{d}</b><i></i></div>'
def run(d,k,l,c="next"): return f'<div class="day"><b>{d}</b><div class="slot {c}"><div><div class="item">{k}</div><div class="label">{l}</div></div>{TICK if c=="done" else ""}</div></div>'
TODAY=f'<div class="day"><b>Today</b><div class="rr slot today go light"><svg class="shape" viewBox="0 220 390 490" aria-hidden="true">{SH["go"]}</svg><div><div class="heading">Go run.</div><div class="label">Easy run, 30 min</div></div></div></div>'
def pick(runs,days): return '<p class="item">How many runs?</p>'+choices("1234567",[runs-1],"days")+'<p class="item gap">Which days work?</p>'+choices("MTWTFSS",days,"days",DN)
GO=("Easy run, 30 min","Your sleep and heart rate variability are both on your side this morning.",["High readiness","Sleep","HRV"])
F=[]
def add(name,theme,html,tickets,covers,cls=""): F.append((f"S-{len(F)+1:02d}",name,theme,html,tickets,covers,cls))
add("Welcome","go",SP+'<h3 class="display brand">Run<br>Ready</h3><p class="cheer">Know if today is a day to run, go easy or rest.</p>'+SP+btn("Use my Health data")+btn("Try the demo","secondary")+'<p class="label soft">The demo uses made-up data and needs no Health access.</p>',"RUN-8, restyle not ticketed","Welcome with the Demo Mode entry")
add("Health access","go",'<h3 class="title">Read your Health data</h3><p class="body">RunReady uses four things from Apple Health. It only reads them, and they stay on your device.</p><div class="panel wide list">'+"".join(f'<div class="item">{x}</div>' for x in ["Heart rate variability","Resting heart rate","Sleep","Running workouts"])+'</div>'+SP+btn("Continue"),"RUN-9, restyle not ticketed","Before the system permission prompt")
add("Onboarding: goal","go",steps(1,DEMO)+'<h3 class="title">What are you running for?</h3>'+choices(["General fitness","Race training","Getting back to running"],[1],"rows")+SP+btn("Next"),"RUN-5, RUN-10","Goal question")
add("Onboarding: your week","go",steps(2)+'<h3 class="title">Let’s fit running into your week.</h3>'+pick(3,[0,2,5])+SP+btn("See my plan"),"RUN-5, RUN-10","Runs per week and available days")
add("Onboarding: correction","go",steps(2)+'<h3 class="title">Let’s fit running into your week.</h3>'+pick(3,[0,2])+f'<div class="notice">{BANG}<span>Pick one more day, or plan 2 runs.</span></div>'+SP+'<button class="btn" disabled>See my plan</button>',"RUN-10","More runs than available days")
add("Onboarding: plan preview","go",steps(3)+'<h3 class="title">Here’s your week.</h3><div>'+run("Mon","Easy run","30 min")+off("Tue")+run("Wed","Easy run","30 min")+off("Thu")+off("Fri")+run("Sat","Long run","40 min")+off("Sun")+'</div>'+SP+btn("Save my plan")+btn("Change answers","secondary"),"RUN-10","Plan preview before saving, when set up on a Monday")
add("Today: Go","go",big("go")+date(DEMO)+disp("Go","run.","You’ve got this.")+SP+panel(*GO)+NOTE+tabs(0),"RUN-8, restyle not ticketed","Ready with Keep, with the Demo badge")
add("Today: Go easy","easy",big("easy")+date()+disp("Go","easy.","Short and relaxed today.")+SP+panel("Easy run, 20 min","You’re a bit short on sleep, so this is shorter than the 30 min you planned.",["Moderate readiness","Sleep"])+NOTE+tabs(0),"RUN-8, restyle not ticketed","Ready with Reduce")
add("Today: Rest","rest",big("rest")+date()+disp("Rest","up.","No run today.")+SP+panel("Skip today’s easy run","Sleep is down and your training load is high. Give your body the day.",["Low readiness","Sleep","Load"])+NOTE+tabs(0),"RUN-8, restyle not ticketed","Ready with Rest")
add("Today: loading","neutral",big("neutral")+date()+disp("One","sec.","Checking your recovery data.")+SP+tabs(0),"RUN-8, restyle not ticketed","Loading")
add("Today: missing data","neutral",big("neutral")+date()+disp("Your","call.","Not enough data for a recommendation.")+SP+panel("Planned: easy run, 30 min","Last night’s sleep is missing. It’s a gap, not a bad sign.",["Missing: sleep"])+NOTE+tabs(0),"RUN-9, restyle not ticketed","Incomplete data, with no readiness category")
add("Today: failed","neutral",date()+SP+'<h3 class="title">That didn’t load.</h3><p class="body">Today’s data couldn’t be loaded.</p>'+btn("Try again")+SP+tabs(0),"RUN-9, restyle not ticketed","Failed, with retry")
add("Today: check Health access","neutral",date()+SP+'<h3 class="title">Check Health access</h3><p class="body">RunReady found no heart rate variability, resting heart rate, sleep or running data. Check in the Health app that RunReady can read them.</p>'+btn("Try again")+SP+tabs(0),"RUN-9, restyle not ticketed","No readable Health data")
add("Today: no plan","neutral",date()+SP+'<h3 class="title">No plan yet</h3><p class="body">Set up your week to get a daily recommendation.</p>'+btn("Plan my week")+SP+tabs(0),"RUN-10","No saved plan")
add("Today: no run planned","neutral",date()+SP+'<h3 class="title">No run planned today</h3><p class="body">Next up is your long run on Saturday, 40 min.</p>'+btn("See my week","secondary")+SP+tabs(0),"RUN-10","Unscheduled day, with no decision")
add("Today: rate your run","go",date()+'<h3 class="title">Run done.</h3><div class="panel wide"><div class="heading">How did it feel?</div><p class="body">Easy run, 30 min</p>'+choices(["Flying","Good","Okay","Heavy","Wrecked"],[],"rows")+'</div>'+SP+btn("Later","secondary")+tabs(0),"RUN-12","Pending rating with five choices")
add("Today: run completed","go",date()+disp("Run","done.","That’s 2 of 3 this week.")+SP+panel("Easy run, 30 min","You said it felt good. Next up is your long run on Saturday.",["Felt good"])+tabs(0),"RUN-12","Completed run after rating")
add("Week","neutral",'<div><div class="date"><h3 class="title">Your week</h3>'+DEMO+'</div><p class="body soft">1 of 3 runs done</p></div><div>'+run("Mon","Easy run","30 min, done","done")+off("Tue")+TODAY+off("Thu")+off("Fri")+run("Sat","Long run","40 min")+off("Sun")+'</div>'+SP+'<div class="two">'+btn("Edit week")+btn("Pause week","secondary")+'</div>'+tabs(1),"RUN-11","Weekly plan and completion")
add("Edit week","neutral",'<h3 class="title">Edit this week</h3><p class="body">Monday’s run is done and stays as it is.</p>'+pick(3,[0,2,6])+SP+btn("Save changes")+btn("Cancel","secondary"),"RUN-11","Availability edit")
add("Today: largest text size","go",big("go")+date()+disp("Go","run.","You’ve got this.")+panel(*GO)+NOTE+tabs(0),"RUN-8, restyle not ticketed","Full scrolled content at the largest accessibility size","ax")
def notice(x): return f'<div class="notice">{BANG}<span>{x}</span></div>'
HEALTH='<h3 class="title">Read your Health data</h3><p class="body">RunReady uses four things from Apple Health. It only reads them, and they stay on your device.</p><div class="panel wide list">'+"".join(f'<div class="item">{x}</div>' for x in ["Heart rate variability","Resting heart rate","Sleep","Running workouts"])+'</div>'
RATE=["Flying","Good","Okay","Heavy","Wrecked"]
def link(x): return f'<a class="link" href="#">{x}</a>'
def off_btn(x): return f'<button class="btn" disabled>{x}</button>'
WEEKHEAD='<h3 class="title">Let’s fit running into your week.</h3>'
DONE=run("Mon","Easy run","30 min, done","done")
add("Health access: requesting","go",HEALTH+SP+off_btn("Waiting for Apple Health"),"RUN-9, restyle not ticketed","System prompt in progress, button disabled")
add("Health access: request failed","go",HEALTH+notice("Health access couldn’t be requested.")+SP+btn("Try again"),"RUN-9, restyle not ticketed","Request failed, with retry")
add("Health access: unavailable","go",HEALTH+notice("Apple Health isn’t available on this device.")+SP+btn("Try again"),"RUN-9, restyle not ticketed","Apple Health unavailable on the device")
add("Today: not enough history","neutral",big("neutral")+date()+disp("Your","call.","Still learning your normal.")+SP+panel("Planned: easy run, 30 min","RunReady needs at least 14 days of history before it can compare.",["Missing: HRV history"])+NOTE+tabs(0),"RUN-9, restyle not ticketed","Missing baseline, with no readiness category")
add("Today: no run left this week","neutral",date()+SP+'<h3 class="title">No run planned today</h3><p class="body">There are no more runs planned this week.</p>'+btn("See my week","secondary")+SP+tabs(0),"RUN-10","Unscheduled day with no next session")
add("Today: edit week link","go",big("go")+'<div class="date"><span class="body soft">Wed 16 Dec</span><span class="ends">'+link("Edit week")+DEMO+'</span></div>'+disp("Go","run.","You’ve got this.")+SP+panel(*GO)+NOTE+tabs(0),"RUN-11","Text link from Today to the week edit, beside the Demo badge")
add("Today: your last rating counted","easy",big("easy")+date()+disp("Go","easy.","Short and relaxed today.")+SP+panel("Easy run, 20 min","Yesterday’s run felt heavy, so this is shorter than the 30 min you planned.",["Moderate readiness","Yesterday felt heavy"])+NOTE+tabs(0),"RUN-12","Recommendation that shows the wellbeing factor")
add("Onboarding: no day selected","go",steps(2)+WEEKHEAD+pick(3,[])+notice("Pick at least one day.")+SP+off_btn("See my plan"),"RUN-10","Correction when no weekday is selected")
add("Onboarding: preview with a shortfall","go",steps(3)+'<h3 class="title">Here’s your week.</h3>'+notice("Only 2 of your 3 runs fit in the days left this week.")+'<div>'+run("Wed","Easy run","30 min")+off("Thu")+off("Fri")+run("Sat","Long run","40 min")+off("Sun")+'</div>'+SP+btn("Save my plan")+btn("Change answers","secondary"),"RUN-10","Fewer days left than runs requested")
add("Onboarding: save failed","go",steps(3)+'<h3 class="title">That didn’t save.</h3><p class="body">Your answers are still here.</p><div class="panel wide list"><div class="item">Race training</div><div class="item">3 runs a week</div><div class="item">Monday, Wednesday, Saturday</div></div>'+SP+btn("Try again")+btn("Change answers","secondary"),"RUN-10","Failed local save with the answers visible")
add("Edit week: no day selected","neutral",'<h3 class="title">Edit this week</h3><p class="body">Monday’s run is done and stays as it is.</p>'+pick(3,[])+notice("Pick at least one day.")+SP+off_btn("Save changes")+btn("Cancel","secondary"),"RUN-11","Correction when no weekday is selected")
add("Edit week: too many runs","neutral",'<h3 class="title">Edit this week</h3><p class="body">Monday’s run is done and stays as it is.</p>'+pick(4,[0,2,5])+notice("Pick one more day, or plan 3 runs.")+SP+off_btn("Save changes")+btn("Cancel","secondary"),"RUN-11","Correction when there are more runs than days")
add("Week: one run doesn’t fit","neutral",'<div><h3 class="title">Your week</h3><p class="body soft">1 of 3 runs done</p></div>'+notice("1 run doesn’t fit in the days left.")+'<div>'+DONE+off("Tue")+off("Today")+off("Thu")+off("Fri")+run("Sat","Long run","40 min")+off("Sun")+'</div>'+SP+'<div class="two">'+btn("Edit week")+btn("Pause week","secondary")+'</div>'+tabs(1),"RUN-11","One unscheduled run")
add("Week: paused","neutral",'<div><h3 class="title">Week paused</h3><p class="body soft">Your usual week is back on Monday.</p></div><div>'+DONE+"".join(off(d) for d in ["Tue","Today","Thu","Fri","Sat","Sun"])+'</div>'+SP+btn("Edit week")+tabs(1),"RUN-11","Remaining runs cleared, finished run kept")
add("New week check-in","neutral",'<h3 class="title">What works this week?</h3><p class="body">These are last week’s answers. Change what’s different.</p>'+pick(3,[0,2,5])+SP+btn("Plan my week")+btn("Skip, keep last week’s","secondary"),"RUN-11","New-week availability check-in with skip")
add("Today: rate yesterday’s run","easy",big("easy")+date()+disp("Go","easy.","Short and relaxed today.")+'<div class="gapbig"></div>'+panel("Easy run, 20 min","You’re a bit short on sleep, so this is shorter than the 30 min you planned.",["Moderate readiness","Sleep"])+'<div class="panel wide"><div class="date"><span class="item">How was yesterday’s run?</span>'+link("Later")+'</div>'+choices(RATE,[],"grid3")+'</div>'+NOTE+tabs(0),"RUN-12","Yesterday’s unrated run beside today’s decision. The screen scrolls","tall")
add("Today: run completed, not rated","go",date()+disp("Run","done.","That’s 2 of 3 this week.")+SP+panel("Easy run, 30 min","Next up is your long run on Saturday.")+btn("Rate this run")+tabs(0),"RUN-12","Completed run after choosing Later")
add("Today: rating save failed","go",date()+'<h3 class="title">Run done.</h3>'+notice("That didn’t save. Pick again.")+'<div class="panel wide"><div class="heading">How did it feel?</div><div class="gap"></div>'+choices(RATE,[],"rows")+'</div>'+SP+btn("Later","secondary")+tabs(0),"RUN-12","Failed rating save, run still pending")
add("Today: rate your run, largest text size","go",date()+'<h3 class="title">Run done.</h3><div class="panel wide"><div class="heading">How did it feel?</div><p class="body">Easy run, 30 min</p>'+choices(RATE,[],"rows")+'</div>'+btn("Later","secondary")+tabs(0),"RUN-12","Full scrolled rating card at the largest accessibility size","ax")
CSS='''
body{margin:0;color:var(--foreground,#1E1A17);font:500 15px/1.5 var(--font-sans,system-ui,sans-serif)}
main{max-width:1400px;margin:0 auto;padding:8px 0 24px}main>h1{font-size:28px;margin:0}main>p{margin:4px 0 20px;max-width:65ch}
.set{margin:0 0 34px}.set h2{font-size:17px;margin:0 0 12px;text-align:center}.pairs{display:flex;flex-wrap:wrap;gap:26px 28px;justify-content:center}
.phone{zoom:.8;width:390px;height:844px;border-radius:54px;box-shadow:0 0 0 9px #0c0b0e;display:flex;flex-direction:column;gap:14px;padding:72px 24px 22px}
.phone>*{flex:none}.phone .sp{flex:1}.phone .wide{margin:0 -8px}
.phone .island{position:absolute;top:12px;left:135px;width:120px;height:35px;border-radius:20px;background:#000}
.phone .status{position:absolute;top:17px;left:40px;right:34px;display:flex;justify-content:space-between;font:800 16px ui-rounded,"SF Pro Rounded","Nunito",sans-serif}.status svg{height:14px;margin-top:4px}
.date{display:flex;justify-content:space-between;align-items:center;min-height:30px}
.phone .display{margin:-8px 0 0 -3px}.phone .brand{font-size:104px}
.steps{display:flex;gap:6px}.steps i{flex:1;height:6px;border-radius:3px;background:var(--line);opacity:.55}.steps .on{background:var(--text);opacity:1}
.steprow{display:flex;gap:14px;align-items:center}.steprow .steps{flex:1}.ends{display:flex;gap:4px;align-items:center}
.tall{height:auto}.gapbig{height:60px}.grid3{flex-wrap:wrap;margin-top:8px}.grid3 .choice{flex:1 0 30%;min-height:48px;font:var(--t-item);font-family:inherit;border-radius:15px}
.list{display:grid;gap:14px}.gap{margin-top:8px}.two{display:flex;gap:12px}.two .btn{font-size:18px}
.phone .day{margin:5px 0}
.ax{height:auto;--t-title:900 66px/1.05 ui-rounded,"SF Pro Rounded","Nunito",sans-serif;--t-button:800 55px/1.15 ui-rounded,"SF Pro Rounded","Nunito",sans-serif;--t-cheer:700 56px/1.15 ui-rounded,"SF Pro Rounded","Nunito",sans-serif;--t-heading:900 58px/1.05 ui-rounded,"SF Pro Rounded","Nunito",sans-serif;--t-body:600 53px/1.2 ui-rounded,"SF Pro Rounded","Nunito",sans-serif;--t-label:700 49px/1.15 ui-rounded,"SF Pro Rounded","Nunito",sans-serif}
.ax .choice{padding:16px 18px}.ax .btn{padding:16px}
.ax .chip{border-radius:32px;padding:10px 18px}
'''
font=base64.b64encode((S/"nunito-standin.woff2").read_bytes()).decode()
def ph(f,n): return f'<div class="rr phone {f[2]} {n} {f[6]}" data-id="{f[0]}-{n}">{f[3].replace("</svg>","</svg>"+ST,1) if f[3].startswith("<svg") else ST+f[3]}</div>'
body="".join(f'<section class="set"><h2>{f[0]} {f[1]}</h2><div class="pairs">{ph(f,"light")}{ph(f,"dark")}</div></section>' for f in F)
html=f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>RunReady screens</title><style>@font-face{{font-family:"Nunito";font-weight:500 900;src:url(data:font/woff2;base64,{font}) format("woff2")}}\n{(S/"tokens.css").read_text()}{(S/"components.css").read_text()}{CSS}</style></head><body><main><h1>RunReady screens</h1><p>Approved iPhone screens for RUN-17, in light and dark. All data is synthetic.</p>{body}</main></body></html>'
html=re.sub(r"(\d+) min\b","\\1\u00a0min",html)
(D/"index.html").write_text(html)
KNOWN=[("notice","notice"),("panel","panel"),("chip","chip"),("badge","badge"),("btn","button"),("btn secondary","button.secondary"),("choice","choice"),("day","day"),("btn\" disabled","button (disabled)"),("link","link"),("tabs","tabs"),("display","display headline"),("shape","background shape")]
def slug(x): return re.sub(r"[^a-z0-9]+","-",x.lower().replace("’","")).strip("-")
def copy(h):
    h=re.sub(r"<svg.*?</svg>","",h,flags=re.S)
    h=re.sub(r"(</span>|</b>|<br>)(?=[^<])",r"\1 ",h)
    out=[]
    for t in re.split(r"</?(?:div|p|h3|button|span|a|b|i)\b[^>]*>",h.replace("<br>"," ")):
        t=re.sub(r"\s+"," ",H.unescape(re.sub("<[^>]+>","",t))).strip()
        if t and t not in ("Today","Week") and not re.fullmatch(r"[1-7MTWFS]",t): out.append(t)
    return out
J=[]
for f in F:
    cl=" ".join(re.findall(r'class="([^"]*)"',f[3]))
    J.append({"id":f[0],"name":f[1],"theme":f[2],"covers":f[5],"ticket":f[4],"components":[n for c,n in KNOWN if (f'class="{c}' in f[3] or f' {c} ' in f' {cl} ')],"copy":copy(f[3]),"png":{m:f"png/{f[0]}-{m}.png" for m in ("light","dark")}})
(D/"screens.json").write_text(json.dumps({"description":"Generated by build.py. Copy is top to bottom, without tabs or day and number keys.","screens":J},indent=2,ensure_ascii=False)+"\n")
(D/"SCREENS.md").write_text("# Screen index\n\nGenerated by `build.py`. IDs are stable: never renumber them, add new screens at the end. Exact copy and components are in `screens.json`. Theme names match `../design-system/tokens.json`.\n\n| ID | Screen | Covers | Theme | Ticket | Frames |\n| --- | --- | --- | --- | --- | --- |\n"+"".join(f"| {f[0]} | {f[1]} | {f[5]} | {f[2]} | {f[4]} | [light](png/{f[0]}-light.png), [dark](png/{f[0]}-dark.png) |\n" for f in F))
print(len(F),"screens")
if "--png" in sys.argv:
    chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    sheet=html.replace("</style>",".set{display:contents}.set h2,main>h1,main>p{display:none}main,.pairs{display:contents}body{display:flex;flex-wrap:wrap;gap:20px;padding:20px;align-items:flex-start;width:4140px}.phone{zoom:1;border-radius:0;box-shadow:none}</style>",1).replace("</main>","</main><script>document.fonts.ready.then(()=>{document.title='R:'+[...document.querySelectorAll('.phone')].map(p=>{const r=p.getBoundingClientRect();return [p.dataset.id,r.x,r.y,r.width,Math.ceil(r.height),p.scrollWidth>p.clientWidth||p.scrollHeight>p.clientHeight+1?'OVERFLOW':''].join(',')}).join(';')})</script>",1)
    with tempfile.TemporaryDirectory() as t:
        t=pathlib.Path(t); (t/"s.html").write_text(sheet)
        run_=lambda *a: subprocess.run([chrome,"--headless=new","--disable-gpu",f"--user-data-dir={t/'c'}","--window-size=4200,14000","--virtual-time-budget=4000",*a,(t/"s.html").as_uri()],capture_output=True,text=True,check=True).stdout
        rects=re.search(r"<title>R:([^<]*)",run_("--dump-dom")).group(1).split(";")
        run_(f"--screenshot={t/'s.png'}"); (D/"png").mkdir(exist_ok=True)
        for q in rects:
            i,x,y,w,h,o=q.split(",")
            if o: print("OVERFLOW",i)
            subprocess.run(["sips","-c",h,w,"--cropOffset",str(int(float(y))),str(int(float(x))),str(t/"s.png"),"-o",str(D/"png"/f"{i}.png")],capture_output=True,check=True)
        print(len(rects),"frames exported")
