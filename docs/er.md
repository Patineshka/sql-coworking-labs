# ER-диаграмма коворкинга

Кардинальность показана в нотации Crow's Foot. Удобства комнаты — многозначный атрибут, вынесенный в отдельную сущность и связь M:N. Слабая по существованию сущность room_amenity зависит от обеих сторон. Связь сотрудник–руководитель рекурсивная и необязательная.

```mermaid
erDiagram
    APP_USER o|--o{ APP_USER : руководит
    APP_USER ||--o{ BOOKING : создает
    ROOM ||--o{ BOOKING : бронируется
    ROOM ||--o{ ROOM_AMENITY : имеет
    AMENITY ||--o{ ROOM_AMENITY : назначается
    APP_USER {
        bigint user_id PK
        text email UK
        text full_name
        bigint manager_id FK
        timestamptz created_at
    }
    ROOM {
        bigint room_id PK
        text code UK
        int capacity
    }
    AMENITY {
        bigint amenity_id PK
        text name UK
    }
    ROOM_AMENITY {
        bigint room_amenity_id PK
        bigint room_id FK
        bigint amenity_id FK
    }
    BOOKING {
        bigint booking_id PK
        text reference_code UK
        bigint room_id FK
        bigint user_id FK
        timestamptz starts_at
        timestamptz ends_at
        text status
    }
```

Пара room_id + amenity_id уникальна. Диаграмма показывает логическую модель; точные ограничения находятся в schema.sql.
