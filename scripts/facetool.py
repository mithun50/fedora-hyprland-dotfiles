"""Smart enrollment + measurement for Howdy, using the exact same pipeline as
/opt/howdy/lib/howdy/compare.py (same camera, CLAHE, scaling, BGR encoding).

  enroll <user> <label>   guided ~12s scan, saves ~15 diverse frames as ONE face
  measure <user>          live 4s scan, reports your best match distance + advice
"""
import configparser, json, os, sys, time
import cv2, dlib, numpy as np

D = "/opt/howdy/share/dlib-data"
cfg = configparser.ConfigParser(); cfg.read("/etc/howdy/config.ini")
DEV = cfg.get("video", "device_path")
MAXH = cfg.getfloat("video", "max_height", fallback=320.0)
CERT = cfg.getfloat("video", "certainty", fallback=3.5) / 10
DARK = cfg.getfloat("video", "dark_threshold", fallback=60.0)

det = dlib.get_frontal_face_detector()
sp = dlib.shape_predictor(f"{D}/shape_predictor_5_face_landmarks.dat")
rec = dlib.face_recognition_model_v1(f"{D}/dlib_face_recognition_resnet_model_v1.dat")
clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))


def frames(seconds):
    cap = cv2.VideoCapture(DEV, cv2.CAP_V4L2)
    if not cap.isOpened():
        sys.exit(f"cannot open camera {DEV}")
    h = cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 1
    s = MAXH / h
    end = time.time() + seconds
    try:
        while time.time() < end:
            ok, f = cap.read()
            if not ok:
                continue
            g = clahe.apply(cv2.cvtColor(f, cv2.COLOR_BGR2GRAY))
            if s < 1:
                f = cv2.resize(f, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
                g = cv2.resize(g, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
            hist = cv2.calcHist([g], [0], None, [8], [0, 256])
            if hist[0][0] / hist.sum() * 100 > DARK:   # same dark test as Howdy
                continue
            faces = det(g, 1)
            yield f, faces, time.time() + seconds - end
    finally:
        cap.release()


def encode(f, rect):
    return np.array(rec.compute_face_descriptor(f, sp(f, rect), 1))


def enroll(user, label):
    steps = [("Look straight at the camera", 3),
             ("Slowly turn your head a little LEFT and RIGHT", 3),
             ("Tilt a little UP and DOWN", 3),
             ("Normal posture - relax, maybe smile", 3)]
    got = []
    for msg, secs in steps:
        print(f"  -> {msg} ({secs}s)", flush=True)
        for f, faces, _ in frames(secs):
            if len(faces) == 1:
                e = encode(f, faces[0])
                # keep only frames that add something new (diversity)
                if not got or min(np.linalg.norm(np.array(got) - e, axis=1)) > 0.06:
                    got.append(e)
    if len(got) < 3:
        sys.exit(f"  only {len(got)} usable frames - more light / face the camera, then retry")
    got = got[:20]
    path = f"/etc/howdy/models/{user}.dat"
    models = json.load(open(path)) if os.path.exists(path) else []
    nid = models[-1]["id"] + 1 if models else 0
    models.append({"time": int(time.time()), "label": label[:24].replace(",", ""),
                   "id": nid, "data": [e.tolist() for e in got]})
    tmp = path + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(models, fh)
    os.replace(tmp, path)
    print(f"  saved face #{nid} '{label}' with {len(got)} samples")


def measure(user):
    models = json.load(open(f"/etc/howdy/models/{user}.dat"))
    enc = np.array([d for m in models for d in m["data"]])
    owner = [m["label"] for m in models for _ in m["data"]]
    print("  Look at the camera (4s)...", flush=True)
    best, who = 9.0, None
    for f, faces, _ in frames(4):
        for r in faces:
            dist = np.linalg.norm(enc - encode(f, r), axis=1)
            i = int(np.argmin(dist))
            if dist[i] < best:
                best, who = float(dist[i]), owner[i]
    if who is None:
        print("  no face seen"); return
    print(f"  best distance {best:.3f} (matched '{who}'), unlock cut-off {CERT:.3f}")
    print("  RESULT:", "would UNLOCK" if best < CERT else "would NOT unlock")
    # inter-model distances = how close different saved faces are to each other
    labels = [m["label"] for m in models]
    cents = [np.mean(m["data"], axis=0) for m in models]
    for i in range(len(cents)):
        for j in range(i + 1, len(cents)):
            print(f"  saved '{labels[i]}' <-> '{labels[j]}': {np.linalg.norm(cents[i]-cents[j]):.3f}")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "enroll" and len(sys.argv) == 4:
        enroll(sys.argv[2], sys.argv[3])
    elif cmd == "measure" and len(sys.argv) == 3:
        measure(sys.argv[2])
    else:
        sys.exit(__doc__)
