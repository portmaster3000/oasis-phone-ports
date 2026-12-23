# MAKES A LAUNCHER'S ANIMATED BOOT from one run recorded on his phone by boot-rec.sh: <name>-raw.mp4 (the phone's own screen recording),
# <name>-audio.raw (what the phone would have played, 48000 Hz stereo 16 bit, from the same run) and <name>-log.txt (clock times of the white
# sync flash and of the first sound block). Finds the flash in the recording, places the sound against it, cuts from just after the flash to
# <end>, and writes: <name>-boot.mp4 (picture + sound in one file), <name>-wide.jpg (one picture at <loop>, the launcher's backdrop) and
# <name>-boot.txt (loop_ms: where the film goes back to when it ends, so the press-start screen keeps moving).
# The recordings are his game from his disc: they go to the app's folder on his phone only, never into an APK, never anywhere else.
# Usage: boot-make.py <name> <end s in the raw recording> <loop-from s in the raw recording> [<start s in the raw recording>]
import subprocess, sys, re, struct, os
FF = 'D:/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe'; B = 'D:/oasis-tools/android/boot/'
name, end, loop = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
raw = subprocess.run([FF, '-loglevel', 'error', '-t', '12', '-i', B + name + '-raw.mp4', '-vf', 'fps=60,scale=16:9,format=gray', '-f', 'rawvideo', '-'], capture_output=True).stdout
means = [sum(raw[i:i + 144]) / 144 for i in range(0, len(raw) - 143, 144)]
white = [i for i, m in enumerate(means) if m > 235]   # 235 of 255: the flash is pure white; the home screen and the logos are far under (printed below)
if not white: sys.exit('no white flash found in the first 12 s; brightest frame %.0f' % max(means))
t_mark = white[0] / 60.0
log = open(B + name + '-log.txt', encoding='utf-8', errors='replace').read()
w_mark = int(re.search(r'OASiSMARK: on (\d+)', log).group(1)); w_audio = int(re.search(r'audio rec: first block at (\d+) ms', log).group(1))
t_audio0 = t_mark + (w_audio - w_mark) / 1000.0        # where the first sound sample sits on the recording's clock
t_start = float(sys.argv[4]) if len(sys.argv) > 4 else (white[-1] + 4) / 60.0   # 4 frames after the flash's last white frame; or a 4th argument: start s in the raw recording (Hit & Run: its films begin after a 30 s legal screen)
skip = t_start - t_audio0
a = open(B + name + '-audio.raw', 'rb').read(); n = len(a) // 4
peak = max(abs(v) for v in struct.unpack('<%dh' % (len(a[:n * 4]) // 2 // 50 * 1), a[:(len(a[:n * 4]) // 2 // 50) * 2])) if n else 0
print('flash at %.3f s (%d white frames), sound starts at %.3f s on the recording, cut %.3f..%.3f, sound skip %.3f s, sound length %.1f s' % (t_mark, len(white), t_audio0, t_start, end, skip, n / 48000.0))
ain = ['-f', 's16le', '-ar', '48000', '-ac', '2']
ain += (['-ss', '%.3f' % skip] if skip >= 0 else ['-itsoffset', '%.3f' % -skip]) + ['-i', B + name + '-audio.raw']
r = subprocess.run([FF, '-loglevel', 'error', '-y', '-ss', '%.3f' % t_start, '-to', '%.3f' % end, '-i', B + name + '-raw.mp4'] + ain +
                   ['-map', '0:v', '-map', '1:a', '-r', '60', '-g', '30', '-c:v', 'libx264', '-crf', '20', '-preset', 'medium', '-pix_fmt', 'yuv420p',
                    '-c:a', 'aac', '-b:a', '192k', '-shortest', '-movflags', '+faststart', B + name + '-boot.mp4'], capture_output=True, text=True)
print(r.stderr[-400:])
subprocess.run([FF, '-loglevel', 'error', '-y', '-ss', '%.3f' % loop, '-i', B + name + '-raw.mp4', '-frames:v', '1', '-q:v', '3', B + name + '-wide.jpg'])
open(B + name + '-boot.txt', 'w').write('loop_ms=%d\n' % round((loop - t_start) * 1000))
print('made', os.path.getsize(B + name + '-boot.mp4') // 1024, 'KB; loop_ms', round((loop - t_start) * 1000))
