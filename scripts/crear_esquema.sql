CREATE SCHEMA IF NOT EXISTS normalizado;

DROP TABLE IF EXISTS normalizado.indicador CASCADE;
DROP TABLE IF EXISTS normalizado.institucion CASCADE;
DROP TABLE IF EXISTS normalizado.tipo_control CASCADE;
DROP TABLE IF EXISTS normalizado.estado CASCADE;

CREATE TABLE normalizado.estado (
    stabbr  CHAR(2) PRIMARY KEY,
    st_fips INTEGER NOT NULL UNIQUE
);

CREATE TABLE normalizado.tipo_control (
    control     INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL UNIQUE
);

CREATE TABLE normalizado.institucion (
    unitid         INTEGER PRIMARY KEY,
    instnm         TEXT NOT NULL,
    city           TEXT NOT NULL,
    stabbr         CHAR(2) NOT NULL REFERENCES normalizado.estado (stabbr),
    control        INTEGER NOT NULL REFERENCES normalizado.tipo_control (control),
    t4approvaldate DATE
);

CREATE TABLE normalizado.indicador (
    unitid          INTEGER PRIMARY KEY REFERENCES normalizado.institucion (unitid) ON DELETE CASCADE,
    costt4_a        INTEGER,
    grad_debt_mdn   NUMERIC(10,2),
    md_earn_wne_p10 INTEGER
);
