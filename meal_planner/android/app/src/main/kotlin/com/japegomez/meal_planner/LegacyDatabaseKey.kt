package com.japegomez.meal_planner

import android.content.Context
import com.it_nomads.fluttersecurestorage.crypto.EncryptedSharedPreferences
import com.it_nomads.fluttersecurestorage.crypto.MasterKey
import javax.crypto.AEADBadTagException

/**
 * Reads the local database key as flutter_secure_storage 9 stored it.
 *
 * Version 9 kept it in EncryptedSharedPreferences, in the same file as the
 * entries saved without encryptedSharedPreferences (the session). Version 10
 * lists that file to migrate it, which throws as soon as it finds one of those
 * other entries, so the key is left behind. Reading it by name still works.
 */
internal object LegacyDatabaseKey {
    private const val FILE = "FlutterSecureStorage"
    private const val KEYSET = "__androidx_security_crypto_encrypted_prefs_key_keyset__"
    private const val ENTRY =
        "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIHNlY3VyZSBzdG9yYWdlCg_meal_planner.db_key"

    /**
     * Returns null when there is no key or it can never be decrypted again (for
     * example, a backup restored on another device). Throws on any other error,
     * so the caller does not replace a key that may still be readable.
     */
    fun read(context: Context): String? {
        val file = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
        if (!file.contains(KEYSET)) return null

        return try {
            val masterKey = MasterKey.Builder(context)
                .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
                .build()
            EncryptedSharedPreferences.create(
                context,
                FILE,
                masterKey,
                EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
                EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM,
            ).getString(ENTRY, null)
        } catch (e: Exception) {
            if (generateSequence<Throwable>(e) { it.cause }.any { it is AEADBadTagException }) {
                null
            } else {
                throw e
            }
        }
    }
}
