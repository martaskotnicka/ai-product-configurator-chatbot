<div align="center">

# AI Product Configurator Chatbot

**Chatbot AI, który z luźnego maila klienta tworzy gotową ofertę na regał przemysłowy.<br/>
Około 70 sekund zamiast kilku minut pracy handlowca.**

![n8n](https://img.shields.io/badge/n8n-1.120.4-EA4B71?logo=n8n&logoColor=white)
![Ollama](https://img.shields.io/badge/LLM-Ollama%20·%20qwen3%3A8b-000000?logo=ollama&logoColor=white)
![Docker](https://img.shields.io/badge/run%20with-Docker-2496ED?logo=docker&logoColor=white)
![Google Sheets](https://img.shields.io/badge/baza%20wariantów-Google%20Sheets-34A853?logo=googlesheets&logoColor=white)
![Gmail](https://img.shields.io/badge/output-Gmail%20draft-EA4335?logo=gmail&logoColor=white)
![Accuracy](https://img.shields.io/badge/trafność-16%2F16%20(100%25)-brightgreen)

Prototyp z pracy inżynierskiej *„Modelowanie i optymalizacja procesu konfiguracji wariantów produktowych”*<br/>
Politechnika Wrocławska, Wydział Mechaniczny, Zarządzanie i Inżynieria Produkcji, 2026<br/>
Autorka: **Marta Skotnicka** · Promotor: dr inż. Marek Mysior

</div>

---

> **TL;DR (English)**
>
> A no-code / low-code **AI product configurator** built in **n8n**. A customer describes their need in plain
> language (an e-mail or a phone-call transcript). A **local LLM (Ollama, qwen3:8b)** extracts 4 key features
> of the rack: type, wheels or feet, shelf type, reinforced or not. The workflow then looks up matching variants
> in a **Google Sheets** catalogue and writes a **ready-to-send offer as a Gmail draft**. On 16 test requests it
> picked the right variant every time, in about **73 s on average**, compared with about 240 s for a sales rep
> doing it by hand (roughly **3x faster**). The whole n8n instance (database, workflow, config) ships as a single
> Docker image: `docker build`, `docker run`, then open `localhost:5678`.

---

## Spis treści

1. [Problem, który rozwiązuje projekt](#problem-który-rozwiązuje-projekt)
2. [Jak to działa](#jak-to-działa)
3. [Szybki start](#szybki-start)
4. [Zapytania testowe](#zapytania-testowe)
5. [Architektura workflow](#architektura-workflow)
6. [Wiedza domenowa: reguły doboru wariantów](#wiedza-domenowa-reguły-doboru-wariantów)
7. [Wyniki](#wyniki)
8. [Zawartość obrazu Dockera](#zawartość-obrazu-dockera)
9. [Rozwiązywanie problemów](#rozwiązywanie-problemów)
10. [Roadmapa](#roadmapa)
11. [Struktura repozytorium](#struktura-repozytorium)
12. [Stack technologiczny](#stack-technologiczny)

---

## Problem, który rozwiązuje projekt

Małe i średnie firmy produkujące **wysoko konfigurowalne produkty** (w tym projekcie: modułowe regały rurowe
typu Trilogiq, czyli magazynowe, przepływowe FIFO i hybrydowe) mają wąskie gardło w **dziale sprzedaży**:

- **Klient nie zna katalogu.** Pisze maila w stylu *„potrzebujemy regału do ciężkich blach, który będzie stał
  na stałe”*. Nie zna nazw modeli, nie wie, czym jest listwa rolkowa ani kiedy potrzebne jest wzmocnienie.
- **Wiedza jest skupiona w kilku osobach.** Handlowiec musi znać cały katalog wariantów: rury, złączki,
  konektory, koła, prowadnice oraz reguły, które je łączą.
- **Sprzedaż skaluje się liniowo.** Dwa razy więcej klientów oznacza dwa razy więcej handlowców, a ich
  rekrutacja, szkolenie i etat to koszty stałe.
- **Dedykowane konfiguratory są drogie.** Duże firmy budują konfiguratory 3D, ale dla MŚP to zwykle zbyt
  kosztowne i trudne w utrzymaniu.

**Pomysł:** zbudować konfigurator **bez pisania aplikacji**, w narzędziu **no-code (n8n)**, z **lokalnym modelem
językowym**, który rozumie język klienta. Reguły doboru są przechowywane w zwykłym arkuszu, który handlowiec
może edytować samodzielnie, bez udziału programisty.

<table>
<tr><th width="50%">Proces manualny (BPMN z pracy)</th><th width="50%">Proces z konfiguratorem AI</th></tr>
<tr><td valign="top">

1. Handlowiec czyta zapytanie
2. Sprawdza kompletność cech
3. Ręcznie przeszukuje katalog i reguły
4. Pisze ofertę
5. Klient dostaje ją w następnym dniu roboczym

**Czas:** około **240 s** samej konfiguracji na zapytanie, przy pełnym zaangażowaniu pracownika

</td><td valign="top">

1. Treść maila trafia do chatbota
2. LLM wyodrębnia 4 cechy regału
3. Workflow filtruje bazę wariantów
4. Gotowa oferta trafia do wersji roboczych Gmaila
5. Handlowiec przegląda ją i klika „Wyślij”

**Czas:** około **73 s**, a pracownik w tym czasie zajmuje się czymś innym

</td></tr>
</table>

---

## Jak to działa

```mermaid
flowchart LR
    A["Zapytanie klienta<br/>(mail / transkrypcja rozmowy)"] --> B["Information Extractor<br/>Ollama · qwen3:8b"]
    B -->|"Typ · Kółka/Nóżki<br/>Półki · Wzmocnienie"| C["Google Sheets<br/>baza wariantów regałów"]
    C -->|"pasujące modele<br/>np. N° 15A-4, N° 53-2"| D["Code (JavaScript)<br/>składa listę ofertową"]
    D --> E["Gmail<br/>szkic oferty do klienta"]
```

### Przykład

**Zapytanie klienta:**

> *„Potrzebujemy mobilnego regału na kółkach do magazynu, będziemy na nim trzymać lekkie kartony,
> do 20 kg na półkę. Półki muszą być płaskie.”*

**Cechy wyodrębnione przez LLM:**

| Cecha | Wartość |
|---|---|
| Typ | `Magazynowy` |
| Kółka/Nóżki | `Kółka` |
| Półki | `Płyty` |
| Wzmocniony/Niewzmocniony | `Niewzmocniony` |

**Wynik:** modele **N° 15A-4** oraz **N° 53-2**. Do skrzynki trafia szkic:

```text
Temat: Oferta z regałami

Dziękujemy za zainteresowanie naszym asortymentem.
W odpowiedzi na Państwa zapytanie, przygotowaliśmy ofertę na poniższe modele regałów:
• N° 15A-4 - Cena: … zł netto
• N° 53-2 - Cena: … zł netto
W razie pytań lub potrzeby dostosowania oferty do Państwa potrzeb, pozostaję do dyspozycji.

Z poważaniem
Przedsiębiorstwo X
```

---

## Szybki start

Cała instancja n8n z pracy dyplomowej jest spakowana w jeden obraz Dockera: ta sama wersja n8n, ta sama baza
danych, ten sam workflow i ta sama konfiguracja.

### Wymagania

| Komponent | Zastosowanie | Uwagi |
|---|---|---|
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) lub Docker Engine | uruchomienie n8n | Windows, macOS, Linux |
| [Ollama](https://ollama.com/download) z modelem `qwen3:8b` | lokalny model językowy | około 5 GB; najlepiej z GPU, na CPU działa wolniej |
| około 8 GB wolnej pamięci RAM | model 8B | |

### Krok 1. Uruchomienie modelu językowego (Ollama)

**Opcja A: Ollama zainstalowana lokalnie**

```powershell
ollama pull qwen3:8b
```

**Opcja B: Ollama w Dockerze** (bez instalacji)

```powershell
docker run -d --name ollama -p 11434:11434 -v ollama:/root/.ollama ollama/ollama
```

```powershell
docker exec ollama ollama pull qwen3:8b
```

### Krok 2. Zbudowanie i uruchomienie konfiguratora

```powershell
git clone https://github.com/<twoj-login>/ai-product-configurator-chatbot.git
```

```powershell
cd ai-product-configurator-chatbot
```

```powershell
docker build -t ai-product-configurator .
```

```powershell
docker run -d --name ai-product-configurator -p 5678:5678 --add-host=host.docker.internal:host-gateway ai-product-configurator
```

> **Uwaga:** flaga `--add-host=host.docker.internal:host-gateway` pozwala n8n w kontenerze połączyć się z Ollamą
> na hoście (`http://host.docker.internal:11434`, tak jak w oryginalnej konfiguracji). Na Docker Desktop działa to
> również bez tej flagi, na Linuksie jest ona wymagana.

### Krok 3. Otwarcie n8n

1. Wejdź na **http://localhost:5678**.
2. Przy pierwszym uruchomieniu pojawi się ekran **„Set up owner account”**. Załóż własne konto
   (dowolny e-mail i hasło; dane pozostają lokalnie w kontenerze).
3. Otwórz workflow **„My workflow”**.
4. Kliknij **„Open chat”** na dole edytora i wklej jedno z [zapytań testowych](#zapytania-testowe).
5. Obserwuj, jak kolejne węzły kończą się sukcesem. Po kliknięciu węzła **Information Extractor** widać cechy
   wyodrębnione przez AI, a po kliknięciu **Get row(s) in sheet1** dopasowane modele.

### Alternatywa: Docker Compose

Plik [`docker-compose.yml`](docker-compose.yml) uruchamia konfigurator razem z Ollamą i automatycznie pobiera model:

```powershell
docker compose up -d --build
```

Pierwsze uruchomienie trwa dłużej ze względu na pobieranie modelu (około 5 GB). Postęp można śledzić poleceniem
`docker compose logs -f ollama-pull`.

### Zatrzymanie i usunięcie

```powershell
docker rm -f ai-product-configurator
```

> **Trwałość danych:** bez wolumenu każdy nowy kontener startuje od czystej kopii bazy z pracy. Aby zachować
> zmiany, dodaj `-v n8n_data:/home/node/.n8n` do polecenia `docker run`.

---

## Zapytania testowe

Zapytania należy wkleić do okna czatu w n8n. Oczekiwane modele wynikają z tabeli wariantów (Tabela 12 w pracy).

| # | Zapytanie (styl maila lub rozmowy) | Oczekiwane cechy | Oczekiwany model |
|:-:|---|---|---|
| 1 | *„Szukamy regału do magazynu na kartony z dokumentami, lekkie rzeczy, do 20 kg. Chcemy go przesuwać między pomieszczeniami, półki mają być płaskie.”* | Magazynowy · Kółka · Płyty · Niewzmocniony | **N° 15A-4**, **N° 53-2** |
| 2 | *„Potrzebujemy regału przepływowego FIFO do supermarketu przy linii produkcyjnej. Pojemniki wkładamy z tyłu, pobieramy z przodu. Regał stoi na stałe, pojemniki są ciężkie, ok. 120 kg na poziom.”* | Przepływowy · Nóżki · Listwy rolkowe · Wzmocniony | **N° 35-5** |
| 3 | *„Chcemy mobilny regał FIFO na listwach rolkowych, który będziemy przetaczać między stanowiskami, ładunek ciężki.”* | Przepływowy · Kółka · Listwy rolkowe · Wzmocniony | **N° 55-1** |
| 4 | *„Regał na stałe przykręcony do podłogi, półki z rurek, bo musimy go regularnie myć (branża spożywcza). Ładunki lekkie.”* | Magazynowy · Nóżki · Rurki · Niewzmocniony | **N° 26C-2** |
| 5 | *„W jednym regale chcemy mieć część półek przepływowych FIFO na rolkach i część zwykłych płaskich półek na kartony. Regał ma stać w miejscu.”* | Przepływowo-magazynowy · Nóżki · Listwy rolkowe i płyty · Wzmocniony | **N° 36-3** |

**Warte sprawdzenia:**

- **Zapytanie niekompletne** (np. *„potrzebuję regału”*): pokazuje, jak model radzi sobie przy braku informacji.
  Ten przypadek adresuje generator pytań uzupełniających opisany w [roadmapie](#roadmapa).
- **Transkrypcja rozmowy** z wtrąceniami, powtórzeniami i dygresjami: w testach z pracy również dawała 100% trafności.

> **Czas odpowiedzi:** na CPU jedno zapytanie trwa około 1-2 minut (qwen3:8b jest modelem rozumującym).
> Z GPU przetwarzanie jest znacznie szybsze.

---

## Architektura workflow

```mermaid
flowchart TB
    subgraph Docker["Kontener: ai-product-configurator (n8n 1.120.4)"]
        T["When chat message received<br/><i>Chat Trigger</i>"]
        IE["Information Extractor<br/><i>LangChain node</i>"]
        GS["Get row(s) in sheet1<br/><i>Google Sheets · 4 filtry</i>"]
        JS["Code in JavaScript<br/><i>agregacja do finalny_tekst</i>"]
        GM["Create a draft1<br/><i>Gmail · wersja robocza</i>"]
        T --> IE --> GS --> JS --> GM
        DB[("SQLite<br/>workflow · credentiale<br/>historia wykonań")]
    end
    OL["Ollama · qwen3:8b<br/>host.docker.internal:11434"] -. ai_languageModel .-> IE
    SH[("Arkusz Google<br/>warianty regałów")] -.-> GS
    MAIL["Skrzynka handlowca<br/>Wersje robocze"]
    GM -.-> MAIL
```

| # | Węzeł n8n | Funkcja | Uzasadnienie |
|:-:|---|---|---|
| 1 | **When chat message received** | Przyjmuje treść zapytania (mail lub transkrypcja) w polu *Chat message*. | Najprostszy interfejs do testów. Docelowo zastąpi go odczyt maili z Gmaila. |
| 2 | **Information Extractor** z **Ollama Chat Model** (`qwen3:8b`) | Zamienia swobodny tekst na **ustrukturyzowany JSON** z 4 atrybutami. Każdy atrybut ma rozbudowany opis domenowy (np. *„Wzmocniony: obciążenie powyżej 35 kg, dodatkowe rurki”*). Wszystkie 4 atrybuty są wymagane. | Model lokalny: dane klientów nie opuszczają firmy i nie ma kosztów za token. Opisy atrybutów to w praktyce **prompt engineering wiedzy inżynierskiej**. |
| 3 | **Get row(s) in sheet1** | Filtruje arkusz Google po 4 kolumnach: `Typ`, `Kółka/nóżki`, `Półki`, `Wzmocniony/ niewzmocniony`. Zwraca **wszystkie** pasujące wiersze. | Baza wariantów w arkuszu pozwala handlowcowi samodzielnie dopisywać nowe modele. |
| 4 | **Code in JavaScript** | Łączy znalezione modele (`Model`, `Cena`) w jeden blok tekstu `finalny_tekst`. | Kryteria może spełniać kilka wariantów, a oferta powinna wymienić wszystkie. |
| 5 | **Create a draft1** (Gmail) | Tworzy **szkic** wiadomości „Oferta z regałami”. | Człowiek pozostaje w pętli (*human-in-the-loop*): AI przygotowuje ofertę, handlowiec ją zatwierdza. |

> **Węzły pomocnicze:** na kanwie znajdują się również węzły niepodłączone do głównej ścieżki, m.in. *AI Agent*
> klasyfikujący zapytania jako „flow/simple”, *Schedule Trigger* z *Get many messages* do odczytu nieprzeczytanych
> maili, *Filter* oraz *Create a document*. Są to pozostałości eksperymentów i zalążek rozbudowy opisanej
> w rozdziale 4.2 pracy. Zostały zachowane celowo, ponieważ obraz odtwarza instancję 1:1.

---

## Wiedza domenowa: reguły doboru wariantów

Kluczowym elementem projektu nie jest sam model językowy, lecz **sformalizowanie wiedzy inżynierskiej**:
rozłożenie katalogu na komponenty i zapisanie reguł, które mogą stosować zarówno LLM, jak i arkusz.

**Komponenty systemu (katalog Trilogiq):** rury Ø 28,6 mm (stal powlekana PP, aluminium, stal nierdzewna,
wersje ESD), listwy rolkowe RR-400, prowadnice GC / GL-10 / GL-50, złączki (kątowe, krzyżowe, ślizgowe,
seria GT), konektory (F-M\*, GR-M\*, GT-M\*), koła (do 200 kg) oraz nóżki.

**Cechy wymuszające zastosowanie komponentów:**

| Rodzaj regału | Kółka | Nóżki | Dodatkowe rury | Półki: płyty | Półki: rurki | Listwy rolkowe |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Mobilny | ● | | | | | |
| Statyczny | | ● | | | | |
| Wzmocniony | | | ● | | | |
| Magazynowy | | | | ● | ● | |
| Przepływowy (FIFO) | | | | | | ● |
| Hybrydowy | | | ● | ● | | ● |

**16 zdefiniowanych wariantów** (pełna tabela z kodami rur, kół i konektorów znajduje się w pliku
[`data/warianty-regalow.csv`](data/warianty-regalow.csv)):

| Typ | Kółka/Nóżki | Półki | Wzmocnienie | Modele |
|---|---|---|---|---|
| Magazynowy | Kółka | Płyty | Nie | N° 15A-4, N° 53-2 |
| Magazynowy | Kółka | Płyty | Tak | N° 76-6 |
| Magazynowy | Nóżki | Płyty | Nie | N° 15A-1, N° 53-4, N° 15A-3, N° 53-1 |
| Magazynowy | Nóżki | Płyty | Tak | N° 15B-3, N° 70-3 |
| Magazynowy | Nóżki | Rurki | Nie | N° 26C-2 |
| Magazynowy | Nóżki | Rurki | Tak | N° 26-4, N° 26-1 |
| Przepływowy | Nóżki | Listwy rolkowe | Tak | N° 35-5 |
| Przepływowy | Kółka | Listwy rolkowe | Tak | N° 55-1 |
| Przepływowo-magazynowy | Nóżki | Listwy rolkowe i płyty | Tak | N° 36-3 |
| Przepływowo-magazynowy | Kółka | Listwy rolkowe i płyty | Tak | N° 54-3 |

Proces został również zamodelowany w notacji **BPMN** (wariant manualny i usprawniony) oraz metodą **IDEF0**
(kostka ICOM): wejście to zapytanie klienta, sterowanie to reguły doboru i katalog, mechanizm to działy
sprzedaży, R&D i konstrukcji, a wyjście to oferta.

---

## Wyniki

Ewaluację przeprowadzono na **16 syntetycznych zapytaniach** (8 maili i 8 transkrypcji rozmów telefonicznych),
wzorowanych na rzeczywistych zapytaniach ofertowych z Bazy Konkurencyjności.

| Metryka | Zapytania mailowe | Transkrypcje rozmów |
|---|:-:|:-:|
| Poprawnie dobrany wariant | **8 / 8** | **8 / 8** |
| Konfiguracje błędne lub niezidentyfikowane | 0 | 0 |
| Średni czas | **69 s** (zakres 45-88 s) | **77 s** (zakres 65-111 s) |

```mermaid
xychart-beta
    title "Średni czas konfiguracji jednego zapytania [s]"
    x-axis ["Konfigurator AI", "Proces manualny"]
    y-axis "sekundy" 0 --> 260
    bar [73, 240]
```

### Wnioski

| Obszar | Wniosek |
|---|---|
| **Czas** | Około **3x szybciej** niż konfiguracja ręczna, przy czym pracownik może w tym czasie wykonywać inne zadania. |
| **Trafność** | **100%** poprawnych dopasowań na kompletnych zapytaniach, zarówno mailowych, jak i z transkrypcji mowy. |
| **Standaryzacja** | Każde zapytanie przechodzi tę samą ścieżkę, dzięki czemu proces można mierzyć i optymalizować. |
| **Dane dla rozwoju produktu** | Zapytania i dobrane warianty można logować. Wariant często oferowany, a rzadko kupowany, to sygnał dla działu R&D. |
| **Ograniczenia** | Zapytania testowe były kompletne. Przy niepełnych danych system zwraca kilku kandydatów zamiast dopytać klienta. Są to badania wstępne, nie wdrożenie produkcyjne. |

---

## Zawartość obrazu Dockera

Obraz jest odtworzeniem **1:1** instancji, na której powstała praca.

| Element | Źródło w repozytorium | Uwagi |
|---|---|---|
| n8n **1.120.4** | `FROM n8nio/n8n:1.120.4` | ta sama wersja, bez migracji bazy |
| Baza SQLite (workflow, credentiale, historia wykonań, ustawienia) | `node/.n8n/database.sqlite` | |
| Konfiguracja n8n z kluczem szyfrowania credentiali | `node/.n8n/config` | wymagana do odszyfrowania credentiali |
| Skrypt startowy | `docker/entrypoint.sh` | przy pierwszym starcie resetuje konto właściciela, aby można było założyć własny login |

**Credentiale zapisane w bazie:**

| Credential | Zastosowanie | Gotowy do użycia |
|---|---|---|
| Ollama account 2 | model `qwen3:8b` pod adresem `http://host.docker.internal:11434` | tak, jeśli Ollama działa na hoście |
| Google Sheets account | odczyt arkusza z wariantami | tak, dopóki ważny jest token OAuth autorki |
| Gmail account 2 | tworzenie szkicu oferty | tak, dopóki ważny jest token OAuth autorki |
| Gmail account, Ollama account, Groq account | eksperymenty, nieużywane w głównej ścieżce | nie dotyczy |

**Zmienne środowiskowe** (można je nadpisać przez `-e NAZWA=wartość`):

| Zmienna | Wartość domyślna | Opis |
|---|---|---|
| `N8N_DEMO_RESET_OWNER` | `true` | `false` zachowuje oryginalne konto właściciela (logowanie wymaga znajomości jego hasła) |
| `GENERIC_TIMEZONE` / `TZ` | `Europe/Warsaw` | strefa czasowa |
| `N8N_SECURE_COOKIE` | `false` | umożliwia logowanie przez `http://<IP>:5678`, nie tylko przez `localhost` |

---

## Rozwiązywanie problemów

<details>
<summary><b>Information Extractor: <code>ECONNREFUSED</code> lub „fetch failed” przy połączeniu z Ollamą</b></summary>

<br/>

- Sprawdź, czy Ollama działa: pod adresem http://localhost:11434 powinien pojawić się komunikat *„Ollama is running”*.
- Uruchom kontener z flagą `--add-host=host.docker.internal:host-gateway` (wymagana na Linuksie).
- Na Linuksie Ollama zainstalowana z instalatora nasłuchuje tylko na `127.0.0.1`. Ustaw `OLLAMA_HOST=0.0.0.0`
  albo użyj Ollamy w Dockerze (opcja B).
- Sprawdź, czy model jest pobrany: `ollama list` powinno zwrócić `qwen3:8b`.

</details>

<details>
<summary><b>Google Sheets lub Gmail: błąd autoryzacji (401, „invalid_grant”)</b></summary>

<br/>

Tokeny OAuth zapisane w bazie należą do autorki i mogą wygasnąć. Aby podłączyć własne konto Google:

1. Utwórz arkusz Google i zaimportuj do niego plik [`data/warianty-regalow.csv`](data/warianty-regalow.csv)
   (opcjonalnie dodaj kolumnę `Cena`, z której korzysta węzeł Code).
2. W n8n przejdź do **Credentials**, wybierz **Google Sheets account** lub **Gmail account 2** i kliknij
   **Reconnect** albo utwórz nowe credentiale zgodnie z [dokumentacją n8n](https://docs.n8n.io/integrations/builtin/credentials/google/).
3. W węźle **Get row(s) in sheet1** wskaż swój arkusz.

Samą warstwę AI można przetestować bez Google: kliknij węzeł **Information Extractor**, uruchom **Test step**
i sprawdź wyodrębnione cechy.

</details>

<details>
<summary><b>Brak ekranu zakładania konta lub problem z logowaniem</b></summary>

<br/>

Reset konta wykonuje się tylko przy **pierwszym** uruchomieniu danego kontenera (lub wolumenu).
Usuń kontener (oraz ewentualnie wolumen) i uruchom go ponownie:

```powershell
docker rm -f ai-product-configurator
```

</details>

<details>
<summary><b>Port 5678 jest zajęty</b></summary>

<br/>

Zmień port po stronie hosta, np. `-p 5680:5678`, i otwórz http://localhost:5680.

</details>

<details>
<summary><b>Długi czas odpowiedzi</b></summary>

<br/>

Model `qwen3:8b` uruchomiony wyłącznie na CPU potrzebuje od 1 do 3 minut na zapytanie. Jest to zachowanie
oczekiwane; w badaniach z pracy średnia wynosiła około 70 s. Przetwarzanie przyspiesza GPU (Ollama wykrywa
je automatycznie; w Docker Compose należy odkomentować sekcję `deploy` przy usłudze `ollama`).

</details>

---

## Roadmapa

Rozwinięty proces opisany w rozdziale 4.2 pracy:

```mermaid
flowchart LR
    M["Nowy mail<br/>w skrzynce handlowca"] --> X["Ekstrakcja cech"]
    X --> K{"Komplet<br/>4 cech?"}
    K -- tak --> S["Dobór wariantu"] --> O["Szkic oferty"]
    K -- nie --> Q["Generator pytań<br/>uzupełniających"] --> R["Mail zwrotny<br/>do klienta"] --> M
```

- [x] Ekstrakcja cech z maili i transkrypcji (lokalny LLM)
- [x] Dobór wariantu z arkusza i szkic oferty w Gmailu
- [ ] Automatyczny odczyt nieprzeczytanych maili (*Schedule Trigger* i *Gmail*; węzły są już na kanwie)
- [ ] Weryfikacja kompletności cech i **generator pytań uzupełniających**
- [ ] Priorytetyzacja **bestsellerów**, gdy pasuje kilka wariantów
- [ ] Logowanie zapytań do bazy danych (data warehouse) i analityka popularności wariantów dla R&D
- [ ] Dynamiczna wycena (segment klienta, historia interakcji)
- [ ] Konfiguracja wymiarów (wysokość, szerokość, głębokość, liczba poziomów)

---

## Struktura repozytorium

```text
ai-product-configurator-chatbot/
├── Dockerfile               # obraz: n8n 1.120.4 + folder domowy n8n z pracy
├── docker-compose.yml       # opcjonalnie: konfigurator + Ollama + pobranie modelu
├── docker/
│   └── entrypoint.sh        # reset konta właściciela przy pierwszym starcie
├── data/
│   └── warianty-regalow.csv # 16 wariantów regałów (Tabela 12 z pracy)
└── node/                    # oryginalny folder domowy użytkownika `node` z kontenera n8n
    └── .n8n/
        ├── config           # klucz szyfrowania credentiali
        ├── database.sqlite  # workflow, credentiale, historia wykonań
        └── nodes/           # brak community nodes
```

---

## Stack technologiczny

| Obszar | Technologie |
|---|---|
| Automatyzacja | n8n (low-code), LangChain nodes (Information Extractor) |
| Model językowy | Ollama, Qwen3 8B (lokalnie) |
| Integracje | Google Sheets (baza wiedzy), Gmail API |
| Logika | JavaScript |
| Infrastruktura | Docker, Docker Compose, SQLite |
| Modelowanie procesów | BPMN, IDEF0 |

---

<div align="center">

**Marta Skotnicka** · Politechnika Wrocławska, 2026

*Jeśli ten projekt Cię zaciekawił, chętnie opowiem o nim więcej na rozmowie.*

</div>
