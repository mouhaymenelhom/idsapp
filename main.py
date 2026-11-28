"""API FastAPI : charge le modèle XGBoost déjà entraîné et classe des connexions NSL-KDD (Normal / Attack)."""
import io
import ipaddress
import json
import urllib.request
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from starlette.concurrency import run_in_threadpool
from sklearn.metrics import accuracy_score, f1_score, precision_score, recall_score

MODEL_PATH = Path(__file__).parent / "xgboost_nsl_kdd.joblib"              # binaire : Normal / Attack
MODEL5_PATH = Path(__file__).parent / "xgboost_nsl_kdd_5class.joblib"       # 5 classes : Normal, DoS, Probe, R2L, U2R

# Les 41 caractéristiques NSL-KDD + étiquette + difficulté (format KDDTrain+ / KDDTest+ sans en-tête)
COLUMNS = [
    "duration", "protocol_type", "service", "flag", "src_bytes", "dst_bytes", "land",
    "wrong_fragment", "urgent", "hot", "num_failed_logins", "logged_in", "num_compromised",
    "root_shell", "su_attempted", "num_root", "num_file_creations", "num_shells",
    "num_access_files", "num_outbound_cmds", "is_host_login", "is_guest_login", "count",
    "srv_count", "serror_rate", "srv_serror_rate", "rerror_rate", "srv_rerror_rate",
    "same_srv_rate", "diff_srv_rate", "srv_diff_host_rate", "dst_host_count",
    "dst_host_srv_count", "dst_host_same_srv_rate", "dst_host_diff_srv_rate",
    "dst_host_same_src_port_rate", "dst_host_srv_diff_host_rate", "dst_host_serror_rate",
    "dst_host_srv_serror_rate", "dst_host_rerror_rate", "dst_host_srv_rerror_rate",
]
CATEGORICAL = ["protocol_type", "service", "flag"]
LABEL_NAMES = ["label", "class", "attack"]
IP_NAMES = ["src_ip", "source_ip", "ip", "ip_address"]  # colonne optionnelle pour localiser les menaces

# ---- Chargement du modèle sauvegardé (dictionnaire : modèle + pré-traitement + colonnes)
import xgboost as xgb


def load_bundle(path):
    """Charge le joblib. Si le chargement pickle de XGBoost échoue ("input stream corrupted"),
    on récupère les octets bruts du booster et on les charge avec Booster.load_model."""
    try:
        return joblib.load(path), None
    except xgb.core.XGBoostError:
        pass

    original = xgb.core.Booster.__setstate__

    def keep_raw(self, state):  # ne désérialise pas, garde juste les octets
        self._raw = bytes(state["handle"])
        self.handle = None

    xgb.core.Booster.__setstate__ = keep_raw
    try:
        data = joblib.load(path)
    finally:
        xgb.core.Booster.__setstate__ = original

    raw = data["model"]._Booster._raw
    start = raw.find(b"Model{")  # format {"Config": ..., "Model": {...}}
    if start < 0:
        raise RuntimeError("Modèle XGBoost introuvable dans le fichier.")
    booster = xgb.Booster()
    booster.load_model(bytearray(raw[start + 5:-1]))
    return data, booster


def _find_preprocessor(b):
    return next(
        (b[k] for k in ("preprocessor", "pipeline", "transformer", "scaler")
         if k in b and hasattr(b[k], "transform")),
        None,
    ) or next((v for k, v in b.items() if k != "model" and hasattr(v, "transform")), None)


def _force_cpu(model, booster):
    """Le modèle 5 classes a été entraîné sur GPU (device=cuda:0) : on force le CPU."""
    try:
        if booster is not None:
            booster.set_param({"device": "cpu"})
        else:
            model.set_params(device="cpu")
    except Exception:
        pass


