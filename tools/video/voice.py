"""Narráció az ElevenLabsszel: a shots.mjs szövegeit mondja fel, szavankénti időzítéssel.
   python3 tools/video/voice.py KIMENET 6 7 h1       (list: az elérhető hangok)
A kulcsot a hálózati proxy teszi a kérésbe; helyi futtatáshoz ELEVENLABS_API_KEY környezeti változó.
A kész hang KIMENET/voice-N.mp3, az időzítés voice-N.json; meglévő hangot csak törlés után mond fel újra."""
import base64, json, os, pathlib, subprocess, sys, urllib.error, urllib.request

API = "https://api.elevenlabs.io/v1/"
VOICE, MODEL = os.environ.get("VOICE", "JBFqnCBsd6RMkjVDRZzb"), os.environ.get("MODEL", "eleven_multilingual_v2")


def call(path, body=None):
    q = urllib.request.Request(API + path, json.dumps(body).encode() if body else None, {"Content-Type": "application/json", "xi-api-key": os.environ.get("ELEVENLABS_API_KEY", "proxy")})
    try:
        return json.load(urllib.request.urlopen(q, timeout=120))
    except urllib.error.HTTPError as e:
        sys.exit(f"ElevenLabs {e.code}: {e.read().decode()[:600]}")


if sys.argv[1] == "list":
    for v in call("voices")["voices"]:
        print(v["voice_id"], v["name"], v.get("category"), v.get("labels"))
    sys.exit()
out = pathlib.Path(sys.argv[1])
shots = json.loads(subprocess.check_output(["node", "-e", f"Promise.all(['shots','hamster-shots','parents-shots'].map(f=>import('{pathlib.Path(__file__).parent}/'+f+'.mjs'))).then(m=>console.log(JSON.stringify(Object.fromEntries(m.flatMap(q=>Object.entries(q.SHOTS)).map(([k,l])=>[k,l.map(s=>[s.say??[]].flat().join(' '))])))))"]))
for n in sys.argv[2:]:
    if (out / f"voice-{n}.json").exists():
        continue
    text, spans = "", []
    for say in shots[n]:
        text += "\n\n" if text and say else ""
        spans.append([len(text), len(text) + len(say)])
        text += say
    r = call(f"text-to-speech/{VOICE}/with-timestamps?output_format=mp3_44100_128", {"text": text, "model_id": MODEL, "voice_settings": {"stability": .42, "similarity_boost": .8, "style": .25, "speed": .92}})
    a, words = r["alignment"], []
    assert "".join(a["characters"]) == text, "Az időzítés nem a teljes szöveghez tartozik"
    for k, (i, j) in enumerate(spans):
        while i < j:
            e = i
            while e < j and text[e] != " ":
                e += 1
            words.append([k, text[i:e], a["character_start_times_seconds"][i], a["character_end_times_seconds"][e - 1]])
            i = e + 1
    (out / f"voice-{n}.mp3").write_bytes(base64.b64decode(r["audio_base64"]))
    (out / f"voice-{n}.json").write_text(json.dumps(words))
    print(n, "kész:", round(words[-1][3], 1), "mp,", len(text), "karakter")
