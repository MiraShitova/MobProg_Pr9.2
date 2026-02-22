# Особистий щоденник (Journal) з SQLite

Простий щоденник на Flutter з використанням SQLite для локального зберігання даних.

## Мета

Створити щоденник з відстеженням настрою, тегами, зв'язками "багато-до-багатьох" та пошуком по записах через JOIN-запити.

---

## Database Schema

Схема бази даних складається з 3 основних таблиць та 1 зв'язуючої таблиці.

### `journal_entries`

Зберігає основні записи щоденника.

```sql
CREATE TABLE journal_entries(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  mood TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT,
  is_favorite INTEGER NOT NULL DEFAULT 0,
  word_count INTEGER NOT NULL
)
```

### `tags`

Зберігає унікальні теги та їх кольори.

```sql
CREATE TABLE tags(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  color TEXT NOT NULL,
  created_at TEXT NOT NULL
)
```

### `entry_tags`

Зв'язуюча таблиця для реалізації зв'язку "багато-до-багатьох" між записами та тегами.

```sql
CREATE TABLE entry_tags(
  entry_id INTEGER NOT NULL,
  tag_id INTEGER NOT NULL,
  PRIMARY KEY (entry_id, tag_id),
  FOREIGN KEY (entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE,
  FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
)
```

### Індекси

Для прискорення запитів створено наступні індекси:

*   `idx_entries_created_at` на `journal_entries(created_at)`
*   `idx_entries_mood` на `journal_entries(mood)`
*   `idx_tags_name` на `tags(name)`
