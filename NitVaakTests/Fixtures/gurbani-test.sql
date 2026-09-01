-- DEVELOPMENT-ONLY structural fixture. Text below tests the official ASCII-to-Unicode converter;
-- this database is not a verified Gurbani corpus and must never enter a production target.
CREATE TABLE sources (id INTEGER PRIMARY KEY, name_gurmukhi TEXT NOT NULL, name_english TEXT NOT NULL, length INTEGER NOT NULL, page_name_english TEXT NOT NULL, page_name_gurmukhi TEXT NOT NULL);
CREATE TABLE sections (id INTEGER PRIMARY KEY, name_gurmukhi TEXT NOT NULL, name_english TEXT NOT NULL, description TEXT NOT NULL, start_page INTEGER NOT NULL, end_page INTEGER NOT NULL, source_id INTEGER NOT NULL);
CREATE TABLE writers (id INTEGER PRIMARY KEY, name_gurmukhi TEXT NOT NULL, name_english TEXT NOT NULL);
CREATE TABLE shabads (id TEXT PRIMARY KEY, source_id INTEGER NOT NULL, writer_id INTEGER NOT NULL, section_id INTEGER NOT NULL, subsection_id INTEGER, sttm_id INTEGER, order_id INTEGER NOT NULL UNIQUE);
CREATE TABLE lines (id TEXT PRIMARY KEY, shabad_id TEXT NOT NULL, source_page INTEGER NOT NULL, source_line INTEGER, first_letters TEXT, vishraam_first_letters TEXT, gurmukhi TEXT NOT NULL, pronunciation TEXT, pronunciation_information TEXT, type_id INTEGER, order_id INTEGER NOT NULL UNIQUE);
CREATE TABLE translations (line_id TEXT NOT NULL, translation_source_id INTEGER NOT NULL, translation TEXT NOT NULL, additional_information TEXT, PRIMARY KEY (line_id, translation_source_id));
INSERT INTO sources VALUES (1, 'Test Fixture', 'NitVaak Test Fixture', 2, 'Page', 'Page');
INSERT INTO sections VALUES (1, 'Test Section', 'Test Section', 'Development-only fixture', 1, 2, 1);
INSERT INTO writers VALUES (1, 'Test Writer', 'Test Writer');
INSERT INTO shabads VALUES ('abc', 1, 1, 1, NULL, NULL, 1);
INSERT INTO shabads VALUES ('def', 1, 1, 1, NULL, NULL, 2);
INSERT INTO lines VALUES ('a001', 'abc', 1, 1, NULL, NULL, 'Koj', NULL, NULL, NULL, 1);
INSERT INTO lines VALUES ('a002', 'abc', 1, 2, NULL, NULL, 'ihr', NULL, NULL, NULL, 2);
INSERT INTO lines VALUES ('d001', 'def', 2, 1, NULL, NULL, 'su bYiT iekMqR ]578]', NULL, NULL, NULL, 3);
INSERT INTO translations VALUES ('a001', 1, 'English fixture meaning', NULL);
INSERT INTO translations VALUES ('a001', 6, 'ਪੰਜਾਬੀ ਟੈਸਟ ਅਰਥ', NULL);
