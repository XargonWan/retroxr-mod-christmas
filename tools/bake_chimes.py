"""Render short Christmas phrases with FluidSynth 2.4.4 and TimGM6mb 1.3.
--check verifies the committed PCM without a synth or platform-specific DSP.
"""
import argparse
import base64
import ctypes as ct
import hashlib
import json
from pathlib import Path
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 44100
FONT = Path("/usr/share/sounds/sf2/TimGM6mb.sf2")
# Beat length, glockenspiel (beat, MIDI note, velocity), sleigh bell accents.
MOTIFS = {
    "jingle_bells": (.143, [
        (0,76,105),(1,76,85),(2,76,99),(4,76,103),(5,76,87),(6,76,98),
        (8,76,106),(9,79,99),(10.5,72,93),(11,74,89),(12,76,110)],
        [77,44,68,42,74,43,69,41,76,48,64,41,85]),
    "silent_night": (.283, [
        (0,79,94),(1.5,81,80),(2,79,87),(3,76,98),(4.5,79,91),
        (6,81,79),(6.5,79,84),(7.5,76,98)],
        [60,32,39,56,30,39,55,33]),
    "deck_the_halls": (.185, [
        (0,79,105),(1.5,78,87),(2,76,93),(3,74,89),(4,72,100),
        (5,74,86),(6,76,94),(7,72,102)],
        [74,41,64,44,77,43,61,73]),
    "we_wish_you": (.205, [
        (0,72,87),(1,77,103),(2,77,89),(2.5,79,86),(3,77,98),
        (3.5,76,85),(4,74,99),(5,74,85),(6,79,106)],
        [42,75,47,51,72,45,79]),
    "o_christmas_tree": (.225, [
        (0,72,89),(1,77,104),(1.5,77,87),(3,77,94),(4,79,90),
        (4.5,81,101),(6,81,92),(7,81,90),(8,79,96),(8.5,81,104)],
        [42,74,42,59,68,45,59,70,44]),
}


def synthesize(beat, notes, accents):
    import numpy as np
    lib = ct.CDLL("libfluidsynth.so.3")
    ptr, num, string = ct.c_void_p, ct.c_int, ct.c_char_p

    def api(name, result, *args):
        fn = getattr(lib, name)
        fn.argtypes, fn.restype = args, result
        return fn

    settings = api("new_fluid_settings", ptr)()
    api("fluid_settings_setnum", num, ptr, string, ct.c_double)(settings, b"synth.sample-rate", RATE)
    api("fluid_settings_setint", num, ptr, string, num)(settings, b"synth.chorus.active", 0)
    synth = api("new_fluid_synth", ptr, ptr)(settings)
    try:
        sf = api("fluid_synth_sfload", num, ptr, string, num)(synth, bytes(FONT), 1)
        select = api("fluid_synth_program_select", num, ptr, num, num, num, num)
        for channel, bank, program in [(0, 0, 10), (9, 128, 0)]:
            if sf < 0 or select(synth, channel, sf, bank, program):
                raise RuntimeError("Unable to load TimGM6mb presets")
        on = api("fluid_synth_noteon", num, ptr, num, num, num)
        off = api("fluid_synth_noteoff", num, ptr, num, num)
        render = api("fluid_synth_write_float", num, ptr, num, ptr, num, num, ptr, num, num)
        events = []

        def strike(t, channel, pitch, velocity, duration):
            events.append((round(t*RATE), channel, pitch, velocity))
            events.append((round((t+duration)*RATE), channel, pitch, 0))

        for index, (pos, pitch, velocity) in enumerate(notes):
            duration = .61 if index == len(notes)-1 else beat*.805
            strike(.015+beat*pos, 0, pitch, velocity, round(duration, 3))
        for index, velocity in enumerate(accents):
            strike(.004+beat*index, 9, 83, velocity, .13)
        samples = np.zeros((round((beat*notes[-1][0]+.864)*RATE), 2), np.float32)
        prev = 0
        for t, channel, pitch, velocity in sorted(events)+[(len(samples),0,0,0)]:
            if t > prev:
                addr = samples[prev:].ctypes.data
                if render(synth, t-prev, addr, 0, 2, addr, 1, 2):
                    raise RuntimeError("FluidSynth render failed")
            if t == len(samples):
                break
            if velocity:
                if on(synth, channel, pitch, velocity):
                    raise RuntimeError("Missing note")
            else:
                off(synth, channel, pitch)
            prev = t
    finally:
        api("delete_fluid_synth", None, ptr)(synth)
        api("delete_fluid_settings", None, ptr)(settings)
    mono = samples.mean(axis=1)
    mono[-14000:] *= np.cos(np.linspace(0, np.pi/2, 14000))**2
    mono = mono/np.max(abs(mono))*.84
    return (mono*32767).astype("<i2").tobytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    clips = []
    credits = ROOT/"CREDITS.json"
    data = json.loads(credits.read_text())
    audio = data["assets"]["audio"]
    if not args.check and hashlib.sha256(FONT.read_bytes()).hexdigest() != audio["soundfont_sha256"]:
        raise SystemExit("Unexpected SoundFont version")
    for name, phrase in MOTIFS.items():
        path = ROOT/"audio"/(name+".tres")
        if args.check:
            raw = base64.b64decode(path.read_text().split('PackedByteArray("')[1].split('"')[0], validate=True)
            if hashlib.sha256(raw).hexdigest() != audio["pcm_sha256"][name]:
                raise SystemExit(f"Unexpected audio for {name}")
        else:
            raw = synthesize(*phrase)
            audio["pcm_sha256"][name] = hashlib.sha256(raw).hexdigest()
        clips.append(raw)
        resource = ('[gd_resource type="AudioStreamWAV" format=4]\n\n[resource]\n'
                    f'format = 1\nmix_rate = {RATE}\ndata = PackedByteArray("{base64.b64encode(raw).decode()}")\n')
        if args.check:
            if path.read_text() != resource:
                raise SystemExit(f"Unexpected format for {name}")
        else:
            path.write_text(resource)
    if not args.check:
        credits.write_text(json.dumps(data, indent=2, ensure_ascii=False)+"\n")
    if args.preview:
        with wave.open(str(args.preview), "wb") as track:
            track.setparams((1, 2, RATE, 0, "NONE", ""))
            track.writeframes(bytes(RATE//2).join(clips))


if __name__ == "__main__":
    main()
