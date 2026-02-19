# PostgreSQL Tables Schema Documentation

## Overview
This document provides a complete schema of all PostgreSQL tables in the Time Management System, including columns, data types, constraints, indexes, and relationships.

---

## Table: `user_user`

**Description**: Custom user table extending Django's AbstractUser with additional fields for phone, role, and timestamps.

### Columns

| Column Name      | Data Type                  | Nullable | Default              | Description                                    |
|------------------|----------------------------|----------|----------------------|------------------------------------------------|
| `id`             | UUID                       | NOT NULL | uuid_uuid4()         | Primary key                                    |
| `password`       | VARCHAR(128)               | NOT NULL | -                    | Hashed password                                |
| `last_login`     | TIMESTAMP WITH TIME ZONE   | NULL     | NULL                 | Last login timestamp                           |
| `is_superuser`   | BOOLEAN                    | NOT NULL | FALSE                | Superuser status flag                          |
| `username`       | VARCHAR(150)               | NOT NULL | -                    | Unique username                                |
| `first_name`     | VARCHAR(150)               | NULL     | ''                   | User's first name                              |
| `last_name`      | VARCHAR(150)               | NULL     | ''                   | User's last name                               |
| `email`          | VARCHAR(254)               | NOT NULL | -                    | Unique email address                           |
| `is_staff`       | BOOLEAN                    | NOT NULL | FALSE                | Staff status for admin access                  |
| `is_active`      | BOOLEAN                    | NOT NULL | TRUE                 | Active status                                  |
| `date_joined`    | TIMESTAMP WITH TIME ZONE   | NOT NULL | timezone.now()       | Date user joined                               |
| `phone`          | VARCHAR(255)               | NOT NULL | -                    | Unique phone number                            |
| `role`           | VARCHAR(10)                | NOT NULL | 'EMPLOYEE'           | User role (EMPLOYEE/MANAGER/ADMIN)             |
| `created_at`     | TIMESTAMP WITH TIME ZONE   | NOT NULL | now()                | Record creation timestamp                      |
| `updated_at`     | TIMESTAMP WITH TIME ZONE   | NOT NULL | now()                | Record last update timestamp                   |

### Constraints

- **PRIMARY KEY**: `id`
- **UNIQUE**: 
  - `username`
  - `email`
  - `phone`
- **CHECK**: 
  - `role` IN ('EMPLOYEE', 'MANAGER', 'ADMIN')

### Indexes

- `user_user_pkey` (PRIMARY KEY on `id`)
- `user_user_username_key` (UNIQUE on `username`)
- `user_user_email_key` (UNIQUE on `email`)
- `user_user_phone_key` (UNIQUE on `phone`)

### Foreign Key Relationships

**Outbound**: None (base table)

**Inbound**:
- `time_clock_clockentry.user_id` → `user_user.id` (CASCADE)
- `team_manager_team.manager_id` → `user_user.id` (PROTECT)
- `team_manager_teammembership.user_id` → `user_user.id` (CASCADE)
- `user_user_groups.user_id` → `user_user.id` (CASCADE)
- `user_user_user_permissions.user_id` → `user_user.id` (CASCADE)

---

## Table: `time_clock_clockentry`

**Description**: Tracks employee clock in/out events with timestamps and optional notes.

### Columns

| Column Name  | Data Type                  | Nullable | Default      | Description                           |
|--------------|----------------------------|----------|--------------|---------------------------------------|
| `id`         | UUID                       | NOT NULL | uuid_uuid4() | Primary key                           |
| `type`       | VARCHAR(3)                 | NOT NULL | -            | Clock type: 'IN' or 'OUT'             |
| `timestamp`  | TIMESTAMP WITH TIME ZONE   | NULL     | NULL         | Clock in/out timestamp                |
| `note`       | VARCHAR(255)               | NULL     | NULL         | Optional note for the entry           |
| `user_id`    | UUID                       | NOT NULL | -            | Foreign key to user_user              |

### Constraints

- **PRIMARY KEY**: `id`
- **FOREIGN KEY**: `user_id` REFERENCES `user_user(id)` ON DELETE CASCADE
- **CHECK**: `type` IN ('IN', 'OUT')
- **UNIQUE**: (`user_id`, `timestamp`) - Named: `unique_user_timestamp`

### Indexes

- `time_clock_clockentry_pkey` (PRIMARY KEY on `id`)
- `time_clock_clockentry_user_id_idx` (INDEX on `user_id`)
- `time_clock_clockentry_timestamp_idx` (INDEX on `timestamp` DESC)
- `unique_user_timestamp` (UNIQUE on `user_id`, `timestamp`)

### Foreign Key Relationships

**Outbound**:
- `user_id` → `user_user.id` (CASCADE)

**Inbound**: None

### Business Logic Enforced at Application Level

- Cannot clock IN if last entry is already IN
- Cannot clock OUT if last entry is already OUT
- Validation executed in `clean()` method before save

---

## Table: `team_manager_team`

**Description**: Stores team information with manager assignment and descriptions.

### Columns

