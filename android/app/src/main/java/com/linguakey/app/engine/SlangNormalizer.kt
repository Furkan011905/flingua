package com.linguakey.app.engine

import com.linguakey.app.data.LinguaKeyStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

object SlangNormalizer {
    private val trLocale = Locale("tr", "TR")
    private const val REMOTE_URL =
        "https://raw.githubusercontent.com/Furkan011905/flingua/main/slang_map.json"
    private const val SYNC_INTERVAL_MS = 6L * 60L * 60L * 1000L

    private val defaultSlang = mapOf(
        "knk" to "kanka",
        "kank" to "kanka",
        "kanki" to "kanka",
        "olm" to "oğlum",
        "olum" to "oğlum",
        "amk" to "lanet olsun",
        "mk" to "lanet olsun",
        "aq" to "lanet olsun",
        "slm" to "selam",
        "mrb" to "merhaba",
        "nbr" to "ne haber",
        "naber" to "ne haber",
        "nslsn" to "nasılsın",
        "tmm" to "tamam",
        "eyw" to "eyvallah",
        "saol" to "sağ ol",
        "hg" to "hoş geldin",
        "hb" to "hoş bulduk",
        "kib" to "kendine iyi bak",
        "bi" to "bir",
        "bişey" to "bir şey",
        "bisey" to "bir şey",
        "şuan" to "şu an",
        "herşey" to "her şey",
        "napıyorsun" to "ne yapıyorsun",
        "napıyon" to "ne yapıyorsun",
        "noldu" to "ne oldu",
        "valla" to "vallahi",
        "harbi" to "gerçekten",
        "moruk" to "dostum",
        "aga" to "dostum",
        "reis" to "patron",
        "boşver" to "boş ver"
    )

    suspend fun syncIfNeeded(store: LinguaKeyStore, force: Boolean = false) {
        if (!force && System.currentTimeMillis() - store.lastSlangSyncMs < SYNC_INTERVAL_MS) return
        withContext(Dispatchers.IO) {
            runCatching {
                val conn = (URL(REMOTE_URL).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 4000
                    readTimeout = 4000
                }
                if (conn.responseCode in 200..299) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    JSONObject(body) // validate JSON
                    store.saveRemoteSlangMap(body)
                }
                conn.disconnect()
            }
        }
    }

    fun normalize(text: String, store: LinguaKeyStore): String {
        val remote = store.loadRemoteSlangMap()
        val custom = store.loadCustomDictionary()
            .associate { it.turkish.lowercase(trLocale) to it.target }

        return text.split(" ").joinToString(" ") { token ->
            if (token.isEmpty()) return@joinToString ""
            val clean = token.trim { !it.isLetterOrDigit() }
            val lower = clean.lowercase(trLocale)
            val replacement = custom[lower] ?: remote[lower] ?: defaultSlang[lower]
            if (replacement != null && clean.isNotEmpty()) {
                token.replace(clean, replacement)
            } else {
                token
            }
        }
    }
}
