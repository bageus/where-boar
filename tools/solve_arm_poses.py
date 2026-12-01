"""Solves the hunter rig's attack poses (game/features/hunter/public/hunter_rig.gd): for each key, one arm's upper arm,
forearm and hand rotations (model frame, as HunterRig poses) that put the fist (HunterRig.PALM) at a place and point the
held weapon (out of the thumb side of the fist) in a direction.

Kept natural (#44, owner: arms twisted in every attack): the upper arm barely rolls about its own length (swing-twist
against the T-pose), the elbow bends only forward and up to 145 degrees, the forearm and the wrist roll little, and
elbow, wrist, fist and the first half metre of the weapon stay out of the head and the belly. Each key of a clip starts
from the one before, so the tween between keys does not flip the arm.
Solutions go to tools/arm_poses.json (only the keys named are solved again) and from there into
game/features/hunter/public/hunter_arm_poses.gd, which hunter_rig.gd reads. Needs numpy and scipy.
Usage: python tools/solve_arm_poses.py [key...]
"""
import json
import pathlib
import sys
import numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.optimize import minimize

# Bone rest origins of the bearded hunter (prehistoric_hunter.glb), model space.
B = {k: np.array(v) for k, v in {
    "spine": (0.0, 0.6156, -0.0137), "chest": (0.0, 0.8512, -0.0137),
    "upper_arm.L": (0.4651, 1.0389, -0.0137), "forearm.L": (0.6574, 1.0290, -0.0015), "hand.L": (0.9477, 1.0199, 0.0144),
    "upper_arm.R": (-0.4651, 1.0389, -0.0137), "forearm.R": (-0.6574, 1.0290, -0.0015), "hand.R": (-0.9477, 1.0199, 0.0144),
}.items()}
PALM = 0.15
# Obstacles in the chest's frame (the bearded hunter's meshes): the big head with its beard, and the belly.
HEAD = (np.array([0.0, 1.42, 0.02]), np.array([0.37, 0.40, 0.38]))
BELLY = (np.array([0.0, 0.86, 0.0]), np.array([0.40, 0.33, 0.30]))


def rx(d): return Rot.from_euler('x', d, degrees=True)
def ry(d): return Rot.from_euler('y', d, degrees=True)
I = Rot.identity()


def twist(rot, axis):
    """The roll of rot about axis (radians), from its swing-twist split."""
    q = rot.as_quat()  # x, y, z, w
    return 2 * np.arctan2(np.dot(q[:3], axis), q[3])


def fk(side, spine, chest, upper, fore, hand):
    """Fist place, thumb direction, finger direction and the elbow, mid forearm and wrist places."""
    s = '.' + side
    chain = [('spine', spine), ('chest', chest), ('upper_arm' + s, upper), ('forearm' + s, fore), ('hand' + s, hand)]

    def m(p, upto):
        for name, rot in reversed(chain[:upto]):
            o = B[name]
            p = o + rot.apply(p - o)
        return p
    r = I
    for _, rot in chain:
        r = r * rot
    sx = 1 if side == 'L' else -1
    along = np.array([sx, 0, 0.])  # every arm bone's rest runs out along the arm
    palm = m(B['hand' + s] + along * PALM, 5)
    thumb = r.apply(np.array([0, 0, 1.]))  # T-pose palms down: the thumb side faces the front
    elbow = m(B['forearm' + s], 3)
    wrist = m(B['hand' + s], 4)
    return palm, thumb, r.apply(along), elbow, (elbow + wrist) / 2, wrist


def unpack(side, x):
    sx = 1 if side == 'L' else -1
    along = np.array([sx, 0, 0.])
    upper = Rot.from_rotvec(x[0:3])
    fore = ry(-np.degrees(x[3]) * sx) * Rot.from_rotvec(along * x[4])  # roll, then the elbow bends toward the front
    hand = Rot.from_rotvec(x[5:8])
    return upper, fore, hand


def inside(p, body, margin=0.03):
    c, r = body
    d = np.linalg.norm((p - c) / r)
    return max(0.0, 1.0 + margin / r.mean() - d) ** 2


