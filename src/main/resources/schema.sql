PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;

-- 1. GRACZE / INWESTORZY
CREATE TABLE IF NOT EXISTS gracze
(
    id                    INTEGER PRIMARY KEY AUTOINCREMENT,
    login                 TEXT    NOT NULL UNIQUE,
    nazwa_wyswietlana     TEXT    NOT NULL,
    haslo_hash            TEXT    NOT NULL,
    sol                   TEXT    NOT NULL DEFAULT '',
    saldo_gotowki         NUMERIC NOT NULL DEFAULT 10000.0000 CHECK (saldo_gotowki >= 0),
    aktywny               INTEGER NOT NULL DEFAULT 1 CHECK (aktywny IN (0, 1)),
    nieudane_logowania    INTEGER NOT NULL DEFAULT 0 CHECK (nieudane_logowania >= 0),
    ostatnie_logowanie_at TEXT,
    utworzono_at          TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now'))
);

-- 2. WYDARZENIA RYNKOWE
CREATE TABLE IF NOT EXISTS wydarzenia_rynkowe
(
    id               INTEGER PRIMARY KEY AUTOINCREMENT,
    kod              TEXT    NOT NULL UNIQUE,
    tytul            TEXT    NOT NULL,
    opis             TEXT    NOT NULL,
    kierunek         TEXT    NOT NULL CHECK (kierunek IN ('POZYTYWNE', 'NEGATYWNE')),
    wplyw_procentowy NUMERIC NOT NULL,
    dotyczy_typu     TEXT CHECK (dotyczy_typu IN ('AKCJA_KORPORACJI', 'WALUTA', 'SUROWIEC') OR dotyczy_typu IS NULL),l
    dotyczy_sektora  TEXT,
    waga_losowania   INTEGER NOT NULL DEFAULT 100 CHECK (waga_losowania > 0),
    aktywne          INTEGER NOT NULL DEFAULT 1 CHECK (aktywne IN (0, 1)),
    CHECK (
        (kierunek = 'POZYTYWNE' AND wplyw_procentowy > 0)
            OR (kierunek = 'NEGATYWNE' AND wplyw_procentowy < 0)
        )
);

-- 3. TURY GRY
CREATE TABLE IF NOT EXISTS tury
(
    numer_tury               INTEGER PRIMARY KEY,
    status                   TEXT NOT NULL DEFAULT 'AKTYWNA' CHECK (status IN ('AKTYWNA', 'ZAKONCZONA')),
    wylosowane_wydarzenie_id INTEGER,
    podsumowanie_tekst       TEXT,
    rozpoczeta_at            TEXT NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    zakonczona_at            TEXT,
    FOREIGN KEY (wylosowane_wydarzenie_id) REFERENCES wydarzenia_rynkowe (id) ON DELETE SET NULL
);

-- 4. AKTYWA (klasa bazowa + pola pod dziedziczenie)
CREATE TABLE IF NOT EXISTS aktywa
(
    id                 INTEGER PRIMARY KEY AUTOINCREMENT,
    symbol             TEXT    NOT NULL UNIQUE,
    nazwa              TEXT    NOT NULL,
    typ_aktywa         TEXT    NOT NULL CHECK (typ_aktywa IN ('AKCJA_KORPORACJI', 'WALUTA', 'SUROWIEC')),
    sektor             TEXT,
    jednostka          TEXT    NOT NULL DEFAULT 'jedn.',
    cena_aktualna      NUMERIC NOT NULL CHECK (cena_aktualna > 0),
    cena_poprzednia    NUMERIC NOT NULL CHECK (cena_poprzednia > 0),
    cena_otwarcia_tury NUMERIC NOT NULL CHECK (cena_otwarcia_tury > 0),
    predykcja_cena     NUMERIC CHECK (predykcja_cena IS NULL OR predykcja_cena > 0),
    predykcja_trend    TEXT CHECK (predykcja_trend IN ('WZROST', 'SPADEK', 'STABILNY') OR predykcja_trend IS NULL),
    zmiennosc_bazowa   NUMERIC NOT NULL DEFAULT 0.0500 CHECK (zmiennosc_bazowa >= 0),
    zaktualizowano_at  TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    CHECK (
        (typ_aktywa = 'AKCJA_KORPORACJI' AND sektor IS NOT NULL AND trim(sektor) <> '')
            OR typ_aktywa <> 'AKCJA_KORPORACJI'
        )
);

-- 5. PORTFEL GRACZA
CREATE TABLE IF NOT EXISTS portfel_pozycje
(
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    id_gracza         INTEGER NOT NULL,
    id_aktywa         INTEGER NOT NULL,
    ilosc             NUMERIC NOT NULL DEFAULT 0 CHECK (ilosc >= 0),
    sredni_koszt_jedn NUMERIC NOT NULL DEFAULT 0 CHECK (sredni_koszt_jedn >= 0),
    zaktualizowano_at TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    UNIQUE (id_gracza, id_aktywa),
    FOREIGN KEY (id_gracza) REFERENCES gracze (id) ON DELETE CASCADE,
    FOREIGN KEY (id_aktywa) REFERENCES aktywa (id) ON DELETE RESTRICT
);

