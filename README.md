# SOHIS Mobile 0.21.0 – Mobile Control

## Bezpośrednie połączenie z Windows
1. Zainstaluj SOHIS Windows 0.21.0. Powiedz „SOHIS, sparuj telefon”.
2. Wybierz adres IPv4 laptopa: Wi-Fi w domu albo Tailscale, jeżeli chcesz korzystać poza domem. Wpisz nazwę telefonu. Generuj QR.
3. Na iPhonie zeskanuj QR w aplikacji, na Androidzie wklej pełny tajny link. Link zawiera klucz i odcisk certyfikatu TLS. Nie udostępniaj go.
4. Jeśli Zapora Windows zapyta o SOHIS, zezwól tylko w zaufanej sieci. Port TCP 48177. Nie przekierowuj go publicznie na routerze.
5. Komputer musi być włączony. Aplikacja odświeża stan, kiedy jest otwarta. Poza domem używaj VPN na obu urządzeniach.

Wbudowany serwer TLS używa lokalnego certyfikatu przypiętego do linku parowania oraz klucza AES-GCM. Bezpośredni profil jest niezależny dla każdego telefonu. Nie trzeba instalować dodatkowej usługi ani domeny. Adres IP może wymagać nowego parowania po zmianie sieci. Stare profile HTTPS Raspberry Pi/NAS są nadal obsługiwane.

## Funkcje
- Rozmowa przez model AI komputera (także jego tryb lokalny), historia odpowiedzi, zadania, notatki, sterowanie głosem, odczyt odpowiedzi przez TTS.
- Android dyktowanie przyciskiem, iOS dyktowanie klawiaturą systemową.
- Stan baterii i pamięci, ręczne wysłanie stanu do Windows.
- Wybór pliku i wysłanie na Windows (limit 1 MB). Pliki trafiają do podkatalogu mobile-files danych SOHIS, nie są automatycznie uruchamiane.
- Android: dotychczasowe powiadomienia z wybranych aplikacji; iOS: brak dostępu do powiadomień innych aplikacji.
- Bez automatycznego skanowania plików prywatnych. Bez samoczynnego uruchamiania innych aplikacji na telefonie. Bez samodzielnego AI przy wyłączonym komputerze.
- Android w tej wersji wkleja link ręcznie; iOS ma skaner QR. Nie ma automatycznego wykrywania komputerów w sieci ani pracy zawsze w tle.

## Kompilacja
Android SDK 35 / build-tools 35.0.0, JDK 17; Android/build.sh. iOS 17+, projekt Xcode w SOHIS-iOS; IPA z GitHub Actions wymaga podpisania.
Stary węzeł: SOHIS-Web (Docker) i test tests/relay-test.mjs.
## 0.22.0 – Inteligencja telefonu (wersja testowa)
- Android i iOS: ten sam profil bezpośredni Windows przez Wi-Fi albo VPN, bez węzła. Dotychczasowe profile Raspberry Pi/NAS pozostają.
- Na Windows: „Sohis, sparuj telefon”, wybierz adres Wi-Fi lub VPN. W telefonie dodaj profil i wklej pełny link HTTPS z QR (iPhone także skanuje QR). Klucza nie udostępniaj. Jeżeli połączenie nie działa, zezwól SOHIS na połączenia przychodzące w prywatnej sieci Windows, port TCP 48177. Nie przekierowuj portu na publiczny internet.
- Wybrane pliki/filmy do 256 MiB: szyfrowane fragmenty przez bezpośredni profil do folderu mobile-files w danych SOHIS. Wymaga Windows 0.22.0.
- Zakładka Inteligencja: niezależna rozmowa przez OpenAI API (własny klucz, rozliczanie API), wybrane zdjęcia i zrzuty, analiza i TTS. Klucze są przechowywane w systemowym magazynie. iPhone ma lokalny OCR, przypomnienia, kalendarz i skrót otwarcia. Android ma analizę OCR przez API oraz tworzenie wydarzenia w aplikacji kalendarza.
- Notatka do PC: ręczne przesłanie pierwszych 300 znaków odpowiedzi. Nie jest to pełna automatyczna synchronizacja pamięci.
- iOS nie ma dostępu do powiadomień innych aplikacji ani wszystkich plików. Android nadal wymaga świadomego zezwolenia na przekazywanie nazw aplikacji.
- IPA wymaga podpisania przez użytkownika; nie jest opublikowana w App Store. APK testowy wymaga zgodności klucza z wcześniejszą instalacją.
