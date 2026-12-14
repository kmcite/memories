package dev.loner.memories

import android.content.Context
import dev.loner.memories.database.DatabaseApi
import dev.loner.memories.database.DatabaseDocument
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class DatabaseHost(context: Context) : DatabaseApi {
  private val store = MemoriesDatabaseStore.open(context)

  override suspend fun open() = withContext(Dispatchers.IO) { store.initialize() }

  override suspend fun get(collection: String, id: String) =
    withContext(Dispatchers.IO) { store.get(collection, id) }

  override suspend fun getAll(collection: String) =
    withContext(Dispatchers.IO) { store.getAll(collection) }

  override suspend fun put(collection: String, id: String, dataJson: String) =
    withContext(Dispatchers.IO) { store.put(collection, id, dataJson) }

  override suspend fun putMany(collection: String, documents: List<DatabaseDocument>) =
    withContext(Dispatchers.IO) { store.putMany(collection, documents) }

  override suspend fun remove(collection: String, id: String) =
    withContext(Dispatchers.IO) { store.remove(collection, id) }

  override suspend fun removeMany(collection: String, ids: List<String>) =
    withContext(Dispatchers.IO) { store.removeMany(collection, ids) }

  override suspend fun removeAll(collection: String) =
    withContext(Dispatchers.IO) { store.removeAll(collection) }
}