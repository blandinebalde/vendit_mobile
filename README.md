```

```

# Vendit Mobile (Flutter)

Version mobile de Vendit : client, vendeur et **admin allégé** (validation des annonces).

## Prérequis

- Flutter SDK (>= 3.0)
- Backend Vendit démarré (par défaut `http://localhost:8080`)

## Configuration API

Dans `lib/config/api_config.dart` :

- **Émulateur Android** : remplacer `localhost` par `10.0.2.2` (ex. `http://10.0.2.2:8080`)
- **Device physique** : utiliser l’IP de la machine qui héberge le backend
- **Production** : mettre l’URL réelle du serveur

## Lancer l’app

```bash
cd mobile
flutter pub get
flutter run
```

Si le message **« No supported devices connected »** s’affiche (Android, Windows ou Web non reconnus), générer les plateformes puis relancer :

```bash
flutter create . --platforms=android,web,windows
flutter run
```

**Lancer sur un appareil précis :**

- Voir les appareils disponibles : `flutter devices`
- Android (téléphone/émulateur) : `flutter run -d <device_id>` ou `flutter run` puis choisir
- Windows : `flutter run -d windows`
- Chrome : `flutter run -d chrome`

## Générer un APK (Android)

Pour produire un fichier APK installable sur Android (partage ou stores) :

```bash
cd mobile
flutter pub get
flutter build apk
```

L’APK est généré dans : **`build/app/outputs/flutter-apk/app-release.apk`**.

**Variantes :**

- **APK de debug** (tests rapides) : `flutter build apk --debug`
- **APK release (par défaut)** : `flutter build apk` ou `flutter build apk --release`
- **APK split par ABI** (fichiers plus légers par architecture) :
  `flutter build apk --split-per-abi`
  → génère par ex. `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk`, `app-x86_64-release.apk`

Avant un build release, vérifier que `lib/config/api_config.dart` pointe vers l’URL de l’API en production.

## Générer un build iOS

La génération d’un build iOS (`.ipa` ou installation sur appareil) nécessite **un Mac** avec **Xcode** installé.

1. **Ouvrir le projet iOS dans Xcode** (une fois) pour configurer la signature :

   ```bash
   cd mobile
   open ios/Runner.xcworkspace
   ```

   Dans Xcode : **Signing & Capabilities** → choisir votre **Team** (compte Apple Developer).
2. **Build pour appareil physique** (release) :

   ```bash
   flutter build ios
   ```

   Les artefacts sont dans `build/ios/iphoneos/`. Pour exporter un `.ipa` (TestFlight / App Store), utiliser Xcode : **Product > Archive**, puis **Distribute App**.
3. **Lancer sur simulateur** (sans compte développeur) :

   ```bash
   flutter run -d ios
   ```

   Ou sélectionner un simulateur avec `flutter devices` puis `flutter run -d <id>`.

**Résumé :**

| Plateforme | Commande principale                     | Fichier de sortie / emplacement                   |
| ---------- | --------------------------------------- | ------------------------------------------------- |
| Android    | `flutter build apk`                   | `build/app/outputs/flutter-apk/app-release.apk` |
| iOS        | `flutter build ios` + Xcode (Archive) | Archive Xcode →`.ipa` ou envoi App Store       |

## Icône de l’application

Le logo Vendit est configuré comme icône de l’app via `flutter_launcher_icons`. Pour régénérer les icônes après modification du logo :

```bash
dart run flutter_launcher_icons
```

Puis relancer un build (APK ou iOS).

## Voir les logs

- **Pendant `flutter run`** : les logs de l’app (`print`, `debugPrint`, erreurs) s’affichent dans le terminal où vous avez lancé la commande.
- **App déjà lancée** (device connecté) : dans un autre terminal, `flutter logs` affiche le flux de logs en direct.
- **Avec le débogueur** (Cursor/VS Code) : lancer via **Run > Start Debugging** (F5) ; les logs apparaissent dans le **Debug Console**.
- **Android (natif)** : `adb logcat` pour tous les logs du device (filtrer par `flutter` si besoin).

Pour déboguer, ajouter dans le code par exemple : `debugPrint('message');` ou `print('message');`.

## Dépannage

**Windows : « Building with plugins requires symlink support »**Activer le **mode Développeur** pour autoriser les liens symboliques (nécessaire aux plugins Flutter) :

1. Ouvrir les paramètres : `start ms-settings:developers`
2. Activer **Mode développeur** (Developer Mode).

Puis relancer `flutter run`.

**Erreur Android « different roots » / « Daemon compilation failed »** (projet sur D: et cache Pub sur C:)
La compilation incrémentale Kotlin est désactivée dans `android/gradle.properties` (`kotlin.incremental=false`). Si l’erreur persiste :

```bash
flutter clean
flutter pub get
flutter run
```

## Parcours

1. **Splash** → restauration de la session ou redirection vers login.
2. **Login / Register** → connexion ou création de compte.
3. **Client / Vendeur** :
   - **Accueil** : catalogue (annonces approuvées), recherche, filtres par catégorie.
   - **Détail annonce** : fiche produit.
   - **Mes annonces** : liste des annonces du vendeur (après connexion).
4. **Admin (allégé)** :
   - Liste des **annonces en attente**.
   - Actions : **Approuver** / **Refuser** (mission principale).
   - Accès réservé au rôle ADMIN.

## Stack

- **État** : Provider (AuthProvider)
- **Navigation** : go_router
- **HTTP** : package `http` + ApiClient (token Bearer)
- **Stockage sécurisé** : flutter_secure_storage (token + user)

Les services `AnnonceService` et `AdminService` s’appuient sur le même `ApiClient` (token géré par `AuthProvider`).
