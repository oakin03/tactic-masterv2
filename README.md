# Tactic Master v2

Mobile football manager game built with **Flutter and Firebase**, the successor of
[tactic-master](https://github.com/oakin03/tactic-master) (React Native).
Players build their club, train and line up their squad, play league seasons and tournaments, and compete in online matches.

## Features
- **Club:** onboarding, club identity (crest and kit), club overview, history and trophies
- **Squad:** procedurally generated players with attributes, training and facilities
- **Matches:** match engine with momentum and match statistics, fixtures and league seasons
- **Tactics:** lineup and formation management
- **Online:** online matches, matchmaking and tournaments
- **Progression:** achievements, daily rewards and a season pass
- **Shop:** in-game currency and packs. Real-money purchases are verified server-side by a Cloudflare Worker
- **Security:** Firestore security rules with tests, Firebase App Check (Play Integrity in release builds)

## Tech stack
| Area | Technologies |
|---|---|
| App | Flutter, Dart |
| Backend | Firebase (Firestore, App Check), Cloudflare Workers (TypeScript) |
| Quality | Flutter tests, Firestore rules tests, GitHub Actions CI |

## Project structure
```
lib/core/          Shared utilities
lib/features/      Feature modules (club, match, player, tactics, training, tournament, online_match, shop, season_pass, ...)
workers/           Cloudflare Worker: purchase verification, online match engine, matchmaking, tournaments
firestore.rules    Firestore security rules (tested in firestore-tests/)
test/              Flutter tests
docs/SETUP_NOTES.md  Account-specific setup steps (Cloudflare, App Check)
```

## Getting started
```bash
flutter pub get
flutter run
```
Firebase, Cloudflare Worker and App Check configuration steps are in [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md) and [`workers/README.md`](workers/README.md).

---

# Tactic Master v2

**Flutter ve Firebase** ile geliştirilmiş mobil futbol menajerlik oyunu. React Native ile yazılan [tactic-master](https://github.com/oakin03/tactic-master) projesinin devamı.
Oyuncular kulüplerini kuruyor, kadrolarını çalıştırıp sahaya diziyor, lig sezonları ve turnuvalar oynuyor, çevrim içi maçlarda yarışıyor.

## Özellikler
- **Kulüp:** ilk kurulum, kulüp kimliği (arma ve forma), kulüp özeti, geçmiş ve kupalar
- **Kadro:** özellikleri prosedürel olarak üretilen oyuncular, antrenman ve tesisler
- **Maçlar:** momentum ve istatistik içeren maç motoru, fikstür ve lig sezonları
- **Taktik:** kadro ve diziliş yönetimi
- **Çevrim içi:** online maçlar, eşleştirme ve turnuvalar
- **İlerleme:** başarımlar, günlük ödüller ve sezon bileti
- **Mağaza:** oyun içi para ve paketler. Gerçek parayla yapılan satın almalar bir Cloudflare Worker üzerinden sunucu tarafında doğrulanıyor
- **Güvenlik:** testleri yazılmış Firestore güvenlik kuralları ve Firebase App Check

## Çalıştırma
```bash
flutter pub get
flutter run
```
Firebase, Cloudflare Worker ve App Check kurulum adımları [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md) dosyasında.
