"""data/fish/*.tres dosyalarini uretir.

Elle .tres yazmak yazim hatasina cok acik; tablo burada dursun.
Dengeyi degistirmek icin asagidaki FISH tablosunu duzenle ve tekrar calistir:
    python tools/gen_fish.py

Oyun dili Ingilizce; yorumlar Turkce.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "fish")
os.makedirs(OUT, exist_ok=True)

SMOOTH, MIXED, SINKER, FLOATER, DARTER = range(5)
MORNING, DAY, EVENING, NIGHT = range(4)
# hazirlik adimlari
SCALE, GUT, FILLET, SKIN = range(4)

FISH = [
    dict(
        id="kizilkanat", name="Rudd", diff=8, beh=FLOATER,
        lo=10.0, hi=26.0, value=12, weight=3.0,
        times=[MORNING, DAY, EVENING, NIGHT], cast=0.0,
        prep=[SCALE, GUT], trappable=True, trap_weight=3.0,
        note="This will be your first fish. Mine was too. Don't look down on "
             "it: what makes a child a fisherman isn't the biggest catch, "
             "it's the first one.",
    ),
    dict(
        id="sazan", name="Carp", diff=22, beh=SMOOTH,
        lo=24.0, hi=68.0, value=30, weight=2.2,
        times=[MORNING, DAY, EVENING, NIGHT], cast=0.0,
        prep=[SCALE, GUT, FILLET], trappable=True, trap_weight=2.0,
        note="The carp is a patient fish. It won't come to a hurried line. "
             "Your father never caught one. He was always in a rush.",
    ),
    dict(
        id="levrek", name="Perch", diff=35, beh=MIXED,
        lo=15.0, hi=42.0, value=28, weight=1.8,
        times=[MORNING, DAY, EVENING], cast=0.15,
        prep=[SCALE, GUT, FILLET], trappable=True, trap_weight=1.5,
        note="Mind the spines. See this scar on my hand? Fifty years ago. "
             "One perch, and my own stubbornness.",
    ),
    dict(
        id="alabalik", name="Brown Trout", diff=48, beh=DARTER,
        lo=20.0, hi=52.0, value=45, weight=1.4,
        times=[MORNING, EVENING], cast=0.30,
        prep=[GUT, FILLET], trappable=False, trap_weight=0.0,
        note="Fastest thing in the water. Comes out at dawn and at dusk. "
             "When you land one, don't shout. The lake hears you.",
    ),
    dict(
        id="yilanbaligi", name="Eel", diff=58, beh=SINKER,
        lo=30.0, hi=92.0, value=60, weight=0.8,
        times=[NIGHT], cast=0.35,
        prep=[SKIN, GUT], trappable=True, trap_weight=1.0,
        note="A night fish. It turns slippery the moment you hold it. "
             "Don't let go. Some things in life are like that.",
    ),
    dict(
        id="yayin", name="Catfish", diff=66, beh=SINKER,
        lo=40.0, hi=118.0, value=70, weight=0.9,
        times=[EVENING, NIGHT], cast=0.45,
        prep=[SKIN, GUT, FILLET], trappable=True, trap_weight=0.8,
        note="Lies on the bottom and waits. I was waiting for one the night "
             "I met your grandmother. Both took patience.",
    ),
    dict(
        id="turna", name="Pike", diff=78, beh=DARTER,
        lo=35.0, hi=102.0, value=85, weight=0.7,
        times=[DAY, EVENING], cast=0.50,
        prep=[SCALE, GUT, FILLET], trappable=False, trap_weight=0.0,
        note="The wolf of the lake. It eats the small fish, and it will take "
             "your line with it. Get a proper one first, then we'll talk.",
    ),
    dict(
        id="ayisigi", name="Moonlit Carp", diff=95, beh=DARTER,
        lo=50.0, hi=110.0, value=300, weight=0.12,
        times=[NIGHT], cast=0.75,
        prep=[SCALE, GUT, FILLET], trappable=False, trap_weight=0.0,
        note="I saw it once in my whole life, and I didn't land it. Full "
             "moon, dead centre of the lake. Maybe you will. I hope you do.",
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
prep_steps = Array[int]([{prep}])
trappable = {trappable}
trap_weight = {trap_weight}
'''

for f in FISH:
    text = TEMPLATE.format(
        id=f["id"], name=f["name"],
        note=f["note"].replace('"', '\\"'),
        diff=f["diff"], beh=f["beh"],
        lo=f["lo"], hi=f["hi"], value=f["value"],
        times=", ".join(str(t) for t in f["times"]),
        weight=f["weight"], cast=f["cast"],
        prep=", ".join(str(p) for p in f["prep"]),
        trappable="true" if f["trappable"] else "false",
        trap_weight=f["trap_weight"],
    )
    with open(os.path.join(OUT, f["id"] + ".tres"), "w", encoding="utf-8") as fh:
        fh.write(text)

print("%d fish written" % len(FISH))
