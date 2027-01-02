# SOHIS Mobile 0.34.0 – wersja testowa

## Wymiana tekstu z Windows
Połącz telefon bezpośrednio przez Wi-Fi lub VPN. W SOHIS 0.34 na Windowsie wybierz Konta → Telefon → Pokaż połączone urządzenia → Udostępnij ekran i pliki. Uwaga, na pięć minut telefon otrzyma również dostęp do ekranu i folderu udostępniania. Kliknięcia wymagają dodatkowej zgody. Zamknięcie okna kończy sesję.

W zakładce Pulpit na telefonie lub w oknie udostępniania na Windowsie wybierz wysyłanie tekstu. Po drugiej stronie użyj przycisku kopiowania. Limit wynosi 4096 znaków. SOHIS nie obserwuje schowka w tle. Nie przesyłaj haseł. Tekst jest dostępny wyłącznie w bieżącej sesji.

Wersja iOS z kompilacji GitHub wymaga podpisania przez Apple. Testowe pakiety Androida z różnych kompilacji mogą mieć różne klucze podpisu. Przed aktualizacją zachowaj działającą instalację i dane.

## Bezpośrednie połączenie z Windows
1. Zainstaluj SOHIS Windows 0.34.0. Powiedz „SOHIS, sparuj telefon”.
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

## 0.23.0 – Intelligence & Control (test)
- Android i iPhone: podgląd głównego ekranu PC odświeżany co 3 sekundy, pojedyncze kliknięcia po osobnej zgodzie właściciela, pobieranie plików z jawnie udostępnionego folderu do 256 MiB.
- Windows: Konta → Telefon → Pokaż połączone urządzenia → Udostępnij ekran i pliki na 5 minut. Wybierz urządzenie, opcjonalnie zezwól na kliknięcia, rozpocznij sesję. Zamknięcie okna kończy dostęp. Sesja nie przetrwa restartu. Nie udostępniaj podczas wyświetlania danych wrażliwych.
- Dostęp bez Raspberry Pi, przez dotychczasowe szyfrowane połączenie bezpośrednie. Inne urządzenia nie otrzymują dostępu.
- Historia rozmowy mobilnej (pytania i odpowiedzi) w telefonie; w Windows dotychczasowa historia rozmów pozwala odnaleźć sesję mobilną. Nie ma jeszcze pełnej synchronizacji wszystkich rozmów, automatyzacji i transmisji wideo z telefonu.
- IPA nadal wymaga podpisania; wersje testowe wymagają sprawdzenia na urządzeniach.

## 0.26.0
Skrót studia prezentacji Windows przez istniejące bezpośrednie parowanie; podgląd ekranu tylko w autoryzowanej sesji zdalnej. Zachowano pozostałe funkcje. iOS: kompilacja wymaga podpisania na urządzenie.