def solve(key, seed=None):
    side, spine, chest = key['side'], key.get('spine', I), key.get('chest', I)
    sx = 1 if side == 'L' else -1
    along = np.array([sx, 0, 0.])
    palm_t = np.array(key['palm'])
    dir_t = np.array(key['dir']) / np.linalg.norm(key['dir'])
    fing_t = None if key.get('fingers') is None else np.array(key['fingers']) / np.linalg.norm(key['fingers'])
    body_frame = (spine * chest).inv()
    reach = key.get('weapon', 0.5)

    def cost(x):
        upper, fore, hand = unpack(side, x)
        palm, thumb, fing, elbow, mid, wrist = fk(side, spine, chest, upper, fore, hand)
        c = 60 * np.sum((palm - palm_t) ** 2) + 3 * (1 - np.dot(thumb, dir_t))
        if fing_t is not None:
            c += 2 * (1 - np.dot(fing, fing_t))
        c += 1.2 * twist(upper, along) ** 2  # the upper arm hardly rolls
        c += 0.5 * x[4] ** 2 + 4 * max(0, abs(x[4]) - 1.0) ** 2  # forearm roll, at most ~60 degrees
        bend = Rot.from_rotvec(x[5:8])
        c += 0.8 * twist(bend, along) ** 2 + 0.25 * np.dot(x[5:8], x[5:8])  # wrist: rolls little, bends some
        c += 8 * max(0, -x[3]) ** 2 + 8 * max(0, x[3] - np.radians(145)) ** 2  # elbow bends forward only
        points = [elbow, mid, wrist, palm] + [palm + thumb * d for d in np.linspace(0.12, reach, 4) if reach > 0]
        for p in points:
            q = B['chest'] + body_frame.apply(p - B['chest'])
            c += 300 * (inside(q, HEAD) + inside(q, BELLY))
        if seed is not None:
            c += 0.05 * np.sum((x - seed) ** 2)  # stay near the key before: no flip in the tween
        return c

    rng = np.random.default_rng(1)
    starts = ([seed] if seed is not None else []) + [
        np.concatenate([rng.normal(0, 1.2, 3), [rng.uniform(0, 2.2)], rng.normal(0, 0.3, 1), rng.normal(0, 0.3, 3)])
        for _ in range(8)]
    best = None
    for x0 in starts:
        r = minimize(cost, x0, method='Nelder-Mead', options={'maxiter': 8000, 'xatol': 1e-5, 'fatol': 1e-9})
        r = minimize(cost, r.x, method='BFGS')
        if best is None or r.fun < best.fun:
            best = r
    upper, fore, hand = unpack(side, best.x)
    palm, thumb, fing, elbow, _, _ = fk(side, spine, chest, upper, fore, hand)
    info = 'cost %.3f palm %s (err %.3f) thumb %s elbow %s flex %.0f roll(up %.0f fore %.0f wrist %.0f)' % (
        best.fun, palm.round(2), np.linalg.norm(palm - palm_t), thumb.round(2), elbow.round(2), np.degrees(best.x[3]),
        np.degrees(twist(upper, along)), np.degrees(best.x[4]), np.degrees(twist(Rot.from_rotvec(best.x[5:8]), along)))
    return best.x, (upper, fore, hand), info


def gd(rot):
    return "Quaternion(%.3f, %.3f, %.3f, %.3f)" % tuple(rot.as_quat())


# Stand pose (HunterRig._stand) as a seed: arm lowered 72 degrees, elbow bent 12.
def stand_seed(side):
    sx = 1 if side == 'L' else -1
    return np.concatenate([Rot.from_euler('z', -72 * sx, degrees=True).as_rotvec(), [np.radians(12)], [0], [0, 0, 0]])


