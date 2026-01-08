# Regulatory ORM Library – Directory Layout & Design Spec

## 1. Purpose

Create a shared Python library under:

```
prefect/libs/regulatory
```

that provides:

* A **single, consistent ORM + DB access layer** for all ETL pipelines
  (EMA, TGA, Health Canada, US, etc.)
* **SQLAlchemy 2.x (Core + ORM)** for:

  * Modeling regulatory_* tables in the **main app DB**
  * Modeling staging tables in the **Cloud SQL staging DB**
  * Efficient bulk operations and raw SQL
* **Alembic** migrations for **staging DB only**
* Clear separation between:

  * **ORM models** (schema only)
  * **Repository functions** (database write logic)
  * **ETL orchestration** (Prefect flows)

**Guiding principles:** idempotency, observability, simplicity.

---

## 2. Directory Layout

```
python/services/prefect/libs/regulatory/
  pyproject.toml        # optional package metadata
  regulatory/
    __init__.py

    config.py           # handles DB URLs, env config
    db.py               # SQLAlchemy engines & sessions

    orm/
      __init__.py
      base.py           # DeclarativeBase + mixins

      regulatory/       # ORM models for the main app regulatory schema
        __init__.py
        work.py         # regulatory_works table
        expression.py   # regulatory_expressions table
        unit.py         # regulatory_units table
        claim.py        # regulatory_claims table
        authority.py    # regulatory_authorities, etc.
        jurisdiction.py # regulatory_jurisdictions (if modeled)
        ...             # additional tables as needed

      staging/          # ORM models for Cloud SQL staging schema
        __init__.py
        unit.py         # staging_regulatory_units table
        work.py         # staging_works (if needed)
        ...             # other staging tables

      app_substances.py # optional: minimal ORM for app DB substances
      app_studies.py    # optional: minimal ORM for app DB studies

    repositories/
      __init__.py
      regulatory_load.py   # write logic: upserts for works, units, claims
      lookup.py            # cross-cutting DB lookup utilities (authority, jurisdiction)
      staging_load.py      # upsert logic for staging tables

    migrations/            # Alembic env for *staging DB only*
      env.py
      alembic.ini          # or placed at project root
      versions/
        <timestamp>_create_staging_tables.py
        <timestamp>_add_indexes_idempotency.py
        ...
```

---

## 3. Module Responsibilities

### 3.1 `config.py`

* Reads environment variables / config for:

  * STAGING_DB_URL
  * APP_DB_URL
* Exposes clean getters:

```python
def get_staging_db_url() -> str: ...
def get_app_db_url() -> str: ...
```

---

### 3.2 `db.py`

Defines engines + session factories:

```python
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from .config import get_staging_db_url, get_app_db_url

staging_engine = create_engine(get_staging_db_url(), ...)
app_engine     = create_engine(get_app_db_url(), ...)

StagingSession = sessionmaker(bind=staging_engine, autoflush=False, expire_on_commit=False)
AppSession     = sessionmaker(bind=app_engine, autoflush=False, expire_on_commit=False)
```

---

## 4. ORM Model Structure (`regulatory/orm/`)

### 4.1 `orm/base.py`

Defines DeclarativeBase:

```python
from sqlalchemy.orm import DeclarativeBase

class Base(DeclarativeBase):
    """Base class for all ORM models."""
    pass
```

---

### 4.2 **Main regulatory schema models**

Location: `regulatory/orm/regulatory/`

Each file contains a single domain model or a small group of closely related models.

Examples:

#### `work.py`

```python
from uuid import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import String
from ..base import Base

class RegulatoryWork(Base):
    __tablename__ = "regulatory_works"

    id: Mapped[UUID] = mapped_column(primary_key=True)
    canonical_id: Mapped[str] = mapped_column(String, unique=True)
    title: Mapped[str] = mapped_column(String, nullable=False)

    expressions = relationship("RegulatoryExpression", back_populates="work")
```

#### `unit.py`