| Column Name   | Data Type                  | Nullable | Default      | Description                           |
|---------------|----------------------------|----------|--------------|---------------------------------------|
| `id`          | UUID                       | NOT NULL | uuid_uuid4() | Primary key                           |
| `name`        | VARCHAR(255)               | NOT NULL | -            | Team name                             |
| `description` | TEXT                       | NOT NULL | -            | Team description                      |
| `created_at`  | TIMESTAMP WITH TIME ZONE   | NOT NULL | now()        | Team creation timestamp               |
| `updated_at`  | TIMESTAMP WITH TIME ZONE   | NOT NULL | now()        | Team last update timestamp            |
| `manager_id`  | UUID                       | NOT NULL | -            | Foreign key to user_user (manager)    |

### Constraints

- **PRIMARY KEY**: `id`
- **FOREIGN KEY**: `manager_id` REFERENCES `user_user(id)` ON DELETE PROTECT

### Indexes

- `team_manager_team_pkey` (PRIMARY KEY on `id`)
- `team_manager_team_manager_id_idx` (INDEX on `manager_id`)
- `team_manager_team_name_idx` (INDEX on `name`)

### Foreign Key Relationships

**Outbound**:
- `manager_id` → `user_user.id` (PROTECT)

**Inbound**:
- `team_manager_teammembership.team_id` → `team_manager_team.id` (CASCADE)

### Business Logic Enforced at Application Level

- Manager must have role 'MANAGER' or 'ADMIN'
- Manager can only be referent of ONE team at a time
- Validation executed in `clean()` method before save

---

## Table: `team_manager_teammembership`

**Description**: Junction table implementing many-to-many relationship between teams and users (team members).

### Columns

| Column Name | Data Type                  | Nullable | Default      | Description                           |
|-------------|----------------------------|----------|--------------|---------------------------------------|
| `id`        | UUID                       | NOT NULL | uuid_uuid4() | Primary key                           |
| `joined_at` | TIMESTAMP WITH TIME ZONE   | NOT NULL | now()        | Timestamp when user joined team       |
| `team_id`   | UUID                       | NOT NULL | -            | Foreign key to team_manager_team      |
| `user_id`   | UUID                       | NOT NULL | -            | Foreign key to user_user              |

### Constraints

- **PRIMARY KEY**: `id`
- **FOREIGN KEY**: 
  - `team_id` REFERENCES `team_manager_team(id)` ON DELETE CASCADE
  - `user_id` REFERENCES `user_user(id)` ON DELETE CASCADE
- **UNIQUE**: (`team_id`, `user_id`) - Prevents duplicate memberships

### Indexes

- `team_manager_teammembership_pkey` (PRIMARY KEY on `id`)
- `team_manager_teammembership_team_id_idx` (INDEX on `team_id`)
- `team_manager_teammembership_user_id_idx` (INDEX on `user_id`)
- `team_manager_teammembership_team_id_user_id_key` (UNIQUE on `team_id`, `user_id`)
- `team_manager_teammembership_joined_at_idx` (INDEX on `joined_at` DESC)

### Foreign Key Relationships

**Outbound**:
- `team_id` → `team_manager_team.id` (CASCADE)
- `user_id` → `user_user.id` (CASCADE)

**Inbound**: None

---

## Django Auth Tables

### Table: `user_user_groups`

**Description**: Many-to-many relationship between users and auth groups.

| Column Name | Data Type | Nullable | Default | Description                     |
|-------------|-----------|----------|---------|---------------------------------|
| `id`        | BIGINT    | NOT NULL | AUTO    | Primary key (auto-increment)    |
| `user_id`   | UUID      | NOT NULL | -       | Foreign key to user_user        |
| `group_id`  | INTEGER   | NOT NULL | -       | Foreign key to auth_group       |

**Constraints**:
- PRIMARY KEY: `id`
- UNIQUE: (`user_id`, `group_id`)
- FOREIGN KEY: `user_id` → `user_user.id` (CASCADE)
- FOREIGN KEY: `group_id` → `auth_group.id` (CASCADE)

---

### Table: `user_user_user_permissions`

**Description**: Many-to-many relationship between users and permissions.

| Column Name     | Data Type | Nullable | Default | Description                     |
|-----------------|-----------|----------|---------|---------------------------------|
| `id`            | BIGINT    | NOT NULL | AUTO    | Primary key (auto-increment)    |
| `user_id`       | UUID      | NOT NULL | -       | Foreign key to user_user        |
| `permission_id` | INTEGER   | NOT NULL | -       | Foreign key to auth_permission  |

**Constraints**:
- PRIMARY KEY: `id`
- UNIQUE: (`user_id`, `permission_id`)
- FOREIGN KEY: `user_id` → `user_user.id` (CASCADE)
- FOREIGN KEY: `permission_id` → `auth_permission.id` (CASCADE)

---

## Entity Relationship Diagram (Text Format)

