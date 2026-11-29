"""data/fish/*.tres dosyalarini uretir.

Elle .tres yazmak yazim hatasina cok acik; tablo burada dursun.
Dengeyi degistirmek icin asagidaki FISH tablosunu duzenle ve tekrar calistir:
    python tools/gen_fish.py
Godot editorunde tek tek de duzenleyebilirsin, ama o zaman bu script
uzerine yazar - biri ya da digeri.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "fish")
os.makedirs(OUT, exist_ok=True)

SMOOTH, MIXED, SINKER, FLOATER, DARTER = range(5)
MORNING, DAY, EVENING, NIGHT = range(4)

FISH = [
    dict(
        id="kizilkanat", name="Kizilkanat", diff=8, beh=FLOATER,
        lo=10.0, hi=26.0, value=12, weight=3.0,
        times=[MORNING, DAY, EVENING, NIGHT], cast=0.0,
        note="Ilk tuttugun balik bu olacak, benimki de oyleydi. Kucumseme; "
             "bir cocugu balikci yapan balik en buyugu degil, ilkidir.",
    ),
    dict(
        id="sazan", name="Sazan", diff=22, beh=SMOOTH,
        lo=24.0, hi=68.0, value=30, weight=2.2,
        times=[MORNING, DAY, EVENING, NIGHT], cast=0.0,
        note="Sabirli baliktir sazan. Acele edenin oltasina gelmez. "
             "Baban da hic tutamadi, hep acelesi vardi.",
    ),
    dict(
        id="levrek", name="Tatlisu Levregi", diff=35, beh=MIXED,
        lo=15.0, hi=42.0, value=28, weight=1.8,
        times=[MORNING, DAY, EVENING], cast=0.15,
        note="Dikenlerine dikkat et. Elimdeki su izi goruyor musun? "
             "Elli yil once bir levrek, bir de benim inadim.",
    ),
    dict(
        id="alabalik", name="Alabalik", diff=48, beh=DARTER,
        lo=20.0, hi=52.0, value=45, weight=1.4,
        times=[MORNING, EVENING], cast=0.30,
        note="Suyun en hizlisi. Safakta ve aksamustu cikar. "
             "Yakalayinca bagirma, gol duyar.",
    ),
    dict(
        id="yilanbaligi", name="Yilan Baligi", diff=58, beh=SINKER,
        lo=30.0, hi=92.0, value=60, weight=0.8,
        times=[NIGHT], cast=0.35,
        note="Gece baligi. Eline aldiginda kaygan gelir, birakma. "
             "Hayatta da oyle seyler var.",
    ),
    dict(
        id="yayin", name="Yayin", diff=66, beh=SINKER,
        lo=40.0, hi=118.0, value=70, weight=0.9,
        times=[EVENING, NIGHT], cast=0.45,
        note="Dipte yatar, bekler. Ben de bir gece onu beklerken "
             "anneannenle tanistim. Ikisi de sabir istedi.",
    ),
    dict(
        id="turna", name="Turna", diff=78, beh=DARTER,
        lo=35.0, hi=102.0, value=85, weight=0.7,
        times=[DAY, EVENING], cast=0.50,
        note="Golun kurdu. Kucuk baliklari o yer, oltani da koparir. "
             "Saglam misina al, sonra konusuruz.",
    ),
    dict(
        id="ayisigi", name="Ay Isigi Sazani", diff=95, beh=DARTER,
        lo=50.0, hi=110.0, value=300, weight=0.12,
        times=[NIGHT], cast=0.75,
        note="Omrumde bir kez gordum, tutamadim. Dolunayda, golun tam "
             "ortasinda. Belki sen tutarsin. Umarim tutarsin.",
    ),
]

TEMPLATE = '''[gd_resource type="Resource" script_class="FishData" load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/fish_data.gd" id="1_script"]
[ext_resource type="Texture2D" path="res://assets/sprites/fish/{id}.png" id="2_sprite"]

[resource]
script = ExtResource("1_script")
id = &"{id}"
display_name = "{name}"
grandpa_note = "{note}"
sprite = ExtResource("2_sprite")
difficulty = {diff}
behaviour = {beh}
min_length_cm = {lo}
max_length_cm = {hi}
base_value = {value}
regions = Array[StringName]([&"dede_golu"])
time_bands = Array[int]([{times}])
rarity_weight = {weight}
min_cast_power = {cast}
'''

for f in FISH:
    text = TEMPLATE.format(
        id=f["id"], name=f["name"],
        note=f["note"].replace('"', '\\"'),
        diff=f["diff"], beh=f["beh"],
        lo=f["lo"], hi=f["hi"], value=f["value"],
        times=", ".join(str(t) for t in f["times"]),
        weight=f["weight"], cast=f["cast"],
    )
    with open(os.path.join(OUT, f["id"] + ".tres"), "w", encoding="utf-8") as fh:
        fh.write(text)

print("%d balik .tres yazildi" % len(FISH))