class Engine:
    """Un modèle chargé : bundle + pré-traitement + colonnes + correspondance des classes."""

    def __init__(self, path, multiclass):
        self.multiclass = multiclass
        self.bundle, self.booster = load_bundle(path)
        self.model = self.bundle["model"]
        _force_cpu(self.model, self.booster)
        self.features = list(self.bundle.get("features", COLUMNS))
        self.preprocessor = _find_preprocessor(self.bundle)
        if self.preprocessor is None:
            raise RuntimeError(f"Aucun pré-traitement trouvé dans {path.name}.")
        if multiclass:
            mapping = self.bundle.get("class_mapping",
                                      {"Normal": 0, "DoS": 1, "Probe": 2, "R2L": 3, "U2R": 4})
            self.id_to_label = {v: k for k, v in mapping.items()}
            self.families = {k.lower(): v for k, v in self.bundle.get("attack_families", {}).items()}
        else:
            mapping = self.bundle.get("target_mapping", {"Normal": 0, "Attack": 1})
            self.id_to_label = {v: k for k, v in mapping.items()}
            self.families = {}

    def proba(self, X):
        """Binaire : proba d'attaque (n,). Multiclasse : probas par classe (n, 5)."""
        Z = self.preprocessor.transform(X)
        if self.booster is not None:
            p = self.booster.predict(xgb.DMatrix(Z), validate_features=False)
            if self.multiclass and p.ndim == 1:
                p = p.reshape(len(X), -1)
            return p
        return self.model.predict_proba(Z) if self.multiclass else self.model.predict_proba(Z)[:, 1]


engines = {"binary": Engine(MODEL_PATH, multiclass=False)}
if MODEL5_PATH.exists():
    engines["multiclass"] = Engine(MODEL5_PATH, multiclass=True)


app = FastAPI(title="IDS NSL-KDD")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


def read_csv(content: bytes, features):
    """Lit un CSV avec ou sans en-tête. Retourne (features_df, labels Normal/Attack ou None, ips ou None, étiquettes brutes ou None)."""
    try:
        raw = pd.read_csv(io.BytesIO(content), header=None, low_memory=False)
    except Exception:
        raise HTTPException(400, "Fichier illisible : un CSV est attendu.")
    if raw.empty:
        raise HTTPException(400, "Le fichier est vide.")

    first = str(raw.iloc[0, 0]).strip()
    has_header = not first.replace(".", "", 1).isdigit()
    if has_header:
        df = pd.read_csv(io.BytesIO(content), low_memory=False)
        df.columns = [str(c).strip().lower() for c in df.columns]
    else:
        raw = raw.iloc[:, :43]
        if raw.shape[1] < 41:
            raise HTTPException(400, f"{raw.shape[1]} colonnes trouvées, 41 attendues.")
        raw.columns = (COLUMNS + ["label", "difficulty"])[: raw.shape[1]]
        df = raw

    missing = [c for c in features if c not in df.columns]
    if missing:
        raise HTTPException(400, f"Colonnes manquantes : {', '.join(missing[:5])}...")

    labels = None
    raw_labels = None
    for name in LABEL_NAMES:
        if name in df.columns:
            raw_labels = df[name].astype(str).str.strip().str.lower().str.rstrip(".")
            labels = raw_labels.map(lambda v: "Normal" if v in ("normal", "0") else "Attack")
            break

    ips = None
    for name in IP_NAMES:
        if name in df.columns:
            ips = df[name].astype(str).str.strip().tolist()
            break

    X = df[features].copy()
    for c in X.columns:
        if c in CATEGORICAL:
            X[c] = X[c].astype(str).str.strip()
        else:
            X[c] = pd.to_numeric(X[c], errors="coerce").fillna(0)
    return X, labels, ips, raw_labels


def is_public(ip: str) -> bool:
    try:
        return ipaddress.ip_address(ip).is_global
    except ValueError:
        return False