```
┌─────────────────────┐
│    user_user        │
│                     │
│ PK: id (UUID)       │
│ UK: username        │
│ UK: email           │
│ UK: phone           │
│     role            │
│     first_name      │
│     last_name       │
│     created_at      │
│     updated_at      │
└──────────┬──────────┘
           │
           │ 1
           │
           ├──────────────────────────────┐
           │                              │
           │ *                            │ 1 (PROTECT)
           │                              │
┌──────────┴────────────────┐   ┌─────────┴──────────────┐
│ time_clock_clockentry     │   │ team_manager_team      │
│                           │   │                        │
│ PK: id (UUID)             │   │ PK: id (UUID)          │
│ FK: user_id (CASCADE)     │   │ FK: manager_id         │
│     type (IN/OUT)         │   │     name               │
│     timestamp             │   │     description        │
│     note                  │   │     created_at         │
│ UK: (user_id, timestamp)  │   │     updated_at         │
└───────────────────────────┘   └────────┬───────────────┘
                                         │
                                         │ 1
                                         │
                                         │ *
                                         │
                          ┌──────────────┴────────────────────┐
                          │ team_manager_teammembership       │
                          │                                   │
                          │ PK: id (UUID)                     │
                          │ FK: team_id (CASCADE)             │
                          │ FK: user_id (CASCADE) ────────────┼─── to user_user (*)
                          │     joined_at                     │
                          │ UK: (team_id, user_id)            │
                          └───────────────────────────────────┘
```

---

## Database Relationships Summary

### One-to-Many Relationships

1. **user_user → time_clock_clockentry**
   - One user can have many clock entries
   - ON DELETE: CASCADE (delete all clock entries when user is deleted)

2. **user_user → team_manager_team** (as manager)
   - One user can manage one team (enforced at application level)
   - ON DELETE: PROTECT (prevent deletion of user if they manage a team)

### Many-to-Many Relationships

1. **user_user ↔ team_manager_team** (via team_manager_teammembership)
   - Users can be members of multiple teams
   - Teams can have multiple members
   - Junction table: `team_manager_teammembership`
   - ON DELETE: CASCADE (delete membership when either user or team is deleted)

---

## Indexing Strategy

### Performance Optimization Indexes

1. **time_clock_clockentry**:
   - `timestamp` DESC: Fast retrieval of recent clock entries
   - `user_id`: Fast lookup of user's clock entries
   - `(user_id, timestamp)` UNIQUE: Enforces business rule and provides composite index

2. **team_manager_team**:
   - `name`: Fast alphabetical sorting and search
   - `manager_id`: Fast lookup of manager's teams

3. **team_manager_teammembership**:
   - `team_id`: Fast lookup of team members
   - `user_id`: Fast lookup of user's teams
   - `joined_at` DESC: Fast retrieval of recent memberships
   - `(team_id, user_id)` UNIQUE: Prevents duplicates and provides composite index

---

## Data Integrity Rules

### Database-Level Constraints

1. **Unique Constraints**:
   - User email, username, and phone must be unique
   - User cannot have duplicate clock entries at same timestamp
   - User cannot be member of same team multiple times

2. **Foreign Key Constraints**:
   - CASCADE: Automatic cleanup of dependent records (clock entries, memberships)
   - PROTECT: Prevents deletion of users who manage teams

3. **Check Constraints**:
   - User role must be 'EMPLOYEE', 'MANAGER', or 'ADMIN'
   - Clock entry type must be 'IN' or 'OUT'

### Application-Level Validation

1. **ClockEntry**:
   - Cannot clock IN if already clocked IN
   - Cannot clock OUT if already clocked OUT

2. **Team**:
   - Manager must have MANAGER or ADMIN role
   - Manager can only be referent of one team

3. **All Models**:
   - UUID primary keys for security
   - Automatic timestamp management (created_at, updated_at)

---

## Migration History

### Initial Migrations
- `user/0001_initial.py`: Created user_user table
- `time_clock/0001_initial.py`: Created time_clock_clockentry table
- `team_manager/0001_initial.py`: Created team_manager_team and team_manager_teammembership tables

### Schema Modifications
- `user/0002_auto_20251008_0927.py`: Auto-generated changes
- `user/0003_alter_user_email.py`: Modified email field (added unique constraint)
- `user/0004_alter_user_role.py`: Modified role field (added ADMIN choice)
- `time_clock/0002_clockentry_unique_user_timestamp.py`: Added unique constraint
- `time_clock/0003_alter_clockentry_timestamp.py`: Modified timestamp field behavior

---

## Storage Considerations

### Table Size Estimates (Per Record)

- **user_user**: ~500 bytes (base data) + varchar fields
- **time_clock_clockentry**: ~80 bytes + note field
- **team_manager_team**: ~150 bytes + description field
- **team_manager_teammembership**: ~60 bytes

### Growth Patterns

- **High Growth**: `time_clock_clockentry` (multiple entries per user per day)
- **Medium Growth**: `team_manager_teammembership` (as users join teams)
- **Low Growth**: `user_user`, `team_manager_team` (relatively stable)

### Recommended Maintenance

- Regular VACUUM ANALYZE on `time_clock_clockentry` for query performance
- Consider partitioning `time_clock_clockentry` by timestamp for large datasets
- Archive old clock entries if retention policy allows
