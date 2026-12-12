# Vault Wars: Polityka prywatności

[English version](#privacy-policy-in-english)



## Kto odpowiada za dane?

Administratorem danych związanych z grą Vault Wars jest jej wydawca, Krzysztof Pasiek. Kontakt w sprawach prywatności: <krzych3d@gmail.com>.

## Gra lokalna

Gra nie wymaga konta. Ustawienia, odblokowane elementy i postęp są zapisywane lokalnie. Dane gry na telefonie możesz usunąć za pomocą opcji „Wyczyść dane” w ustawieniach aplikacji w Androidzie. Usunięcie tych danych usuwa także postęp zapisany na tym urządzeniu.

## Pojedynki online

Jeśli wybierzesz pojedynek przez internet, serwer pośredniczący otrzyma losowy kod pokoju, identyfikatory ponownego połączenia i informacje potrzebne do synchronizacji meczu, takie jak polecenia i stan rozgrywki. Informacje o meczu są przekazywane zaproszonemu graczowi. Gra nie ma czatu i nie podaje przeciwnikowi Twoich danych konta Google.

Przycisk „Wklej kod” odczytuje schowek dopiero po naciśnięciu. Gra rozpoznaje kod lokalnie i dołącza do pokoju po wybraniu „Dołącz”; serwer nie otrzymuje całej wklejonej wiadomości.

Połączenie z serwerem online jest szyfrowane w trakcie przesyłania (WSS/TLS). Infrastrukturę zapewnia Cloudflare. Dostawca infrastruktury widzi techniczne dane połączenia, takie jak adres IP. Rejestrowanie żądań i śledzenie wywołań aplikacji w usłudze Workers są wyłączone dla tego serwera. Korzystanie z infrastruktury może wiązać się z przetwarzaniem danych poza EOG. Zabezpieczenia opisuje [umowa o przetwarzaniu danych Cloudflare](https://www.cloudflare.com/cloudflare-customer-dpa/).

## Jak długo przechowywane są dane?

Pokój, do którego nikt nie dołączył, wygasa po 10 minutach. Pokój po rozpoczęciu pojedynku wygasa najpóźniej godzinę od połączenia graczy; może zostać zamknięty wcześniej, np. po upływie okna ponownego połączenia. Po wygaśnięciu wpis jest usuwany z używanej bazy. Identyfikatory pokoju i połączenia mogą pozostawać w kopiach do odzyskiwania SQLite przez maksymalnie 30 dni. Serwer pośredniczy w przesyłaniu przebiegu meczu, nie zapisuje jego historii w bazie pokoi.

## Po co przetwarzamy dane i jakie masz prawa?

Dane potrzebne do pojedynku są przetwarzane w celu zapewnienia funkcji online, którą wybierasz (art. 6 ust. 1 lit. b RODO). Bez tych danych możesz nadal grać w trybach lokalnych. Jeśli napiszesz do nas, przetworzymy Twój adres e-mail i treść wiadomości, aby odpowiedzieć i prowadzić sprawę (art. 6 ust. 1 lit. f RODO). Korespondencję przechowujemy przez czas potrzebny do rozpatrzenia sprawy, a dłużej tylko jeśli wymagają tego przepisy lub jest to potrzebne do dochodzenia lub obrony roszczeń.

Możesz poprosić o dostęp do danych, sprostowanie, usunięcie, ograniczenie przetwarzania lub przeniesienie danych, gdy te prawa mają zastosowanie. Możesz również wnieść sprzeciw wobec przetwarzania opartego na uzasadnionym interesie oraz skargę do organu nadzorczego (w Polsce do [Prezesa UODO](https://uodo.gov.pl/)). W sprawie usunięcia danych napisz na adres kontaktowy. Nie wysyłaj haseł ani aktywnych kodów zaproszeń.



## Privacy policy in English

The controller for Vault Wars is its publisher, Krzysztof Pasiek. For privacy requests, contact <krzych3d@gmail.com>.

### Local play

Vault Wars does not require an account. Settings, unlocks and progress are stored on your device. You can erase that local data by clearing the app’s storage in Android settings; this also erases progress saved on that device.

### Optional online duels

The relay receives random room codes, reconnection tokens and data needed to synchronize the duel, such as game actions and match state. Match information is transmitted to the invited player. Vault Wars does not offer chat or reveal your Google account details to your opponent. “Paste code” reads the clipboard only when tapped and extracts the invite locally. The relay does not receive the full pasted message.

Connections to the online relay are encrypted in transit with WSS/TLS. Cloudflare provides the relay infrastructure and sees connection metadata such as IP addresses. Workers request logging and tracing are disabled for this relay. Data may be processed outside the EEA; see [Cloudflare’s Data Processing Addendum](https://www.cloudflare.com/cloudflare-customer-dpa/) for safeguards.

### Retention and your rights

Invites expire after 10 minutes if no opponent joins. A matched room expires no later than one hour after players are paired and can be closed sooner, such as when a reconnect window ends. Expired records are removed from the live database; room and connection identifiers can remain in SQLite recovery backups for up to 30 days. Match history is not stored in the relay’s room database.

We process the necessary online match data to provide the feature you request (GDPR Article 6(1)(b)). You can play other modes without it. If you email us, we use your address and message to handle your inquiry (Article 6(1)(f)). We retain correspondence for as long as needed to resolve the inquiry and longer only where required by law or needed for legal claims.

Where applicable, you may request access, correction, erasure, restriction or portability, object to processing based on legitimate interests, and lodge a complaint with a data protection authority. Email the privacy contact to exercise your rights. Do not send passwords or active invite codes.
