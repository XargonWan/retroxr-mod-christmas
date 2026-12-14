"""Bake the public-domain motifs as mono Godot resources, with optional WAV previews."""
import argparse
import base64
import math
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 24000
# Seconds per beat, MIDI pitch and onset in beats. Only short instrumental phrases.
MOTIFS = {
    "jingle_bells": (.145, [(76,0),(76,1),(76,2),(76,4),(76,5),(76,6),(76,8),(79,9)]),
    "silent_night": (.24, [(79,0),(81,1.5),(79,2),(76,3)]),
    "deck_the_halls": (.18, [(79,0),(78,1.5),(76,2),(74,3),(72,4),(74,5),(76,6)]),
    "we_wish_you": (.176, [(72,0),(77,1),(77,2),(79,2.5),(77,3),(76,3.5),(74,4),(74,5)]),
    "o_christmas_tree": (.20, [(72,0),(77,1),(77,1.5),(77,3),(79,4),(81,4.5),(81,5)]),
}


def synthesize(beat, notes):
    samples = [0.] * round((notes[-1][1]*beat + .52)*RATE)
    for index, (pitch, onset) in enumerate(notes):
        start = round(onset*beat*RATE)
        hz = 440 * 2**((pitch-69)/12)
        # A pair of slightly detuned bells, with fast metallic overtones.
        for i in range(min(len(samples)-start, int(.65*RATE))):
            t = i/RATE
            phase = math.tau*t*hz
            tone = math.sin(phase) + .36*math.sin(phase*1.004)
            ring = .38*math.sin(phase*2.013) + .21*math.sin(phase*2.72)
            strike = sum(math.sin(phase*r) for r in (3.81,4.16,5.29,6.37))
            note = tone*math.exp(-7*t) + ring*math.exp(-12*t) + .12*strike*math.exp(-32*t)
            samples[start+i] += note*min(1,t*650)*(1 if index%3 == 0 else .84)
    gain = 24000/max(map(abs,samples))
    pcm = [round(x*gain*min(1,(len(samples)-i)/800)) for i,x in enumerate(samples)]
    return struct.pack(f"<{len(pcm)}h", *pcm)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    clips = []
    for name, phrase in MOTIFS.items():
        raw = synthesize(*phrase)
        clips.append(raw)
        path = ROOT/"audio"/(name+".tres")
        data = ('[gd_resource type="AudioStreamWAV" format=4]\n\n[resource]\n'
                f'format = 1\nmix_rate = {RATE}\ndata = PackedByteArray("{base64.b64encode(raw).decode()}")\n')
        if args.check:
            if path.read_text() != data:
                raise SystemExit(f"Unexpected audio for {name}")
        else:
            path.write_text(data)
    if args.preview:
        with wave.open(str(args.preview), "wb") as track:
            track.setparams((1, 2, RATE, 0, "NONE", ""))
            track.writeframes(bytes(RATE//2).join(clips))


if __name__ == "__main__":
    main()
