"""Generate FifthPoint's original, short non-musical metallic notification tick.
Requires NumPy and ffmpeg with libvorbis."""
from pathlib import Path
import tempfile, subprocess, wave
import numpy as np
root=Path(__file__).resolve().parents[1]
fs=44100
t=np.arange(int(fs*.19))/fs
n=np.random.default_rng(42).normal(0,1,t.shape)
n=np.concatenate(([0],np.diff(n)))
env=np.minimum(t/.006,1)*np.exp(-t*38)
x=np.int16(np.clip(n*env*.12,-1,1)*32767)
with tempfile.TemporaryDirectory() as work:
    src=Path(work)/'alert.wav'
    with wave.open(str(src),'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(fs); f.writeframes(x.tobytes())
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(src),'-c:a','libvorbis','-q:a','4',str(root/'FifthPoint/sounds/FifthPointAlert.ogg')],check=True)