# Keys in clip order; 'after' names the key whose solution seeds this one. Palms in the model frame (+X the left
# hand, +Z the front); dir: the weapon out of the thumb side of the fist.
KEYS = {
    # Club, one-handed: up beside the head (not far back, #44), then down in front of the middle of the body.
    'club_raised': dict(side='R', spine=rx(-5), chest=ry(-15), palm=[-0.46, 1.55, 0.02], dir=[0.25, 0.85, -0.45], after='stand'),
    'club_struck': dict(side='R', spine=rx(16), chest=ry(18), palm=[-0.12, 0.95, 0.52], dir=[0.2, -0.35, 0.9], after='club_raised'),
    # Spear or knife, low then jabbed straight out in front of the middle (#44: closer to the centre).
    'thrust_low': dict(side='R', palm=[-0.36, 0.82, 0.18], dir=[0.05, 0.08, 1], after='stand'),
    'thrust_jab': dict(side='R', spine=rx(10), chest=ry(15), palm=[-0.12, 0.98, 0.58], dir=[0.12, 0.03, 1], after='thrust_low'),
    # Charged spear: overhand above the shoulder, point forward, then driven down and forward.
    'spear_raised': dict(side='R', spine=rx(-4), chest=ry(-15), palm=[-0.44, 1.48, 0.12], dir=[0.05, -0.1, 1], after='stand'),
    'spear_struck': dict(side='R', spine=rx(16), chest=ry(18), palm=[-0.12, 1.0, 0.55], dir=[0.12, -0.4, 0.9], after='spear_raised'),
    # Spear throw: held back over the shoulder pointing forward, hurled from above the shoulder, follow-through.
    'throw_back': dict(side='R', spine=rx(-8), chest=ry(-25), palm=[-0.48, 1.42, -0.22], dir=[0.05, 0.15, 1], after='stand'),
    'throw_release': dict(side='R', spine=rx(10), chest=ry(10), palm=[-0.3, 1.45, 0.42], dir=[0.05, 0.05, 1], after='throw_back'),
    'throw_follow': dict(side='R', spine=rx(18), chest=ry(15), palm=[-0.1, 0.95, 0.5], dir=[0.2, -0.5, 0.85], after='throw_release'),
    # Net: swung back low, tossed up and forward underhand, open hand up after it.
    'net_back': dict(side='R', spine=rx(8), chest=ry(-20), palm=[-0.46, 0.72, -0.25], dir=[0, -0.3, -1], weapon=0, after='stand'),
    'net_release': dict(side='R', spine=rx(-4), chest=ry(12), palm=[-0.2, 1.3, 0.55], dir=[0.1, 0.8, 0.6], weapon=0, after='net_back'),
    # Bow (#44: bow turned round, drawing hand by the right cheek, not through the head): body turned right, head
    # turned back to the target, bow arm out front with the bow upright, the right fist pulls past the cheek.
    'bow_aim': dict(side='L', chest=ry(-40), palm=[0.1, 1.3, 0.7], dir=[0, 1, 0], fingers=[-0.3, 0, 1], weapon=0, after='stand'),
    'bow_nock': dict(side='R', chest=ry(-40), palm=[-0.15, 1.15, 0.4], dir=[0, 1, 0.2], weapon=0, after='stand'),
    'bow_drawn': dict(side='R', chest=ry(-40), palm=[-0.38, 1.24, 0.12], dir=[0, 1, 0.2], fingers=[-0.4, 0, -1], weapon=0, after='bow_nock'),
    'bow_loose': dict(side='R', chest=ry(-40), palm=[-0.48, 1.3, 0.02], dir=[0, 1, 0], weapon=0, after='bow_drawn'),
    # Slingshot: fork out front in the left fist, the right fist pulls the bands back under the right cheek.
    'sling_aim': dict(side='L', chest=ry(-25), palm=[0.12, 1.25, 0.62], dir=[0, 1, 0], fingers=[-0.2, 0, 1], weapon=0, after='stand'),
    'sling_drawn': dict(side='R', chest=ry(-25), palm=[-0.34, 1.2, 0.22], dir=[0, 1, 0.3], weapon=0, after='stand'),
    'sling_loose': dict(side='R', chest=ry(-25), palm=[-0.46, 1.2, 0.02], dir=[0, 1, 0], weapon=0, after='sling_drawn'),
    # Spear re-arm after a throw (#31): the right hand reaches over the shoulder behind, draws a spear forward.
    'rearm_reach': dict(side='R', spine=rx(-4), chest=ry(-20), palm=[-0.44, 1.38, -0.22], dir=[0, 1, -0.2], weapon=0, after='stand'),
    'rearm_ready': dict(side='R', palm=[-0.38, 0.9, 0.3], dir=[0.05, 0.1, 1], after='rearm_reach'),
}

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / 'tools' / 'arm_poses.json'
OUT = ROOT / 'game' / 'features' / 'hunter' / 'public' / 'hunter_arm_poses.gd'


def write_gd(cache):
    lines = ['extends RefCounted', '',
             '## Arm rotations of the hunter rig\'s attack keys (model frame, as HunterRig poses), solved by',
             '## tools/solve_arm_poses.py from tools/arm_poses.json. Generated: do not edit by hand.', '', 'const POSES := {']
    for name in KEYS:
        if name not in cache:
            continue
        side, x = cache[name]['side'], np.array(cache[name]['x'])
        upper, fore, hand = unpack(side, x)
        s = '.' + side
        lines.append('\t"%s": {"upper_arm%s": %s, "forearm%s": %s, "hand%s": %s},' % (
            name, s, gd(upper), s, gd(fore), s, gd(hand)))
    lines.append('}')
    OUT.write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    cache = json.loads(CACHE.read_text()) if CACHE.exists() else {}
    for name in (sys.argv[1:] or KEYS):
        key = KEYS[name]
        after = key.get('after', 'stand')
        seed = stand_seed(key['side']) if after not in cache else np.array(cache[after]['x'])
        x, _, info = solve(key, seed)
        cache[name] = {'side': key['side'], 'x': [round(v, 5) for v in x.tolist()]}
        print(name, info)
    CACHE.write_text(json.dumps(cache, indent=1) + '\n')
    write_gd(cache)
