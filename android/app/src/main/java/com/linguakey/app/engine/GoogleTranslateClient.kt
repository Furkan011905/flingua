package com.linguakey.app.engine

import android.util.LruCache
import com.linguakey.app.data.LinguaKeyStore
import com.linguakey.app.data.TargetLanguage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

object GoogleTranslateClient {
    private val cache = LruCache<String, String>(120)

    suspend fun translate(
        turkishText: String,
        targetLanguage: TargetLanguage,
        store: LinguaKeyStore
    ): String? {
        val trimmed = turkishText.trim()
        if (trimmed.isEmpty()) return null

        val normalized = SlangNormalizer.normalize(trimmed, store)
        val cacheKey = "${targetLanguage.code}:$normalized"
        cache.get(cacheKey)?.let { return it }

        return withContext(Dispatchers.IO) {
            runCatching {
                val encoded = URLEncoder.encode(normalized, "UTF-8")
                val urlStr =
                    "https://translate.googleapis.com/translate_a/single?client=gtx&sl=tr&tl=${targetLanguage.code}&dt=t&q=$encoded"
                val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    setRequestProperty("User-Agent", "Mozilla/5.0")
                    connectTimeout = 5000
                    readTimeout = 5000
                }
                if (conn.responseCode !in 200..299) {
                    conn.disconnect()
                    return@runCatching null
                }
                val body = conn.inputStream.bufferedReader().use { it.readText() }
                conn.disconnect()

                val root = JSONArray(body)
                val sentences = root.optJSONArray(0) ?: return@runCatching null
                val result = buildString {
                    for (i in 0 until sentences.length()) {
                        val seg = sentences.optJSONArray(i)?.optString(0)
                        if (!seg.isNullOrEmpty()) append(seg)
                    }
                }.trim()

                if (result.isNotEmpty()) {
                    cache.put(cacheKey, result)
                    result
                } else {
                    null
                }
            }.getOrNull()
        }
    }
}
