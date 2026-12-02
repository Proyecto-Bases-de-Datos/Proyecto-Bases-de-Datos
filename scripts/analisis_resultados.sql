SELECT t.descripcion AS tipo,
       COUNT(*) AS instituciones,
       ROUND(AVG(d.costt4_a)) AS costo_promedio,
       ROUND(AVG(d.grad_debt_mdn)) AS deuda_promedio,
       ROUND(AVG(d.md_earn_wne_p10)) AS ingreso_promedio,
       ROUND(AVG(d.grad_debt_mdn / d.md_earn_wne_p10), 2) AS deuda_sobre_ingreso
FROM normalizado.institucion i
JOIN normalizado.tipo_control t ON t.control = i.control
JOIN normalizado.indicador d ON d.unitid = i.unitid
WHERE d.grad_debt_mdn IS NOT NULL AND d.md_earn_wne_p10 IS NOT NULL
GROUP BY t.descripcion
ORDER BY ingreso_promedio DESC;

WITH cuartiles AS (
    SELECT i.control,
           NTILE(4) OVER (ORDER BY d.md_earn_wne_p10) AS cuartil_ingreso
    FROM normalizado.institucion i
    JOIN normalizado.indicador d ON d.unitid = i.unitid
    WHERE d.md_earn_wne_p10 IS NOT NULL
)
SELECT t.descripcion AS tipo,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cuartil_ingreso = 1) / COUNT(*), 1) AS pct_cuartil_bajo,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cuartil_ingreso = 4) / COUNT(*), 1) AS pct_cuartil_alto
FROM cuartiles c
JOIN normalizado.tipo_control t ON t.control = c.control
GROUP BY t.descripcion
ORDER BY pct_cuartil_alto DESC;

WITH retorno AS (
    SELECT t.descripcion AS tipo,
           i.instnm,
           i.stabbr,
           d.md_earn_wne_p10,
           d.grad_debt_mdn,
           ROUND(d.md_earn_wne_p10 / d.grad_debt_mdn, 1) AS ingreso_sobre_deuda,
           ROW_NUMBER() OVER (PARTITION BY t.descripcion ORDER BY d.md_earn_wne_p10 / d.grad_debt_mdn DESC) AS posicion
    FROM normalizado.institucion i
    JOIN normalizado.tipo_control t ON t.control = i.control
    JOIN normalizado.indicador d ON d.unitid = i.unitid
    WHERE d.grad_debt_mdn > 0 AND d.md_earn_wne_p10 IS NOT NULL
)
SELECT tipo, posicion, instnm, stabbr, md_earn_wne_p10, grad_debt_mdn, ingreso_sobre_deuda
FROM retorno
WHERE posicion <= 3
ORDER BY tipo, posicion;

SELECT e.stabbr,
       COUNT(*) AS instituciones,
       ROUND(AVG(d.md_earn_wne_p10)) AS ingreso_promedio,
       RANK() OVER (ORDER BY AVG(d.md_earn_wne_p10) DESC) AS posicion
FROM normalizado.institucion i
JOIN normalizado.estado e ON e.stabbr = i.stabbr
JOIN normalizado.indicador d ON d.unitid = i.unitid
WHERE d.md_earn_wne_p10 IS NOT NULL
GROUP BY e.stabbr
HAVING COUNT(*) >= 30
ORDER BY posicion
LIMIT 5;