```python
from uuid import UUID
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy import ForeignKey, String
from ..base import Base

class RegulatoryUnit(Base):
    __tablename__ = "regulatory_units"

    id: Mapped[UUID] = mapped_column(primary_key=True)
    work_id: Mapped[UUID] = mapped_column(ForeignKey("regulatory_works.id"), nullable=False)
    body: Mapped[str] = mapped_column(String, nullable=False)
```

The rest follow similar patterns.

---

### 4.3 **Staging models**

Location: `regulatory/orm/staging/`

#### Example: `unit.py`

```python
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy import String, JSON, Index
from ..base import Base

class StagingRegulatoryUnit(Base):
    __tablename__ = "staging_regulatory_units"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    canonical_id: Mapped[str] = mapped_column(String, nullable=False)
    source_ref:   Mapped[str] = mapped_column(String, nullable=False)
    body:         Mapped[str] = mapped_column(String, nullable=False)
    extra_json:   Mapped[dict | None] = mapped_column(JSON)

    __table_args__ = (
        Index(
            "uq_staging_units_canonical_source",
            "canonical_id",
            "source_ref",
            unique=True,
        ),
    )
```

> Staging models must include **unique constraints for idempotent upserts**.

---

### 4.4 **Optional app tables**

Location: `regulatory/orm/app_substances.py`, `app_studies.py`

Used when ETL processes need to insert/resolve substances, studies, etc.

---

## 5. Repositories (write / business logic)

All ETL flows interact with the DB through **repository functions**, not ORM models directly.

Location: `regulatory/repositories/`

### 5.1 `regulatory_load.py`

Responsible for:

* Upserting:

  * Works
  * Expressions
  * Units
  * Claims
* Ensuring idempotency via natural keys
* Using SQLAlchemy Core for efficient batch operations

Example batch upsert:

```python
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session
from regulatory.orm.staging.unit import StagingRegulatoryUnit

def upsert_staging_units(session: Session, rows: list[dict]) -> None:
    table = StagingRegulatoryUnit.__table__
    stmt = insert(table).values(rows)

    conflict = ["canonical_id", "source_ref"]
    update_map = {
        c.name: stmt.excluded[c.name]
        for c in table.c
        if c.name not in ("id", *conflict)
    }

    stmt = stmt.on_conflict_do_update(
        index_elements=[table.c[c] for c in conflict],
        set_=update_map,
    )
    session.execute(stmt)
```

### 5.2 `lookup.py`

Handles shared normalization logic, e.g.:

* `get_or_create_authority(…)`
* `get_or_create_jurisdiction(…)`
* Substance lookup/creation routines

---

## 6. Migrations (`regulatory/migrations/`)

* Managed with **Alembic**
* Covers **staging DB tables only**
* App DB migrations remain in Elixir/Ecto

Example version file:

```python
def upgrade():
    op.create_table(
        "staging_regulatory_units",
        ...
    )
    op.create_index(
        "uq_staging_units_canonical_source",
        ...
    )
```

---

## 7. Usage From Prefect Flows

Example (inside EMA load flow):

```python
from regulatory.db import StagingSession, AppSession
from regulatory.repositories.regulatory_load import upsert_staging_units, upsert_work_tree

def load_normalized_monograph(monograph):
    # Write to staging
    with StagingSession() as s:
        upsert_staging_units(s, monograph.to_staging_dicts())
        s.commit()

    # Populate app DB regulatory tables
    with AppSession() as s:
        work_id = upsert_work_tree(s, monograph)
        s.commit()

    return work_id
```

Flows remain thin → repositories handle DB correctness and idempotency.

---

## 8. Naming Rules

1. Package name: **`regulatory`**
2. ORM separated into:

   * `orm/regulatory/` (app-schema regulatory tables)
   * `orm/staging/` (Cloud SQL staging tables)
3. Avoid “catch-all” buckets like `utils/` or `common/`
4. Repositories hold all write logic
5. Migrations apply only to staging DB