def geolocate(ips):
    """Géolocalise des IP publiques avec ip-api.com (gratuit, HTTP, 100 IP par requête)."""
    found = {}
    ips = list(ips)[:300]
    for i in range(0, len(ips), 100):
        req = urllib.request.Request(
            "http://ip-api.com/batch?fields=status,country,city,lat,lon,query",
            data=json.dumps(ips[i:i + 100]).encode(),
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            for item in json.load(resp):
                if item.get("status") == "success":
                    found[item["query"]] = item
    return found


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/models")
def list_models():
    return {"models": list(engines.keys())}


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    """Une seule analyse : le modèle binaire décide Normal / Attack,
    le modèle 5 classes donne le type (DoS, Probe, R2L, U2R) des connexions classées Attack."""
    binary = engines["binary"]
    multi = engines.get("multiclass")

    needed = list(dict.fromkeys(binary.features + (multi.features if multi else [])))
    X, labels, ips, raw_labels = read_csv(await file.read(), needed)

    # ---- 1) Modèle binaire
    proba = np.asarray(binary.proba(X[binary.features]))
    pred_ids = (proba >= 0.5).astype(int)
    preds = [binary.id_to_label[int(p)] for p in pred_ids]
    confidence = proba
    attacks = int((pred_ids == 1).sum())

    # ---- 2) Modèle 5 classes : type d'attaque pour les lignes classées Attack
    attack_types = [None] * len(X)
    families = {}
    if multi is not None:
        probs5 = np.asarray(multi.proba(X[multi.features]))
        normal_id = next(i for i, name in multi.id_to_label.items() if name == "Normal")
        for i in np.flatnonzero(pred_ids == 1):
            row = probs5[i].copy()
            row[normal_id] = -1.0  # le binaire a dit Attack : on choisit la meilleure famille d'attaque
            fam = multi.id_to_label[int(row.argmax())]
            attack_types[i] = fam
            families[fam] = families.get(fam, 0) + 1

    # ---- Origine géographique des menaces (si le CSV contient des adresses IP)
    geo = {"has_ips": ips is not None, "note": None, "locations": []}
    found = {}
    if ips is not None:
        attack_ips = sorted({ip for ip, p in zip(ips, preds) if p != "Normal" and is_public(ip)})
        if not attack_ips:
            geo["note"] = "Aucune adresse IP publique parmi les attaques détectées."
        else:
            try:
                found = await run_in_threadpool(geolocate, attack_ips)
            except Exception as exc:
                geo["note"] = f"Géolocalisation indisponible ({exc.__class__.__name__})."
        groups = {}
        for ip, p in zip(ips, preds):
            loc = found.get(ip) if p != "Normal" else None
            if loc:
                g = groups.setdefault((loc["lat"], loc["lon"]), {
                    "country": loc.get("country", ""), "city": loc.get("city", ""),
                    "lat": loc["lat"], "lon": loc["lon"], "count": 0, "ips": set()})
                g["count"] += 1
                g["ips"].add(ip)
        geo["locations"] = sorted(
            ({**g, "ips": sorted(g["ips"])[:5]} for g in groups.values()),
            key=lambda g: g["count"], reverse=True)
    metrics = None
    if labels is not None:
        y_true = (labels == "Attack").astype(int).to_numpy()
        tn = int(((y_true == 0) & (pred_ids == 0)).sum())
        fp = int(((y_true == 0) & (pred_ids == 1)).sum())
        fn = int(((y_true == 1) & (pred_ids == 0)).sum())
        tp = int(((y_true == 1) & (pred_ids == 1)).sum())
        metrics = {
            "accuracy": float(accuracy_score(y_true, pred_ids)),
            "precision": float(precision_score(y_true, pred_ids, zero_division=0)),
            "recall": float(recall_score(y_true, pred_ids, zero_division=0)),
            "f1": float(f1_score(y_true, pred_ids, zero_division=0)),
            "tn": tn, "fp": fp, "fn": fn, "tp": tp,
        }

    rows = []
    for i in range(len(X)):
        rows.append({
            "id": i + 1,
            "protocol": str(X["protocol_type"].iloc[i]),
            "service": str(X["service"].iloc[i]),
            "flag": str(X["flag"].iloc[i]),
            "prediction": preds[i],
            "probability": round(float(confidence[i]), 4),
            "attack_type": attack_types[i],
            "actual": None if labels is None else str(labels.iloc[i]),
            "ip": None if ips is None else ips[i],
            "country": None if ips is None else found.get(ips[i], {}).get("country"),
            "city": None if ips is None else found.get(ips[i], {}).get("city"),
        })

    return {"total": len(rows), "normal": len(rows) - attacks, "attacks": attacks,
            "families": families,
            "metrics": metrics, "geo": geo, "rows": rows}