-- 6. ZLECENIA (KUPNO / SPRZEDAZ / WYMIANA)
CREATE TABLE IF NOT EXISTS zlecenia
(
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    numer_tury           INTEGER NOT NULL,
    id_gracza            INTEGER NOT NULL,
    id_aktywa            INTEGER NOT NULL,
    id_aktywa_docelowego INTEGER,
    typ_zlecenia         TEXT    NOT NULL CHECK (typ_zlecenia IN ('KUPNO', 'SPRZEDAZ', 'WYMIANA')),
    status               TEXT    NOT NULL DEFAULT 'ZREALIZOWANE' CHECK (status IN ('OCZEKUJACE', 'ZREALIZOWANE', 'ANULOWANE', 'ODRZUCONE')),
    ilosc                NUMERIC NOT NULL CHECK (ilosc > 0),
    ilosc_docelowa       NUMERIC CHECK (ilosc_docelowa IS NULL OR ilosc_docelowa > 0),
    cena_jednostkowa     NUMERIC NOT NULL CHECK (cena_jednostkowa >= 0),
    wartosc_calkowita    NUMERIC NOT NULL CHECK (wartosc_calkowita >= 0),
    komunikat            TEXT,
    utworzono_at         TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    FOREIGN KEY (numer_tury) REFERENCES tury (numer_tury) ON DELETE RESTRICT,
    FOREIGN KEY (id_gracza) REFERENCES gracze (id) ON DELETE CASCADE,
    FOREIGN KEY (id_aktywa) REFERENCES aktywa (id) ON DELETE RESTRICT,
    FOREIGN KEY (id_aktywa_docelowego) REFERENCES aktywa (id) ON DELETE RESTRICT,
    CHECK (
        (typ_zlecenia = 'WYMIANA' AND id_aktywa_docelowego IS NOT NULL AND id_aktywa_docelowego <> id_aktywa)
            OR (typ_zlecenia IN ('KUPNO', 'SPRZEDAZ') AND id_aktywa_docelowego IS NULL)
        )
);

-- 7. HISTORIA TUR
CREATE TABLE IF NOT EXISTS historia_tur
(
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    numer_tury          INTEGER NOT NULL,
    id_aktywa           INTEGER NOT NULL,
    cena_start          NUMERIC NOT NULL CHECK (cena_start > 0),
    cena_koniec         NUMERIC NOT NULL CHECK (cena_koniec > 0),
    zmiana_kwotowa      NUMERIC NOT NULL,
    zmiana_procentowa   NUMERIC NOT NULL,
    predykcja_nast_tura NUMERIC CHECK (predykcja_nast_tura IS NULL OR predykcja_nast_tura > 0),
    zapisano_at         TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    UNIQUE (numer_tury, id_aktywa),
    FOREIGN KEY (numer_tury) REFERENCES tury (numer_tury) ON DELETE CASCADE,
    FOREIGN KEY (id_aktywa) REFERENCES aktywa (id) ON DELETE RESTRICT
);

-- 8. OBSERWOWANE AKTYWA
CREATE TABLE IF NOT EXISTS obserwowane_aktywa
(
    id                    INTEGER PRIMARY KEY AUTOINCREMENT,
    id_gracza             INTEGER NOT NULL,
    id_aktywa             INTEGER NOT NULL,
    ostatnia_znana_cena   NUMERIC NOT NULL CHECK (ostatnia_znana_cena > 0),
    powiadomienia_aktywne INTEGER NOT NULL DEFAULT 1 CHECK (powiadomienia_aktywne IN (0, 1)),
    dodano_at             TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    UNIQUE (id_gracza, id_aktywa),
    FOREIGN KEY (id_gracza) REFERENCES gracze (id) ON DELETE CASCADE,
    FOREIGN KEY (id_aktywa) REFERENCES aktywa (id) ON DELETE CASCADE
);

-- 9. HISTORIA KONTA
CREATE TABLE IF NOT EXISTS historia_konta
(
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    id_gracza      INTEGER NOT NULL,
    numer_tury     INTEGER,
    kategoria      TEXT    NOT NULL CHECK (kategoria IN
                                           ('LOGOWANIE', 'TRANSAKCJA', 'WYDARZENIE', 'OBSERVER', 'TURA', 'BLAD')),
    tytul          TEXT    NOT NULL,
    szczegoly      TEXT,
    zmiana_gotowki NUMERIC NOT NULL DEFAULT 0,
    utworzono_at   TEXT    NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f', 'now')),
    FOREIGN KEY (id_gracza) REFERENCES gracze (id) ON DELETE CASCADE,
    FOREIGN KEY (numer_tury) REFERENCES tury (numer_tury) ON DELETE SET NULL
);