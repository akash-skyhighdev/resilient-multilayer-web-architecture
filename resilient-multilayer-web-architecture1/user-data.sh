#!/bin/bash
# Update YUM packages
sudo yum update -y

# Install Python3 and pip
sudo yum install -y python3 python3-pip

# Install Flask, psutil, and Flask-CORS
sudo pip3 install flask psutil Flask-Cors

# Install stress tool via EPEL repository
sudo yum install -y https://dl.fedoraproject.org/pub/epel/epel-release-latest-7.noarch.rpm
sudo yum install -y stress

# Create Flask application
cat << 'EOF' > /home/ec2-user/app.py
from flask import Flask, render_template_string, jsonify
from flask_cors import CORS
import psutil
import subprocess

app = Flask(__name__)
CORS(app)

stress_process = None

@app.route('/')
def index():
    hostname = subprocess.check_output(['hostname']).decode('utf-8').strip()
    return render_template_string("""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>The Multi-Layer Web Architecture - CPU Control</title>
<style>
:root {
--bg: #05050f;
--ink: #f2f2f7;
--muted: #9a9ab0;
--violet: #7c5cff;
--glow: #b388ff;
--line: rgba(140, 120, 255, 0.25);
--brand: #0077B5;
}
* { box-sizing: border-box; }
html, body { margin: 0; min-height: 100%; }
body {
background: var(--bg);
color: var(--ink);
font-family: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
overflow-x: hidden;
}
.page {
min-height: 100vh;
display: flex;
flex-direction: column;
align-items: center;
padding: 40px 20px 28px;
}
.badge {
display: inline-flex;
align-items: center;
gap: 8px;
padding: 6px 14px;
border-radius: 999px;
border: 1px solid var(--line);
background: rgba(124, 92, 255, 0.12);
font-size: 13px;
color: #d6ccff;
}
h1 {
font-size: clamp(32px, 5vw, 56px);
font-weight: 600;
letter-spacing: -1.5px;
margin: 18px 0 10px;
text-align: center;
background: linear-gradient(180deg, #ffffff, #b9b5d6);
-webkit-background-clip: text;
background-clip: text;
color: transparent;
}
.sub {
color: var(--muted);
font-size: 16px;
line-height: 1.6;
text-align: center;
max-width: 680px;
margin: 0;
}
.hero {
position: relative;
width: min(760px, 94vw);
height: 220px;
margin-top: 18px;
}
.hero .arc {
position: absolute;
left: 50%;
bottom: 0;
transform: translateX(-50%);
width: 440px;
height: 220px;
border-radius: 440px 440px 0 0;
background: radial-gradient(ellipse at 50% 100%, #ffffff 0%, #c9a8ff 12%, #7c5cff 30%, rgba(60, 30, 160, 0.3) 55%, transparent 72%);
filter: blur(1.5px) drop-shadow(0 0 28px rgba(124, 92, 255, 0.55));
transition: filter 0.9s ease, transform 0.9s ease;
}
.hero .line {
position: absolute;
left: 50%;
bottom: -18px;
transform: translateX(-50%);
width: 100%;
height: 2px;
background: linear-gradient(90deg, transparent, var(--glow) 30%, #ffffff 50%, var(--glow) 70%, transparent);
box-shadow: 0 0 18px 4px rgba(124, 92, 255, 0.6);
transition: box-shadow 0.9s ease;
}
.hero.boost .arc {
filter: blur(1px) brightness(1.6) saturate(1.3) drop-shadow(0 0 60px rgba(124, 92, 255, 0.85));
transform: translateX(-50%) scale(1.2);
}
.hero.boost .line {
box-shadow: 0 0 40px 12px rgba(179, 136, 255, 0.95);
}
.hero { margin-bottom: 8px; }
.btns {
display: flex;
gap: 18px;
justify-content: center;
flex-wrap: wrap;
margin-top: 26px;
}
.glow-btn {
min-width: 230px;
padding: 15px 26px;
border-radius: 16px;
border: 1px solid rgba(160, 130, 255, 0.45);
background: rgba(18, 16, 38, 0.75);
color: #ffffff;
font: inherit;
font-weight: 600;
font-size: 16px;
cursor: pointer;
box-shadow: 0 0 18px rgba(124, 92, 255, 0.4), inset 0 0 12px rgba(124, 92, 255, 0.15);
transition: box-shadow 0.25s, transform 0.15s, border-color 0.25s;
}
.glow-btn:hover {
box-shadow: 0 0 34px rgba(124, 92, 255, 0.75), inset 0 0 16px rgba(124, 92, 255, 0.25);
border-color: var(--glow);
transform: translateY(-2px);
}
.glow-btn.cancel {
border-color: rgba(120, 120, 150, 0.35);
box-shadow: 0 0 10px rgba(120, 120, 150, 0.2);
}
.glow-btn.cancel:hover {
box-shadow: 0 0 22px rgba(160, 160, 190, 0.35);
border-color: #b9b9d0;
}
.glow-btn:active { transform: scale(0.98); }
.glow-btn:focus-visible { outline: 2px solid var(--glow); outline-offset: 3px; }
.meter-wrap {
width: min(520px, 90vw);
margin-top: 22px;
text-align: center;
}
.status {
display: inline-flex;
align-items: center;
gap: 8px;
font-size: 14px;
color: var(--muted);
}
.dot {
width: 8px;
height: 8px;
border-radius: 50%;
background: #555;
}
.status.active .dot {
background: #33e08a;
box-shadow: 0 0 10px #33e08a;
}
.meter {
height: 8px;
margin: 14px 0 10px;
background: rgba(255, 255, 255, 0.08);
border-radius: 999px;
overflow: hidden;
}
.meter > span {
display: block;
height: 100%;
width: 0%;
border-radius: 999px;
background: linear-gradient(90deg, var(--violet), var(--glow));
box-shadow: 0 0 12px var(--violet);
transition: width 0.6s ease;
}
.cpu-line {
font-size: 13px;
color: var(--muted);
}
.cpu-line strong { color: var(--ink); }
.sub b { color: var(--glow); font-weight: 600; }
.section h2 {
background: linear-gradient(180deg, #ffffff, #b9b5d6);
-webkit-background-clip: text;
background-clip: text;
color: transparent;
filter: drop-shadow(0 0 14px rgba(124, 92, 255, 0.55));
}
.section {
text-align: center;
margin-top: 34px;
}
.stage {
position: relative;
width: min(720px, 92vw);
height: 230px;
margin: 0 auto;
}
.rings {
position: absolute;
left: 50%;
bottom: 0;
transform: translateX(-50%);
width: 860px;
max-width: 100%;
height: 430px;
background: repeating-radial-gradient(circle at 50% 100%, transparent 0 58px, rgba(124, 92, 255, 0.2) 59px 60px);
-webkit-mask-image: linear-gradient(to top, #000 10%, transparent 100%);
mask-image: linear-gradient(to top, #000 10%, transparent 100%);
pointer-events: none;
}
.particles {
position: absolute;
inset: 0;
width: 100%;
height: 100%;
pointer-events: none;
}
.orb {
position: absolute;
left: 50%;
bottom: -6px;
transform: translateX(-50%);
width: 84px;
height: 84px;
border-radius: 50%;
display: grid;
place-items: center;
background: radial-gradient(circle, #b388ff, #5b3fd6 60%, #1b1240);
box-shadow: 0 0 30px rgba(124, 92, 255, 0.6);
transition: box-shadow 0.6s ease;
}
.stage.live .orb {
box-shadow: 0 0 60px 20px rgba(124, 92, 255, 0.8);
}
.orb svg { width: 40px; height: 40px; }
.chip {
display: inline-block;
margin-top: 18px;
padding: 5px 12px;
border-radius: 999px;
border: 1px solid var(--line);
font-size: 12px;
color: #d6ccff;
background: rgba(124, 92, 255, 0.1);
}
.section h2 {
font-size: clamp(28px, 4vw, 42px);
font-weight: 600;
letter-spacing: -1px;
margin: 14px 0 8px;
}
.section p {
color: var(--muted);
font-size: 15px;
line-height: 1.6;
max-width: 560px;
margin: 0 auto;
}
.footer {
margin-top: 30px;
font-size: 13px;
color: var(--muted);
}
.brand { color: var(--brand); font-weight: 700; }
@media (max-width: 600px) {
.hero { height: 170px; }
.hero .arc { width: 300px; height: 160px; border-radius: 300px 300px 0 0; }
.stage { height: 190px; }
}
</style>
</head>
<body onload="updateCpuUsage()">
<main class="page">
<span class="badge">&#10022; New: Live on AWS</span>
<h1>The Resilient Multitier Web Architecture</h1>
<p class="sub">An <b>interactive test application</b> that shows how our main application works, and how it behaves under <b>stress</b> as the load climbs.</p>
<div class="hero" id="hero">
<div class="arc"></div>
<div class="line"></div>
</div>
<div class="btns">
<button class="glow-btn" id="increase-btn" onclick="increaseLoad()">Increase Load</button>
<button class="glow-btn cancel" id="cancel-btn" onclick="cancelLoad()">Cancel Load</button>
</div>
<div class="meter-wrap">
<div class="status" id="load-status">
<span class="dot"></span>
<span id="status-text">Load idle</span>
</div>
<div class="meter">
<span id="cpu-percentage-meter"></span>
</div>
<div class="cpu-line">CPU Usage: <strong id="cpu-value">0.0%</strong> &nbsp;&middot;&nbsp; Hostname: {{ hostname }}</div>
</div>
<section class="section">
<div class="stage" id="stage">
<div class="rings"></div>
<canvas class="particles" id="particles"></canvas>
<div class="orb">
<svg viewBox="0 0 24 24" fill="none" stroke="#ffffff" stroke-width="1.4" stroke-linecap="round">
<circle cx="12" cy="12" r="2.2"/>
<circle cx="6" cy="7" r="1.6"/>
<circle cx="18" cy="7" r="1.6"/>
<circle cx="6" cy="17" r="1.6"/>
<circle cx="18" cy="17" r="1.6"/>
<path d="M7.4 8l3.2 2.6M16.6 8l-3.2 2.6M7.4 16l3.2-2.6M16.6 16l-3.2-2.6"/>
</svg>
</div>
</div>
<span class="chip">Research and reading</span>
<h2>Never lose information</h2>
<p>Explore the resilient multitier web architecture live: watch every tier hold up as the CPU load climbs, then recover the moment you cancel.</p>
</section>
<p class="footer">Powered by <span class="brand">SkyHigh Dev</span></p>
</main>
<script>
const meter = document.getElementById('cpu-percentage-meter');
const cpuValue = document.getElementById('cpu-value');
const statusBox = document.getElementById('load-status');
const statusText = document.getElementById('status-text');
const hero = document.getElementById('hero');
const stage = document.getElementById('stage');
const canvas = document.getElementById('particles');
const ctx = canvas.getContext ? canvas.getContext('2d') : null;
let emitting = false;
let particles = [];
function setStatus(text, active) {
statusText.textContent = text;
statusBox.classList.toggle('active', active);
}
function setLoadMode(on) {
emitting = on;
hero.classList.toggle('boost', on);
stage.classList.toggle('live', on);
}
function resizeCanvas() {
if (!ctx) return;
const r = stage.getBoundingClientRect();
canvas.width = r.width;
canvas.height = r.height;
}
function orbCenter() {
const o = stage.querySelector('.orb').getBoundingClientRect();
const s = stage.getBoundingClientRect();
return { x: o.left - s.left + o.width / 2, y: o.top - s.top + o.height / 2 };
}
function spawnParticles() {
const c = orbCenter();
for (let i = 0; i < 3; i++) {
const angle = -Math.PI / 2 + (Math.random() - 0.5) * Math.PI * 0.9;
const speed = 0.8 + Math.random() * 2.2;
const life = 60 + Math.random() * 70;
particles.push({
x: c.x, y: c.y,
vx: Math.cos(angle) * speed,
vy: Math.sin(angle) * speed,
life: life, max: life,
size: 1 + Math.random() * 2.2,
color: Math.random() < 0.5 ? '#b388ff' : '#ffffff'
});
}
if (particles.length > 600) particles = particles.slice(-600);
}
function frame() {
if (ctx) {
ctx.clearRect(0, 0, canvas.width, canvas.height);
ctx.globalCompositeOperation = 'lighter';
if (emitting) spawnParticles();
particles = particles.filter(p => p.life > 0);
for (const p of particles) {
p.x += p.vx;
p.y += p.vy;
p.vy += 0.005;
p.life--;
ctx.globalAlpha = Math.max(0, p.life / p.max);
ctx.shadowBlur = 18;
ctx.shadowColor = '#8f6bff';
ctx.fillStyle = p.color;
ctx.beginPath();
ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
ctx.fill();
}
ctx.globalAlpha = 1;
ctx.shadowBlur = 0;
}
requestAnimationFrame(frame);
}
function updateCpuUsage() {
fetch('/cpu_percentage')
.then(response => response.json())
.then(data => {
const percentage = Math.min(100, Math.max(0, Number(data.cpu)));
meter.style.width = percentage + '%';
cpuValue.textContent = percentage.toFixed(1) + '%';
})
.catch(() => setStatus('Server se connection nahi ho paa raha', false));
}
function increaseLoad() {
setLoadMode(true);
setStatus('Load chal raha hai', true);
fetch('/increase_load')
.then(response => {
if (!response.ok) throw new Error('failed');
})
.catch(() => {
setLoadMode(false);
setStatus('Load shuru nahi ho paya (stress install check karein)', false);
});
}
function cancelLoad() {
setLoadMode(false);
fetch('/cancel_load')
.then(response => {
if (!response.ok) throw new Error('failed');
setStatus('Load band kar diya gaya', false);
})
.catch(() => setStatus('Load band nahi ho paya', false));
}
window.addEventListener('resize', resizeCanvas);
resizeCanvas();
requestAnimationFrame(frame);
setInterval(updateCpuUsage, 2000);
</script>
</body>
</html>
    """, hostname=hostname)

@app.route('/cpu_percentage')
def cpu_percentage():
    return jsonify(cpu=psutil.cpu_percent(interval=1))

@app.route('/increase_load')
def increase_load():
    global stress_process
    if not stress_process:
        stress_process = subprocess.Popen(['stress', '--cpu', str(psutil.cpu_count())])
    return jsonify(status='Load Increased')

@app.route('/cancel_load')
def cancel_load():
    global stress_process
    if stress_process:
        subprocess.run(['pkill', 'stress'])
        stress_process = None
    return jsonify(status='Load Cancelled')

if __name__ == "__main__":
    app.run(host='0.0.0.0', port=8080)
EOF

# Set the correct permissions
sudo chown ec2-user:ec2-user /home/ec2-user/app.py

# Start the Flask app as ec2-user
sudo -u ec2-user nohup python3 /home/ec2-user/app.py &
