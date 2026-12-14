package dev.loner.memories

import dev.loner.memories.database.DatabaseDocument
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

private const val DB_NAME = "memories.db"
private const val DB_VERSION = 1

class MemoriesDatabaseHelper(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DB_NAME, null, DB_VERSION) {

  override fun onCreate(db: SQLiteDatabase) {
    db.execSQL(
      """
      CREATE TABLE records (
        collection TEXT NOT NULL,
        id TEXT NOT NULL,
        data TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (collection, id)
      )
      """.trimIndent(),
    )
    db.execSQL(
      "CREATE INDEX idx_records_collection_updated ON records(collection, updated_at DESC)",
    )
  }

  override fun onConfigure(db: SQLiteDatabase) {
    super.onConfigure(db)
    db.enableWriteAheadLogging()
    db.rawQuery("PRAGMA busy_timeout = 5000", null).use { cursor ->
      cursor.moveToFirst()
    }
  }

  override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) = Unit

  fun initialize() {
    writableDatabase.rawQuery("SELECT 1", null).use { cursor ->
      cursor.moveToFirst()
    }
  }

  fun getAll(collection: String): List<DatabaseDocument> {
    val documents = mutableListOf<DatabaseDocument>()
    readableDatabase.rawQuery(
      """
      SELECT id, data FROM records
      WHERE collection = ?
      ORDER BY updated_at DESC, id
      """.trimIndent(),
      arrayOf(collection),
    ).use { cursor ->
      while (cursor.moveToNext()) {
        documents += DatabaseDocument(
          id = cursor.getString(0),
          dataJson = cursor.getString(1),
        )
      }
    }
    return documents
  }

  fun get(collection: String, id: String): DatabaseDocument? {
    readableDatabase.rawQuery(
      "SELECT id, data FROM records WHERE collection = ? AND id = ?",
      arrayOf(collection, id),
    ).use { cursor ->
      if (!cursor.moveToFirst()) return null
      return DatabaseDocument(
        id = cursor.getString(0),
        dataJson = cursor.getString(1),
      )
    }
  }

  fun put(collection: String, id: String, dataJson: String): String {
    upsert(writableDatabase, collection, id, dataJson)
    return id
  }

  fun putMany(collection: String, documents: List<DatabaseDocument>): List<String> {
    val db = writableDatabase
    val ids = ArrayList<String>(documents.size)
    db.beginTransaction()
    try {
      for (document in documents) {
        upsert(db, collection, document.id, document.dataJson)
        ids += document.id
      }
      db.setTransactionSuccessful()
    } finally {
      db.endTransaction()
    }
    return ids
  }

  fun remove(collection: String, id: String) {
    writableDatabase.execSQL(
      "DELETE FROM records WHERE collection = ? AND id = ?",
      arrayOf(collection, id),
    )
  }

  fun removeMany(collection: String, ids: List<String>) {
    if (ids.isEmpty()) return
    val db = writableDatabase
    db.beginTransaction()
    try {
      val placeholders = ids.joinToString(",") { "?" }
      db.execSQL(
        "DELETE FROM records WHERE collection = ? AND id IN ($placeholders)",
        arrayOf(collection, *ids.toTypedArray()),
      )
      db.setTransactionSuccessful()
    } finally {
      db.endTransaction()
    }
  }

  fun removeAll(collection: String) {
    writableDatabase.execSQL(
      "DELETE FROM records WHERE collection = ?",
      arrayOf(collection),
    )
  }

  private fun upsert(
    db: SQLiteDatabase,
    collection: String,
    id: String,
    dataJson: String,
  ) {
    db.execSQL(
      """
      INSERT INTO records (collection, id, data, updated_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(collection, id) DO UPDATE SET
        data = excluded.data,
        updated_at = excluded.updated_at
      """.trimIndent(),
      arrayOf<Any>(collection, id, dataJson, System.currentTimeMillis()),
    )
  }
}

object MemoriesDatabaseStore {
  @Volatile
  private var helper: MemoriesDatabaseHelper? = null

  @Synchronized
  fun open(context: Context): MemoriesDatabaseHelper {
    helper?.let { return it }
    return MemoriesDatabaseHelper(context).also { helper = it }
  }
}
