# IDS NSL-KDD — Flutter (MVC) + FastAPI + Firebase

- Connexion / inscription (e-mail + Google) avec Firebase Authentication
- Journaux dans Firestore : connexions (`auth_logs`) et résumés d'analyses (`analysis_logs`).
  **Ces journaux ne servent jamais à entraîner ou modifier le modèle** (le modèle XGBoost reste celui du `.joblib`).
- Classification Normal / Attack, tableau de bord, métriques, résultats ligne par ligne
- Origine des menaces : carte + liste par pays/ville, **si le CSV contient une colonne `src_ip`**

## 1. API (backend)
```bash
cd backend
venv\Scripts\activate
uvicorn main:app --host 0.0.0.0 --port 8000
```

## 2. Firebase (une seule fois)
1. https://console.firebase.google.com → créer un projet.
2. **Authentication → Sign-in method** : activer *E-mail/Mot de passe* et *Google*.
3. **Firestore Database** → créer la base, onglet **Règles** → coller `firebase/firestore.rules` → Publier.
4. Dans un terminal :
   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   cd C:\Users\mouha\AndroidStudioProjects\idsapp
   flutterfire configure
   ```
   Choisir le projet et au moins la plateforme **web** (et android si besoin).
   Cela remplace `lib/firebase_options.dart`.

## 3. Lancer l'application
```bash
flutter pub get
flutter run -d chrome
```
Chrome est le plus simple (Windows desktop demande le SDK C++ Firebase, très long à compiler, et Google Sign-In n'y marche pas).

Android : `minSdk = 23` dans `android/app/build.gradle(.kts)`, `android:usesCleartextTraffic="true"` dans le manifeste,
et l'empreinte SHA-1 dans la console Firebase pour Google Sign-In. URL de l'API dans l'app : `http://10.0.2.2:8000`.

## 4. Tester l'origine des menaces
NSL-KDD ne contient aucune adresse IP. Pour la démo, générer des IP SYNTHÉTIQUES :
```bash
cd backend
python add_demo_ips.py ..\KDDTest.csv ..\KDDTest_with_ips.csv
```
(ou utiliser directement `KDDTest_with_ips.csv`). Les IP sont attribuées au hasard : ce n'est pas la vraie source des attaques.
La localisation passe par ip-api.com (gratuit, HTTP, usage non commercial) : le serveur envoie les IP publiques des attaques détectées
à ce service. N'utiliser que des données autorisées.

## Architecture MVC
```
lib/
  models/       analysis_result, log_entry, ids_api, auth_service, log_service
  controllers/  auth_controller, ids_controller
  views/        login_view, home_view, threat_map, history_view, donut_chart, theme
  main.dart, firebase_options.dart (généré)
backend/        main.py, add_demo_ips.py, xgboost_nsl_kdd.joblib
firebase/       firestore.rules
```
