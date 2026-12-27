package com.linguakey.app.data

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

enum class TargetLanguage(
    val code: String,
    val turkishName: String,
    val speechLocale: Locale
) {
    EN("en", "İngilizce", Locale.US),
    DE("de", "Almanca", Locale.GERMANY),
    ES("es", "İspanyolca", Locale("es", "ES")),
    FR("fr", "Fransızca", Locale.FRANCE),
    AR("ar", "Arapça", Locale("ar", "SA")),
    RU("ru", "Rusça", Locale("ru", "RU")),
    IT("it", "İtalyanca", Locale.ITALY),
    PT("pt", "Portekizce", Locale("pt", "BR")),
    JA("ja", "Japonca", Locale.JAPAN),
    KO("ko", "Korece", Locale.KOREA);

    val badge: String get() = code.uppercase()

    companion object {
        fun fromCode(code: String?): TargetLanguage =
            entries.firstOrNull { it.code == code } ?: EN
    }
}

enum class KeyboardTheme(val id: String, val displayName: String) {
    SYSTEM("system", "Klasik Sistem"),
    MIDNIGHT("midnight", "Koyu Gece"),
    OCEAN("ocean", "Okyanus Mavisi"),
    FOREST("forest", "Orman Yeşili");

    companion object {
        fun fromId(id: String?): KeyboardTheme =
            entries.firstOrNull { it.id == id } ?: SYSTEM
    }
}

data class LearnedItem(
    val turkish: String,
    val translated: String,
    val languageBadge: String
)

data class CustomDictItem(
    val turkish: String,
    val target: String
)

class LinguaKeyStore(context: Context) {
    private val prefs = context.getSharedPreferences("linguakey_prefs", Context.MODE_PRIVATE)

    var targetLanguage: TargetLanguage
        get() = TargetLanguage.fromCode(prefs.getString("target_language", "en"))
        set(value) = prefs.edit().putString("target_language", value.code).apply()

    var keyboardTheme: KeyboardTheme
        get() = KeyboardTheme.fromId(prefs.getString("keyboard_theme", "system"))
        set(value) = prefs.edit().putString("keyboard_theme", value.id).apply()

    var isLiveTranslationEnabled: Boolean
        get() = prefs.getBoolean("live_translation", true)
        set(value) = prefs.edit().putBoolean("live_translation", value).apply()

    fun loadHistory(): List<LearnedItem> {
        val raw = prefs.getString("history", "[]") ?: "[]"
        val arr = runCatching { JSONArray(raw) }.getOrNull() ?: return emptyList()
        return buildList {
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                add(
                    LearnedItem(
                        turkish = obj.optString("tr"),
                        translated = obj.optString("out"),
                        languageBadge = obj.optString("lang", "EN")
                    )
                )
            }
        }
    }

    fun appendHistory(turkish: String, translated: String, badge: String) {
        val tr = turkish.trim()
        val out = translated.trim()
        if (tr.length < 3 || out.isEmpty()) return

        val current = loadHistory().toMutableList()
        if (current.firstOrNull()?.turkish?.equals(tr, ignoreCase = true) == true) return
        current.add(0, LearnedItem(tr, out, badge))
        val trimmed = current.take(200)

        val arr = JSONArray()
        trimmed.forEach {
            arr.put(JSONObject().apply {
                put("tr", it.turkish)
                put("out", it.translated)
                put("lang", it.languageBadge)
            })
        }
        prefs.edit().putString("history", arr.toString()).apply()
    }

    fun clearHistory() {
        prefs.edit().remove("history").apply()
    }

    fun loadCustomDictionary(): List<CustomDictItem> {
        val raw = prefs.getString("custom_dict", "[]") ?: "[]"
        val arr = runCatching { JSONArray(raw) }.getOrNull() ?: return emptyList()
        return buildList {
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                add(CustomDictItem(obj.optString("tr"), obj.optString("out")))
            }
        }
    }

    fun addCustomEntry(turkish: String, target: String) {
        val tr = turkish.trim()
        val out = target.trim()
        if (tr.isEmpty() || out.isEmpty()) return

        val list = loadCustomDictionary()
            .filterNot { it.turkish.equals(tr, ignoreCase = true) }
            .toMutableList()
        list.add(0, CustomDictItem(tr, out))

        val arr = JSONArray()
        list.forEach {
            arr.put(JSONObject().apply {
                put("tr", it.turkish)
                put("out", it.target)
            })
        }
        prefs.edit().putString("custom_dict", arr.toString()).apply()
    }

    fun deleteCustomEntry(turkish: String) {
        val list = loadCustomDictionary().filterNot { it.turkish == turkish }
        val arr = JSONArray()
        list.forEach {
            arr.put(JSONObject().apply {
                put("tr", it.turkish)
                put("out", it.target)
            })
        }
        prefs.edit().putString("custom_dict", arr.toString()).apply()
    }

    fun loadRemoteSlangMap(): Map<String, String> {
        val raw = prefs.getString("remote_slang", "{}") ?: "{}"
        val obj = runCatching { JSONObject(raw) }.getOrNull() ?: return emptyMap()
        return buildMap {
            val keys = obj.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                put(key, obj.optString(key))
            }
        }
    }

    fun saveRemoteSlangMap(jsonString: String) {
        prefs.edit()
            .putString("remote_slang", jsonString)
            .putLong("last_slang_sync", System.currentTimeMillis())
            .apply()
    }

    val lastSlangSyncMs: Long
        get() = prefs.getLong("last_slang_sync", 0L)
}
