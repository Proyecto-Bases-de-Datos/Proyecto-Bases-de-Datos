import os
from datetime import date
from typing import Optional

import psycopg2
from psycopg2.extras import RealDictCursor
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

DSN = os.environ.get("DATABASE_URL", "postgresql://localhost:5432/college_scorecard")

app = FastAPI(title="College Scorecard API")


class Estado(BaseModel):
    stabbr: str
    st_fips: int


class TipoControl(BaseModel):
    control: int
    descripcion: str


class Institucion(BaseModel):
    unitid: int
    instnm: str
    city: str
    stabbr: str
    control: int
    t4approvaldate: Optional[date] = None


class Indicador(BaseModel):
    unitid: int
    costt4_a: Optional[int] = None
    grad_debt_mdn: Optional[float] = None
    md_earn_wne_p10: Optional[int] = None


def ejecutar(sql, params=(), muchos=False):
    try:
        with psycopg2.connect(DSN) as conn, conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            if cur.description is None:
                return None
            return cur.fetchall() if muchos else cur.fetchone()
    except psycopg2.errors.UniqueViolation:
        raise HTTPException(409, "El registro ya existe")
    except psycopg2.errors.ForeignKeyViolation:
        raise HTTPException(409, "El registro hace referencia a otro que no existe o es referenciado por otros")


def crear_rutas(ruta, tabla, pk, modelo):
    columnas = list(modelo.model_fields)
    no_pk = [c for c in columnas if c != pk]

    @app.get(f"/{ruta}", tags=[ruta])
    def listar(limit: int = 100, offset: int = 0):
        return ejecutar(f"SELECT * FROM {tabla} ORDER BY {pk} LIMIT %s OFFSET %s", (limit, offset), muchos=True)

    @app.get(f"/{ruta}/{{id}}", tags=[ruta])
    def obtener(id: str):
        fila = ejecutar(f"SELECT * FROM {tabla} WHERE {pk} = %s", (id,))
        if fila is None:
            raise HTTPException(404, "No encontrado")
        return fila

    @app.post(f"/{ruta}", status_code=201, tags=[ruta])
    def crear(item: modelo):
        datos = item.model_dump()
        sql = f"INSERT INTO {tabla} ({', '.join(columnas)}) VALUES ({', '.join(['%s'] * len(columnas))}) RETURNING *"
        return ejecutar(sql, [datos[c] for c in columnas])

    @app.put(f"/{ruta}/{{id}}", tags=[ruta])
    def actualizar(id: str, item: modelo):
        datos = item.model_dump()
        if str(datos[pk]) != id:
            raise HTTPException(400, f"El {pk} del cuerpo no coincide con el de la ruta")
        sql = f"UPDATE {tabla} SET {', '.join(f'{c} = %s' for c in no_pk)} WHERE {pk} = %s RETURNING *"
        fila = ejecutar(sql, [datos[c] for c in no_pk] + [id])
        if fila is None:
            raise HTTPException(404, "No encontrado")
        return fila

    @app.delete(f"/{ruta}/{{id}}", tags=[ruta])
    def borrar(id: str):
        fila = ejecutar(f"DELETE FROM {tabla} WHERE {pk} = %s RETURNING *", (id,))
        if fila is None:
            raise HTTPException(404, "No encontrado")
        return fila


crear_rutas("estados", "normalizado.estado", "stabbr", Estado)
crear_rutas("tipos-control", "normalizado.tipo_control", "control", TipoControl)
crear_rutas("instituciones", "normalizado.institucion", "unitid", Institucion)
crear_rutas("indicadores", "normalizado.indicador", "unitid", Indicador)
