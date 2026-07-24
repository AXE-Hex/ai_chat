"""SQLite persistence for conversations and generation settings."""
import json
import sqlite3
from pathlib import Path
from typing import Any


class ChatStore:
    def __init__(self, path: str = "data/chat.db") -> None:
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        self.connection = sqlite3.connect(path, check_same_thread=False)
        self.connection.row_factory = sqlite3.Row
        self.connection.executescript("""
            CREATE TABLE IF NOT EXISTS conversations (
              id TEXT PRIMARY KEY, title TEXT NOT NULL, created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL, messages TEXT NOT NULL DEFAULT '[]', token_count INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        """)
        self.connection.commit()

    def conversations(self, query: str = "") -> list[dict[str, Any]]:
        statement = "SELECT * FROM conversations"
        params: tuple[str, ...] = ()
        if query:
            statement += " WHERE title LIKE ? OR messages LIKE ?"
            params = (f"%{query}%", f"%{query}%")
        rows = self.connection.execute(statement + " ORDER BY updated_at DESC", params).fetchall()
        return [{**dict(row), "messages": json.loads(row["messages"])} for row in rows]

    def save_conversation(self, conversation: dict[str, Any]) -> None:
        self.connection.execute("""INSERT INTO conversations VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET title=excluded.title, updated_at=excluded.updated_at,
            messages=excluded.messages, token_count=excluded.token_count""", (
            conversation["id"], conversation["title"], conversation["created_at"],
            conversation["updated_at"], json.dumps(conversation["messages"]), conversation["token_count"],
        ))
        self.connection.commit()

    def delete_conversation(self, conversation_id: str) -> bool:
        cursor = self.connection.execute("DELETE FROM conversations WHERE id = ?", (conversation_id,))
        self.connection.commit()
        return cursor.rowcount > 0

    def get_settings(self) -> dict[str, Any]:
        row = self.connection.execute("SELECT value FROM settings WHERE key = 'generation'").fetchone()
        return json.loads(row[0]) if row else {}

    def save_settings(self, value: dict[str, Any]) -> None:
        self.connection.execute("INSERT OR REPLACE INTO settings VALUES ('generation', ?)", (json.dumps(value),))
        self.connection.commit()
