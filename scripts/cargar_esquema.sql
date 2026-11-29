INSERT INTO normalizado.estado (stabbr, st_fips)
SELECT DISTINCT stabbr, st_fips
FROM staging.institucion;

INSERT INTO normalizado.tipo_control (control, descripcion) VALUES
    (1, 'Pública'),
    (2, 'Privada sin fines de lucro'),
    (3, 'Privada con fines de lucro');

INSERT INTO normalizado.institucion (unitid, instnm, city, stabbr, control, t4approvaldate)
SELECT unitid, instnm, city, stabbr, control, t4approvaldate
FROM staging.institucion;

INSERT INTO normalizado.indicador (unitid, costt4_a, grad_debt_mdn, md_earn_wne_p10)
SELECT unitid, costt4_a, grad_debt_mdn, md_earn_wne_p10
FROM staging.institucion;
