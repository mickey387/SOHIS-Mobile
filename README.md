# SOHIS Mobile 0.20.0

Android i iPhone — niebieski kokpit, animowane oko, stan połączenia, zadania, historia potwierdzeń, sterowanie głosem asystenta. Dotychczasowe funkcje są zachowane.

## Profile i własny węzeł
Aplikacja nie ma wpisanego adresu Dawida ani Xochisa. Każdy użytkownik może w sekcji **Konta / Węzły** (Android) lub **Połączenie** (iOS) dodać nazwę i link HTTPS z parowania wygenerowany przez SOHIS na komputerze. Dotychczasowy profil zostanie zachowany. Przełączenie profilu zmienia tylko urządzenie docelowe. Klucze są przechowywane szyfrowane w Android Keystore lub w iOS Keychain. Dla ochrony prywatności Android po przełączeniu profilu wyłącza przekazywanie powiadomień do czasu ponownego świadomego włączenia. iPhone nie może czytać powiadomień innych aplikacji; pozostaje ręczne wysyłanie powiadomień.

## Raspberry Pi / NAS
Użyj katalogu SOHIS-Web. Dla każdego niezależnego użytkownika uruchom oddzielną instancję (osobny katalog danych, admin token, port i host HTTPS).
1. Skopiuj ten katalog na Raspberry Pi z systemem 64-bit i Docker Compose.
2. Skopiuj .env.example jako .env; ustaw własny losowy SOHIS_PAIR_ADMIN (np. wygeneruj przez openssl rand -hex 32) oraz UID/GID konta uruchamiającego kontener.
3. Utwórz katalogi data oraz nas-backup, nadaj własność kontu z ustawionym UID/GID. Jeśli chcesz kopię na własnym NAS, zamontuj jego udział na Pi, ustaw SOHIS_NAS_HOST_DIR na faktycznie zamontowany, oddzielny katalog i SOHIS_NAS_BACKUP_DIR=/nas-backup. Nie ustawiaj SQLite bezpośrednio na SMB/NFS; aplikacja tworzy poprawną kopię bazy na NAS.
4. Uruchom docker compose up -d. Domyślnie port 8788 jest osiągalny tylko z samego Pi. Użyj własnego poprawnego HTTPS, np. reverse proxy z TLS lub Tailscale Serve; nie wystawiaj surowego HTTP w internecie. Ustaw osobny host dla każdej instancji, bez dodatkowej ścieżki.
5. Na komputerze SOHIS: Konta → Telefon → Połącz. Podaj adres HTTPS tego węzła i kod SOHIS_PAIR_ADMIN. Zeskanuj kod QR iPhone'em albo wklej link do Androida. Nie wprowadzaj adresu ani klucza do GitHub.
6. Komputer synchronizuje zaszyfrowane zadania i stan co 15 sekund. Przy wyłączonym komputerze węzeł przechowuje kolejkę.

Kopia NAS dotyczy szyfrowanej skrzynki i ostatniego stanu węzła, nie całej zawartości dysków PC ani całej pamięci SOHIS. Nie zmieniaj istniejącego węzła Dawida. Jeśli rejestrujesz nowe parowanie na tym samym węźle, poprzednie klucze w tej instancji zostaną unieważnione przez istniejący protokół — stąd osobne instancje dla różnych użytkowników.

## Kompilacja
- Android: Android SDK 35, build-tools 35.0.0 i JDK 17; w Android uruchom bash build.sh. Aby zaktualizować poprzednią aplikację bez usunięcia danych, podpisz aktualizację tym samym kluczem. Losowy klucz testowy GitHub nie zapewni zgodności z wcześniejszym APK.
- iPhone: Xcode, iOS 17+, otwórz SOHIS-iOS/SOHISMobile.xcodeproj i podpisz własnym Apple ID/Team. GitHub Actions przygotowuje niepodpisany IPA; do instalacji potrzebny podpis.
- PWA: działająca strona węzła HTTPS w Safari → Udostępnij → Do ekranu początkowego. Nie wymaga IPA. Każdy host zachowuje własne klucze.
- Test węzła: node tests/relay-test.mjs (Node 22 lub nowszy).

Nie wymaga zmiany modelu AI ani trybu online na komputerze. Dostępne polecenia mobilne pozostają ograniczone do bezpiecznych operacji dotychczasowego protokołu.
