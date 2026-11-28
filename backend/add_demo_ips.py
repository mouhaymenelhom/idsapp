"""Ajoute une colonne `src_ip` SYNTHÉTIQUE à un CSV NSL-KDD pour tester la carte des menaces.

NSL-KDD ne contient aucune adresse IP : les IP ci-dessous (résolveurs DNS publics connus) sont
attribuées au hasard, uniquement pour la démonstration. Elles ne représentent PAS les vraies sources.

Usage : python add_demo_ips.py KDDTest.csv KDDTest_with_ips.csv
"""
import random
import sys

import pandas as pd

DEMO_IPS = [
    "8.8.8.8", "1.1.1.1", "9.9.9.9", "208.67.222.222", "77.88.8.8", "114.114.114.114",
    "180.76.76.76", "200.221.11.100", "202.12.27.33", "193.0.14.129", "94.140.14.14",
    "185.228.168.9",
]

src, dst = sys.argv[1], sys.argv[2]
df = pd.read_csv(src)
random.seed(42)
df["src_ip"] = [random.choice(DEMO_IPS) for _ in range(len(df))]
df.to_csv(dst, index=False)
print(f"{len(df)} lignes écrites dans {dst}")
