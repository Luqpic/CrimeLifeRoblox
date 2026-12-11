# Checks openverse.gun_label_ok, the rule that keeps each gun class's pool to recordings labelled as that gun type
# (2026-12-11 night: a 9mm pistol, a machine gun, bullet impacts and a silenced shot had got into the shotgun pool).
# usage: ~/.local/share/uv/tools/earshot/bin/python test_gun_labels.py
import importlib.util, os

spec = importlib.util.spec_from_file_location("ov", os.path.join(os.path.dirname(os.path.abspath(__file__)), "openverse.py"))
ov = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ov)

CASES = [  # (class, title, tags, allowed)
    ("Shotgun", "Machine Gun.wav", ["Shotgun", "Machine-Gun"], False),
    ("Shotgun", "9mm_gunshot.wav", [], False),
    ("Shotgun", "Guns & Explosions Album - Bullet Impact 21.wav", [], False),
    ("Shotgun", "Silenced Shot", ["silenced"], False),
    ("Shotgun", "Shotgun_A1.wav", ["shotgun"], True),
    ("Shotgun", "pump action shotgun blast", [], True),
    ("Shotgun", "shotgun pump rack", [], False),
    ("Shotgun", "old shot gun blast", [], True),
    ("SMG", "SMG Firing 02.wav", [], True),
    ("LMG", "submachine gun shot", [], False),
    ("PistolLight", "Gunshot001", ["gun", "machine", "pistol"], True),
    ("PistolLight", "Gunshot_002.wav", ["9mm", "gun-shot", "gunshot", "pistol"], True),  # ("gun-shot | gunshot" is no shotgun)
    ("Rifle", "Gunshot", ["handgun", "pistol", "rifle"], False),
    ("Rifle", "Shot Rifle 39 mm.wav", ["ak47", "rifle"], True),  # ("39 mm" is no 9 mm pistol)
    ("PistolLight", "Flare Pistol- Gunshot", [], False),
    ("Rifle", "Assault rifle suppressor gunshot.", [], False),
]
for cls, title, tags, want in CASES:
    assert ov.gun_label_ok(cls, title, tags) == want, (cls, title, tags, want)
print(f"gun labels: {len(CASES)} cases pass")

# one recording session: same uploader and title stem (a gun's 2nd and 3rd shots come from it)
fam = lambda t, c="x": ov.gun_family({"title": t, "creator": c})
assert fam("M16 Single Shot 1.flac") == fam("M16 Single Shot 5.flac")
assert fam("Coachgun_Fire2_dv.wav") == fam("Coachgun_Fire1.wav")
assert fam("Medium AR 4.wav") == fam("Medium AR 9.wav")
assert fam("MP5 submachine gun down the street.aif") == fam("MP5 submachine gun down the block.aif")
assert fam("Gunshot_001.wav", "a") != fam("Gunshot001", "b")
assert fam("Shotgun_A1.wav") == fam("Shotgun_A3.wav")
print("gun families: 6 cases pass")
