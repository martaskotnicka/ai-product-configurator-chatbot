<div align="center">

# 🤖 AI Product Configurator Chatbot

### Chatbot AI, który z luźnego maila klienta robi gotową ofertę na regał przemysłowy — w ~70 sekund zamiast kilku minut pracy handlowca.

![n8n](https://img.shields.io/badge/n8n-1.120.4-EA4B71?logo=n8n&logoColor=white)
![Ollama](https://img.shields.io/badge/LLM-Ollama%20·%20qwen3%3A8b-000000?logo=ollama&logoColor=white)
![Docker](https://img.shields.io/badge/run%20with-Docker-2496ED?logo=docker&logoColor=white)
![Google Sheets](https://img.shields.io/badge/baza%20wariantów-Google%20Sheets-34A853?logo=googlesheets&logoColor=white)
![Gmail](https://img.shields.io/badge/output-Gmail%20draft-EA4335?logo=gmail&logoColor=white)
![Accuracy](https://img.shields.io/badge/trafność-16%2F16%20(100%25)-brightgreen)

**Prototyp z pracy inżynierskiej** · *„Modelowanie i optymalizacja procesu konfiguracji wariantów produktowych”*
Politechnika Wrocławska, Wydział Mechaniczny · Zarządzanie i Inżynieria Produkcji · 2026
Autorka: **Marta Skotnicka** · Promotor: dr inż. Marek Mysior

</div>

---

> **🇬🇧 TL;DR for non-Polish readers**
> A no-code / low-code **AI product configurator** built in **n8n**. A customer describes their need in plain language (an e-mail or a phone-call transcript). A **local LLM (Ollama, qwen3:8b)** pulls out 4 key features of the rack (type, wheels/feet, shelf type, reinforced or not). The workflow then looks up matching variants in a **Google Sheets** catalogue and writes a **ready-to-send offer as a Gmail draft**. On 16 test requests it picked the right variant **every time**, in **~73 s on average**, against ~240 s for a sales rep doing it by hand (about **3× faster**). The whole n8n instance (database, workflow, config) ships as one Docker image: `docker build` + `docker run`, then open `localhost:5678`.

---

## 📑 Spis treści

1. [Problem, który rozwiązuje projekt](#-problem-który-rozwiązuje-projekt)
2. [Jak to działa — w 30 sekund](#-jak-to-działa--w-30-sekund)
3. [Szybki start (docker run)](#-szybki-start-docker-run)
4. [Przetestuj sam — gotowe zapytania](#-przetestuj-sam--gotowe-zapytania)
5. [Architektura workflow krok po kroku](#-architektura-workflow-krok-po-kroku)
6. [Wiedza domenowa: reguły doboru wariantów](#-wiedza-domenowa-reguły-doboru-wariantów)
7. [Wyniki](#-wyniki)
8. [Co jest w obrazie Dockera](#-co-jest-w-obrazie-dockera)
9. [Rozwiązywanie problemów](#-rozwiązywanie-problemów)
10. [Roadmapa](#-roadmapa)
11. [Struktura repozytorium](#-struktura-repozytorium)

---

## 🎯 Problem, który rozwiązuje projekt

Małe i średnie firmy produkujące **wysoko konfigurowalne produkty** (tu: modułowe regały rurowe
typu Trilogiq: magazynowe, przepływowe FIFO i hybrydowe) mają wąskie gardło w **dziale sprzedaży**:

- 📨 Klient pisze maila w stylu *„potrzebujemy regału do ciężkich blach, który będzie stał na stałe”*.
  Nie zna nazw modeli, nie wie, co to listwa rolkowa ani kiedy potrzebne jest wzmocnienie.
- 🧠 Handlowiec musi znać **cały katalog wariantów**: rury, złączki, konektory, koła, prowadnice
  i reguły, które je łączą. Taka wiedza siedzi w głowie 1–2 osób w firmie.
- 📈 Sprzedaż skaluje się **liniowo**: 2× więcej klientów to 2× więcej handlowców, a ich rekrutacja,
  szkolenie i etat to koszty stałe.
- 🏢 Duże firmy budują dedykowane konfiguratory 3D. Dla MŚP to zwykle za drogie i za trudne w utrzymaniu.

**Pomysł:** zbudować konfigurator **bez pisania aplikacji**, w narzędziu **no-code (n8n)**,
z **lokalnym modelem językowym**, który rozumie język klienta. Reguły doboru trzymamy w zwykłym
arkuszu, który handlowiec może edytować sam, bez programisty.

<table>
<tr><th>❌ Proces manualny (BPMN z pracy)</th><th>✅ Proces z konfiguratorem AI</th></tr>
<tr><td>

1. Handlowiec czyta zapytanie
2. Sprawdza kompletność cech
3. Ręcznie przeszukuje katalog i reguły
4. Pisze ofertę
5. Klient dostaje ją **w następnym dniu roboczym**

⏱️ ~**240 s** samej konfiguracji na zapytanie, przy pełnym zaangażowaniu pracownika

</td><td>

1. Treść maila trafia do chatbota
2. LLM wyciąga 4 cechy regału
3. Workflow filtruje bazę wariantów
4. Gotowa oferta ląduje w **wersjach roboczych Gmaila**
5. Handlowiec tylko ją przegląda i klika „Wyślij”

⏱️ ~**73 s**, w tym czasie pracownik zajmuje się czymś innym

</td></tr>
</table>

---

## ⚡ Jak to działa — w 30 sekund

```mermaid
flowchart LR
    A["💬 Zapytanie klienta<br/>(mail / transkrypcja rozmowy)"] --> B["🧠 Information Extractor<br/>Ollama · qwen3:8b"]
    B -->|"Typ · Kółka/Nóżki<br/>Półki · Wzmocnienie"| C["📊 Google Sheets<br/>baza wariantów regałów"]
    C -->|"pasujące modele<br/>np. N° 15A-4, N° 53-2"| D["⚙️ Code (JavaScript)<br/>składa listę ofertową"]
    D --> E["✉️ Gmail<br/>szkic oferty do klienta"]
```

**Przykład:**

> 📨 *„Potrzebujemy mobilnego regału na kółkach do magazynu, będziemy na nim trzymać lekkie kartony,
> do 20 kg na półkę. Półki muszą być płaskie.”*

| Cecha wyekstrahowana przez LLM | Wartość |
|---|---|
| Typ | `Magazynowy` |
| Kółka/Nóżki | `Kółka` |
| Półki | `Płyty` |
| Wzmocniony/Niewzmocniony | `Niewzmocniony` |

➡️ Wynik: **N° 15A-4** oraz **N° 53-2**. Do skrzynki trafia szkic:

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

## 🚀 Szybki start (docker run)

Cała instancja n8n z pracy dyplomowej (ta sama wersja n8n, ta sama baza danych, ten sam workflow
i konfiguracja) jest spakowana w jeden obraz Dockera.

### Wymagania

| Co | Po co | Uwagi |
|---|---|---|
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) / Docker Engine | uruchomienie n8n | Windows, macOS, Linux |
| [Ollama](https://ollama.com/download) + model `qwen3:8b` | lokalny „mózg” chatbota | ~5 GB, najlepiej z GPU; na samym CPU działa, tylko wolniej |
| ~8 GB RAM wolnego | model 8B | |

### 1️⃣ Uruchom model językowy (Ollama)

**Opcja A, Ollama zainstalowana na komputerze:**

```powershell
ollama pull qwen3:8b
```

**Opcja B, Ollama też w Dockerze** (nic nie instalujesz):

```powershell
docker run -d --name ollama -p 11434:11434 -v ollama:/root/.ollama ollama/ollama
```

```powershell
docker exec ollama ollama pull qwen3:8b
```

### 2️⃣ Zbuduj i uruchom konfigurator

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

> `--add-host=host.docker.internal:host-gateway` pozwala n8n w kontenerze dostać się do Ollamy na
> hoście (`http://host.docker.internal:11434`, tak jak w oryginalnej konfiguracji). Na Docker Desktop
> działa to i bez tej flagi, na Linuksie jest wymagana.

### 3️⃣ Otwórz n8n

1. Wejdź na **http://localhost:5678**.
2. Przy pierwszym starcie zobaczysz ekran **„Set up owner account”**. Załóż **własne** konto
   (dowolny e-mail i hasło, wszystko zostaje lokalnie w kontenerze).
3. Otwórz workflow **„My workflow”**.
4. Kliknij **„Open chat”** na dole edytora i wklej jedno z [zapytań testowych](#-przetestuj-sam--gotowe-zapytania).
5. Obserwuj, jak kolejne węzły zapalają się na zielono 🟢. Po kliknięciu węzła **Information Extractor**
   zobaczysz cechy wyciągnięte przez AI, a po kliknięciu **Get row(s) in sheet1** dopasowane modele.

### Alternatywa: wszystko jednym poleceniem (Docker Compose)

Plik [`docker-compose.yml`](docker-compose.yml) stawia konfigurator **i** Ollamę, a do tego sam pobiera model:

```powershell
docker compose up -d --build
```

(Pierwszy start trwa dłużej, bo pobiera się ~5 GB modelu. Postęp: `docker compose logs -f ollama-pull`.)

### Zatrzymanie / sprzątanie

```powershell
docker rm -f ai-product-configurator
```

> 💾 Bez wolumenu każdy nowy kontener startuje od czystej kopii bazy z pracy. Zmiany chcesz zachować?
> Dodaj `-v n8n_data:/home/node/.n8n` do `docker run`.

---

## 🧪 Przetestuj sam — gotowe zapytania

Wklej do okna czatu w n8n. Oczekiwane modele wynikają z tabeli wariantów (Tabela 12 w pracy).

| # | Zapytanie (styl maila / rozmowy) | Oczekiwane cechy | Oczekiwany model |
|---|---|---|---|
| 1 | *„Szukamy regału do magazynu na kartony z dokumentami, lekkie rzeczy, do 20 kg. Chcemy go przesuwać między pomieszczeniami, półki mają być płaskie.”* | Magazynowy · Kółka · Płyty · Niewzmocniony | **N° 15A-4**, **N° 53-2** |
| 2 | *„Potrzebujemy regału przepływowego FIFO do supermarketu przy linii produkcyjnej. Pojemniki wkładamy z tyłu, pobieramy z przodu. Regał stoi na stałe, pojemniki są ciężkie, ok. 120 kg na poziom.”* | Przepływowy · Nóżki · Listwy rolkowe · Wzmocniony | **N° 35-5** |
| 3 | *„Chcemy mobilny regał FIFO na listwach rolkowych, który będziemy przetaczać między stanowiskami, ładunek ciężki.”* | Przepływowy · Kółka · Listwy rolkowe · Wzmocniony | **N° 55-1** |
| 4 | *„Regał na stałe przykręcony do podłogi, półki z rurek, bo musimy go regularnie myć (branża spożywcza). Ładunki lekkie.”* | Magazynowy · Nóżki · Rurki · Niewzmocniony | **N° 26C-2** |
| 5 | *„W jednym regale chcemy mieć część półek przepływowych FIFO na rolkach i część zwykłych płaskich półek na kartony. Regał ma stać w miejscu.”* | Przepływowo-magazynowy · Nóżki · Listwy rolkowe i płyty · Wzmocniony | **N° 36-3** |

💡 **Warte sprawdzenia:**
- Zapytanie **niekompletne** (np. *„potrzebuję regału”*): zobacz, jak model radzi sobie bez informacji.
  To dokładnie ten przypadek, który [roadmapa](#-roadmapa) rozwiązuje generatorem pytań uzupełniających.
- **Transkrypcja rozmowy** z „eee”, powtórzeniami i dygresjami: w testach z pracy też dawała 100% trafności.

> ⏱️ Na CPU jedno zapytanie trwa ok. 1–2 min (qwen3:8b jest modelem „myślącym”). Z GPU dużo szybciej.

---

## 🏗️ Architektura workflow krok po kroku

```mermaid
flowchart TB
    subgraph Docker["🐳 Kontener: ai-product-configurator (n8n 1.120.4)"]
        T["When chat message received<br/><i>Chat Trigger</i>"]
        IE["Information Extractor<br/><i>LangChain node</i>"]
        GS["Get row(s) in sheet1<br/><i>Google Sheets · 4 filtry</i>"]
        JS["Code in JavaScript<br/><i>agregacja → finalny_tekst</i>"]
        GM["Create a draft1<br/><i>Gmail · wersja robocza</i>"]
        T --> IE --> GS --> JS --> GM
        DB[("SQLite<br/>workflow · credentiale<br/>historia wykonań")]
    end
    OL["🦙 Ollama · qwen3:8b<br/>host.docker.internal:11434"] -. ai_languageModel .-> IE
    SH[("📊 Arkusz Google<br/>warianty regałów")] -.-> GS
    MAIL["📬 Skrzynka handlowca<br/>Wersje robocze"]
    GM -.-> MAIL
```

| # | Węzeł n8n | Co robi | Dlaczego tak |
|---|---|---|---|
| 1 | **When chat message received** | Przyjmuje treść zapytania (mail lub transkrypcja) w polu *Chat message*. | Najprostszy interfejs do testów. Docelowo zastąpi go odczyt maili z Gmaila. |
| 2 | **Information Extractor** + **Ollama Chat Model** (`qwen3:8b`) | Zamienia swobodny tekst na **ustrukturyzowany JSON** z 4 atrybutami. Każdy atrybut ma rozbudowany opis domenowy (np. *„Wzmocniony: obciążenie > 35 kg → dodatkowe rurki”*). Wszystkie 4 są oznaczone jako wymagane. | Lokalny model: dane klientów nie opuszczają firmy i nie ma kosztu za token. Opisy atrybutów to de facto **prompt engineering wiedzy inżynierskiej**. |
| 3 | **Get row(s) in sheet1** | Filtruje arkusz Google po 4 kolumnach: `Typ`, `Kółka/nóżki`, `Półki`, `Wzmocniony/ niewzmocniony`. Zwraca **wszystkie** pasujące wiersze. | Baza wariantów w arkuszu = handlowiec sam dopisuje nowe modele, bez programisty. |
| 4 | **Code in JavaScript** | Skleja znalezione modele (`Model`, `Cena`) w jeden blok tekstu `finalny_tekst`. | Kilka wariantów może spełniać kryteria, a oferta ma je wymienić wszystkie. |
| 5 | **Create a draft1** (Gmail) | Tworzy **szkic** maila „Oferta z regałami”. | Człowiek zostaje w pętli (*human-in-the-loop*): AI przygotowuje, handlowiec zatwierdza. |

> 🧩 Na kanwie są też węzły **niepodłączone do głównej ścieżki** (m.in. *AI Agent* klasyfikujący
> „flow/simple”, *Schedule Trigger* + *Get many messages* do odczytu nieprzeczytanych maili,
> *Filter*, *Create a document*). To ślady eksperymentów i zalążek rozbudowy z rozdziału 4.2 pracy.
> Zostały celowo, bo obraz odtwarza instancję 1:1.

---

## 📐 Wiedza domenowa: reguły doboru wariantów

Sercem projektu nie jest sam LLM, tylko **sformalizowanie wiedzy inżynierskiej**: rozłożenie katalogu
na komponenty i zapisanie reguł, które LLM i arkusz mogą stosować.

**Komponenty systemu (katalog Trilogiq):** rury Ø 28,6 mm (stal powlekana PP, aluminium, stal nierdzewna,
wersje ESD), listwy rolkowe RR-400, prowadnice GC / GL-10 / GL-50, złączki (kątowe, krzyżowe, ślizgowe,
seria GT), konektory (F-M*, GR-M*, GT-M*), koła (do 200 kg) i nóżki.

**Cechy, które wymuszają komponenty:**

| Rodzaj regału | Kółka | Nóżki | Dodatkowe rury | Półki: płyty | Półki: rurki | Listwy rolkowe |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Mobilny | ✅ | | | | | |
| Statyczny | | ✅ | | | | |
| Wzmocniony | | | ✅ | | | |
| Magazynowy | | | | ✅ | ✅ | |
| Przepływowy (FIFO) | | | | | | ✅ |
| Hybrydowy | | | ✅ | ✅ | | ✅ |

**16 zdefiniowanych wariantów** (pełna tabela z kodami rur, kół i konektorów:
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

Proces został też zamodelowany w **BPMN** (manualny vs. usprawniony) i **IDEF0** (kostka ICOM):
wejście = zapytanie klienta, sterowanie = reguły doboru i katalog, mechanizm = dział sprzedaży,
R&D i konstrukcji, wyjście = oferta.

---

## 📊 Wyniki

Ewaluacja na **16 syntetycznych zapytaniach** (8 maili + 8 transkrypcji rozmów telefonicznych),
wzorowanych na prawdziwych zapytaniach ofertowych z Bazy Konkurencyjności:

| Metryka | Zapytania mailowe | Transkrypcje rozmów |
|---|:-:|:-:|
| Poprawnie dobrany wariant | **8 / 8** | **8 / 8** |
| Błędne / niezidentyfikowane | 0 | 0 |
| Średni czas | **69 s** (45–88 s) | **77 s** (65–111 s) |

```mermaid
xychart-beta
    title "Średni czas konfiguracji jednego zapytania [s]"
    x-axis ["Konfigurator AI", "Proces manualny"]
    y-axis "sekundy" 0 --> 260
    bar [73, 240]
```

**Wnioski:**
- ⚡ **~3× szybciej** niż ręczna konfiguracja, a pracownik w tym czasie robi coś innego.
- 🎯 **100% trafności** na kompletnych zapytaniach, zarówno z maili, jak i z mowy.
- 📚 **Standaryzacja**: każde zapytanie przechodzi tę samą ścieżkę, więc proces da się mierzyć i optymalizować.
- 🗄️ **Dane dla rozwoju produktu**: każde zapytanie i dobrany wariant można logować. Jeśli wariant
  jest często oferowany, a rzadko kupowany, to sygnał dla działu R&D.
- ⚠️ **Ograniczenia**: zapytania testowe były kompletne. Przy niepełnych danych system zwraca kilka
  kandydatów zamiast dopytać klienta (patrz roadmapa). To badania wstępne, nie wdrożenie produkcyjne.

---

## 📦 Co jest w obrazie Dockera

Obraz jest odtworzeniem **1:1** instancji, na której powstała praca:

| Element | Źródło w repo | Uwagi |
|---|---|---|
| n8n **1.120.4** | `FROM n8nio/n8n:1.120.4` | ta sama wersja, bez migracji bazy |
| Baza SQLite (workflow, credentiale, historia wykonań, ustawienia) | `node/.n8n/database.sqlite` | |
| Konfiguracja n8n z kluczem szyfrowania credentiali | `node/.n8n/config` | bez niej credentiale nie dadzą się odszyfrować |
| Skrypt startowy | `docker/entrypoint.sh` | przy 1. starcie resetuje konto właściciela, żeby dało się założyć własny login |

Credentiale zapisane w bazie:

| Credential | Do czego | Działa od razu? |
|---|---|---|
| Ollama account 2 | model `qwen3:8b` pod `http://host.docker.internal:11434` | ✅ jeśli Ollama działa na hoście |
| Google Sheets account | odczyt arkusza z wariantami | ✅ dopóki ważny jest token OAuth autorki |
| Gmail account 2 | tworzenie szkicu oferty | ✅ dopóki ważny jest token OAuth autorki |
| Gmail account, Ollama account, Groq account | eksperymenty, nieużywane w głównej ścieżce | – |

**Zmienne środowiskowe** (nadpisz przez `-e NAZWA=wartość`):

| Zmienna | Domyślnie | Opis |
|---|---|---|
| `N8N_DEMO_RESET_OWNER` | `true` | `false` = zachowaj oryginalne konto właściciela (zalogujesz się tylko znając jego hasło) |
| `GENERIC_TIMEZONE` / `TZ` | `Europe/Warsaw` | strefa czasowa |
| `N8N_SECURE_COOKIE` | `false` | pozwala logować się przez `http://<IP>:5678`, nie tylko `localhost` |

---

## 🛠️ Rozwiązywanie problemów

<details>
<summary><b>Information Extractor: <code>ECONNREFUSED</code> / „fetch failed” do Ollamy</b></summary>

- Sprawdź, czy Ollama działa: otwórz http://localhost:11434, powinno się pokazać *„Ollama is running”*.
- Uruchom kontener z `--add-host=host.docker.internal:host-gateway` (wymagane na Linuksie).
- Na Linuksie Ollama z instalatora nasłuchuje tylko na `127.0.0.1`. Ustaw `OLLAMA_HOST=0.0.0.0` albo
  użyj Ollamy w Dockerze (opcja B).
- Sprawdź, czy model jest pobrany: `ollama list` powinno pokazać `qwen3:8b`.
</details>

<details>
<summary><b>Google Sheets / Gmail: błąd autoryzacji (401, „invalid_grant”)</b></summary>

Tokeny OAuth w bazie należą do autorki i mogą wygasnąć. Aby podpiąć własne konto Google:

1. Utwórz arkusz Google i zaimportuj do niego [`data/warianty-regalow.csv`](data/warianty-regalow.csv)
   (opcjonalnie dodaj kolumnę `Cena`, z której korzysta węzeł Code).
2. W n8n: **Credentials → Google Sheets account / Gmail account 2 → Reconnect** (albo utwórz nowe,
   [instrukcja n8n](https://docs.n8n.io/integrations/builtin/credentials/google/)).
3. W węźle **Get row(s) in sheet1** wybierz swój arkusz.

Możesz też przetestować samą „inteligencję” bez Google: kliknij węzeł **Information Extractor**,
uruchom **Test step** i zobacz wyekstrahowane cechy.
</details>

<details>
<summary><b>Nie mogę się zalogować / nie widzę ekranu zakładania konta</b></summary>

Reset konta wykonuje się tylko przy **pierwszym** starcie danego kontenera (lub wolumenu).
Usuń kontener (i ewentualnie wolumen) i uruchom ponownie:

```powershell
docker rm -f ai-product-configurator
```
</details>

<details>
<summary><b>Port 5678 jest zajęty</b></summary>

Zmień port po stronie hosta, np. `-p 5680:5678`, i wejdź na http://localhost:5680.
</details>

<details>
<summary><b>Odpowiedź trwa bardzo długo</b></summary>

`qwen3:8b` na samym CPU potrafi liczyć 1–3 min. To normalne, w pracy średnia wynosiła ~70 s.
Pomaga GPU (Ollama sama go wykrywa; w Compose odkomentuj sekcję `deploy` przy usłudze `ollama`).
</details>

---

## 🗺️ Roadmapa

Rozwinięty proces z rozdziału 4.2 pracy:

```mermaid
flowchart LR
    M["📥 Nowy mail<br/>w skrzynce handlowca"] --> X["🧠 Ekstrakcja cech"]
    X --> K{"Komplet<br/>4 cech?"}
    K -- tak --> S["📊 Dobór wariantu"] --> O["✉️ Szkic oferty"]
    K -- nie --> Q["❓ Generator pytań<br/>uzupełniających"] --> R["📤 Mail zwrotny<br/>do klienta"] --> M
```

- [x] Ekstrakcja cech z maili i transkrypcji (LLM lokalny)
- [x] Dobór wariantu z arkusza + szkic oferty w Gmailu
- [ ] Automatyczny odczyt nieprzeczytanych maili (*Schedule Trigger + Gmail*, węzły są już na kanwie)
- [ ] Weryfikacja kompletności cech i **generator pytań uzupełniających**
- [ ] Priorytetyzacja **bestsellerów**, gdy pasuje kilka wariantów
- [ ] Logowanie zapytań do bazy (data warehouse) → analityka popularności wariantów dla R&D
- [ ] Dynamiczna wycena (segment klienta, historia interakcji)
- [ ] Konfiguracja wymiarów (wysokość, szerokość, głębokość, liczba poziomów)

---

## 🗂️ Struktura repozytorium

```text
ai-product-configurator-chatbot/
├── Dockerfile               # obraz: n8n 1.120.4 + folder domowy n8n z pracy
├── docker-compose.yml       # opcjonalnie: konfigurator + Ollama + pobranie modelu
├── docker/
│   └── entrypoint.sh        # reset konta właściciela przy 1. starcie
├── data/
│   └── warianty-regalow.csv # 16 wariantów regałów (Tabela 12 z pracy)
└── node/                    # oryginalny folder domowy użytkownika `node` z kontenera n8n
    └── .n8n/
        ├── config           # klucz szyfrowania credentiali
        ├── database.sqlite  # workflow, credentiale, historia wykonań
        └── nodes/           # (brak community nodes)
```

---

## 🧰 Stack

**n8n** (low-code automation) · **LangChain nodes** (Information Extractor) · **Ollama** + **Qwen3 8B**
(lokalny LLM) · **Google Sheets** (baza wiedzy) · **Gmail API** · **JavaScript** · **Docker** · **SQLite** ·
modelowanie procesów **BPMN** i **IDEF0**

---

<div align="center">

**Marta Skotnicka** · Politechnika Wrocławska, 2026

*Jeśli ten projekt Cię zaciekawił, chętnie opowiem o nim więcej na rozmowie 🙂*

</div>
