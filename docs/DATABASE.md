# Database Schema

The application uses **SQLite** via `sqflite`, managed by `DatabaseHelper` (`lib/core/database/database_helper.dart`).

- **Database file:** `ftp_server.db` (inside `getDatabasesPath()`)
- **Schema version:** `3`

---

## Tables

### 1. `roles`
Stores predefined and custom RBAC roles.

| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `TEXT` | `PRIMARY KEY` |
| `name` | `TEXT` | `NOT NULL UNIQUE` |
| `description` | `TEXT` | `NOT NULL` |
| `permissions` | `TEXT` | `NOT NULL` |
| `color` | `TEXT` | `NOT NULL` |
| `priority` | `INTEGER` | `NOT NULL` |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 1` |
| `created_at` | `TEXT` | `NOT NULL` |
| `updated_at` | `TEXT` | Nullable |

Indexes: `idx_roles_name`, `idx_roles_is_active`.

---

### 2. `users`
Stores FTP/HTTP user accounts, salted password hashes, and per-user quotas/paths.

| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `TEXT` | `PRIMARY KEY` |
| `username` | `TEXT` | `NOT NULL UNIQUE` |
| `email` | `TEXT` | `NOT NULL` |
| `password_hash` | `TEXT` | `NOT NULL` |
| `password_salt` | `TEXT` | Nullable (added in schema upgrade) |
| `role_id` | `TEXT` | `FOREIGN KEY (role_id) REFERENCES roles (id)` |
| `permissions` | `TEXT` | `NOT NULL` |
| `root_path` | `TEXT` | Nullable |
| `max_connections` | `INTEGER` | `NOT NULL DEFAULT 5` |
| `max_file_size` | `INTEGER` | `NOT NULL DEFAULT 100` |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 1` |
| `created_at` | `TEXT` | `NOT NULL` |
| `updated_at` | `TEXT` | Nullable |
| `last_login` | `TEXT` | Nullable |

Indexes: `idx_users_username`, `idx_users_role_id`.

---

### 3. `activity_logs`
Records file and authentication events across `FTP`, `FTPS`, `HTTP`, and `HTTPS`.

| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `TEXT` | `PRIMARY KEY` (UUID v4) |
| `username` | `TEXT` | `NOT NULL` |
| `action` | `TEXT` | `NOT NULL` |
| `file_path` | `TEXT` | Nullable |
| `protocol` | `TEXT` | `NOT NULL` |
| `result` | `TEXT` | `NOT NULL` (`success`, `failed`, `denied`) |
| `client_ip` | `TEXT` | Nullable |
| `timestamp` | `TEXT` | `NOT NULL` |

Indexes: `idx_activity_logs_timestamp (timestamp DESC)`.

---

### 4. `app_settings`
Key-value persistence for application settings.

| Column | Type | Constraints |
| :--- | :--- | :--- |
| `key` | `TEXT` | `PRIMARY KEY` |
| `value` | `TEXT` | `NOT NULL` |
| `updated_at` | `TEXT` | `NOT NULL` |
