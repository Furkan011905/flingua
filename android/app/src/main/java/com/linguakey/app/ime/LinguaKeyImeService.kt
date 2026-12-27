package com.linguakey.app.ime

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.inputmethodservice.InputMethodService
import android.speech.tts.TextToSpeech
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.TextView
import com.linguakey.app.data.KeyboardTheme
import com.linguakey.app.data.LinguaKeyStore
import com.linguakey.app.data.TargetLanguage
import com.linguakey.app.engine.GoogleTranslateClient
import com.linguakey.app.engine.SlangNormalizer
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.util.Locale

class LinguaKeyImeService : InputMethodService() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var translateJob: Job? = null
    private lateinit var store: LinguaKeyStore
    private var tts: TextToSpeech? = null

    private var isShifted = true
    private var isSymbols = false
    private var currentTranslatedText = ""

    private lateinit var rootLayout: LinearLayout
    private lateinit var keysContainer: LinearLayout
    private lateinit var badgeView: TextView
    private lateinit var previewTextView: TextView
    private lateinit var speakButton: TextView

    private val trLocale = Locale("tr", "TR")

    override fun onCreate() {
        super.onCreate()
        store = LinguaKeyStore(this)
        tts = TextToSpeech(this) {}
        serviceScope.launch {
            SlangNormalizer.syncIfNeeded(store)
        }
    }

    override fun onCreateInputView(): View {
        rootLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        val previewBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(10), dp(6), dp(10), dp(6))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(44)
            )
        }

        badgeView = TextView(this).apply {
            textSize = 11f
            setTypeface(null, Typeface.BOLD)
            setPadding(dp(8), dp(4), dp(8), dp(4))
        }

        val scrollView = HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(8)
                marginEnd = dp(8)
            }
        }

        previewTextView = TextView(this).apply {
            textSize = 14f
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
        }
        scrollView.addView(previewTextView)

        speakButton = TextView(this).apply {
            text = "🔊"
            textSize = 15f
            setPadding(dp(8), dp(4), dp(8), dp(4))
            setOnClickListener {
                if (currentTranslatedText.isNotEmpty()) {
                    tts?.language = store.targetLanguage.speechLocale
                    tts?.speak(currentTranslatedText, TextToSpeech.QUEUE_FLUSH, null, "linguakey_tts")
                }
            }
        }

        previewBar.addView(badgeView)
        previewBar.addView(scrollView)
        previewBar.addView(speakButton)

        keysContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(4), dp(8), dp(4), dp(8))
        }

        rootLayout.addView(previewBar)
        rootLayout.addView(keysContainer)

        renderKeyboard()
        return rootLayout
    }

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        isShifted = true
        renderKeyboard()
        refreshTranslation(isSentenceBoundary = false)
    }

    override fun onDestroy() {
        tts?.shutdown()
        serviceScope.cancel()
        super.onDestroy()
    }

    private fun renderKeyboard() {
        if (!::keysContainer.isInitialized) return
        keysContainer.removeAllViews()

        val palette = paletteFor(store.keyboardTheme)
        rootLayout.setBackgroundColor(palette.bg)
        badgeView.setTextColor(palette.accent)
        badgeView.background = roundedDrawable(Color.argb(38, 99, 102, 241), dp(10).toFloat())
        badgeView.text = store.targetLanguage.badge
        previewTextView.setTextColor(palette.keyFg)
        if (currentTranslatedText.isEmpty()) {
            previewTextView.text = "Türkçe yaz, ${store.targetLanguage.turkishName} karşılığı görünsün..."
        }

        val rows: List<List<Pair<String, Float>>> = if (!isSymbols) {
            fun ch(s: String): Pair<String, Float> =
                (if (isShifted) s.uppercase(trLocale) else s) to 1f
            listOf(
                listOf("q", "w", "e", "r", "t", "y", "u", "ı", "o", "p", "ğ", "ü").map(::ch),
                listOf("a", "s", "d", "f", "g", "h", "j", "k", "l", "ş", "i").map(::ch),
                listOf("⇧" to 1.45f) + listOf("z", "x", "c", "v", "b", "n", "m", "ö", "ç").map(::ch) + listOf("⌫" to 1.45f),
                listOf("123" to 1.4f, "🌐" to 1.2f, "boşluk" to 5.2f, "gönder" to 2.2f)
            )
        } else {
            listOf(
                listOf("1", "2", "3", "4", "5", "6", "7", "8", "9", "0").map { it to 1f },
                listOf("-", "/", ":", ";", "(", ")", "₺", "&", "@", "\"").map { it to 1f },
                listOf("." to 1.2f, "," to 1.2f, "?" to 1.2f, "!" to 1.2f, "'" to 1.2f, "⌫" to 1.6f),
                listOf("ABC" to 1.4f, "🌐" to 1.2f, "boşluk" to 5.2f, "gönder" to 2.2f)
            )
        }

        rows.forEachIndexed { rowIndex, row ->
            val rowLayout = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply {
                    bottomMargin = if (rowIndex < rows.lastIndex) dp(8) else 0
                }
            }

            row.forEachIndexed { idx, (label, weight) ->
                val isSpecial = label in setOf("⇧", "⌫", "123", "ABC", "🌐", "gönder")
                val bgColor = when (label) {
                    "gönder" -> palette.accent
                    "⇧" -> if (isShifted) palette.keyBg else palette.specialBg
                    else -> if (isSpecial) palette.specialBg else palette.keyBg
                }
                val fgColor = if (label == "gönder") Color.WHITE else palette.keyFg

                val btn = TextView(this).apply {
                    text = label
                    gravity = Gravity.CENTER
                    setTextColor(fgColor)
                    setTextSize(
                        TypedValue.COMPLEX_UNIT_SP,
                        when (label) {
                            "boşluk", "gönder", "123", "ABC" -> 14f
                            else -> 19f
                        }
                    )
                    background = roundedDrawable(bgColor, dp(8).toFloat())
                    layoutParams = LinearLayout.LayoutParams(0, dp(44), weight).apply {
                        if (idx < row.lastIndex) marginEnd = dp(if (rowIndex == 0) 3 else 5)
                    }
                    setOnClickListener { view ->
                        view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
                        handleKey(label)
                    }
                }
                rowLayout.addView(btn)
            }

            keysContainer.addView(rowLayout)
        }
    }

    private fun handleKey(label: String) {
        val ic = currentInputConnection ?: return
        when (label) {
            "⇧" -> {
                isShifted = !isShifted
                renderKeyboard()
            }
            "123" -> {
                isSymbols = true
                renderKeyboard()
            }
            "ABC" -> {
                isSymbols = false
                renderKeyboard()
            }
            "🌐" -> {
                val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                imm.showInputMethodPicker()
            }
            "⌫" -> {
                ic.deleteSurroundingText(1, 0)
                refreshTranslation(isSentenceBoundary = false)
            }
            "boşluk" -> {
                ic.commitText(" ", 1)
                refreshTranslation(isSentenceBoundary = false)
            }
            "gönder" -> {
                ic.commitText("\n", 1)
                isShifted = true
                renderKeyboard()
                refreshTranslation(isSentenceBoundary = true)
            }
            else -> {
                ic.commitText(label, 1)
                if (isShifted && !isSymbols) {
                    isShifted = false
                    renderKeyboard()
                }
                val isBoundary = label in setOf(".", "?", "!")
                if (isBoundary) {
                    isShifted = true
                    renderKeyboard()
                }
                refreshTranslation(isSentenceBoundary = isBoundary)
            }
        }
    }

    private fun refreshTranslation(isSentenceBoundary: Boolean) {
        translateJob?.cancel()
        if (!store.isLiveTranslationEnabled) return

        val before = currentInputConnection?.getTextBeforeCursor(180, 0)?.toString().orEmpty()
        val activeSentence = before.substringAfterLast('\n').let { line ->
            val idx = line.lastIndexOfAny(charArrayOf('.', '?', '!'))
            if (idx >= 0 && !isSentenceBoundary) line.substring(idx + 1).trim() else line.trim()
        }

        if (activeSentence.length < 2) {
            currentTranslatedText = ""
            if (::previewTextView.isInitialized) {
                previewTextView.text = "Türkçe yaz, ${store.targetLanguage.turkishName} karşılığı görünsün..."
            }
            return
        }

        val targetLang = store.targetLanguage
        translateJob = serviceScope.launch {
            delay(if (isSentenceBoundary) 60L else 180L)
            val result = GoogleTranslateClient.translate(activeSentence, targetLang, store)
            if (!result.isNullOrEmpty()) {
                currentTranslatedText = result
                previewTextView.text = result
                if (isSentenceBoundary || activeSentence.contains(' ')) {
                    store.appendHistory(activeSentence, result, targetLang.badge)
                }
            }
        }
    }

    private fun roundedDrawable(color: Int, radius: Float): GradientDrawable =
        GradientDrawable().apply {
            setColor(color)
            cornerRadius = radius
        }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    private data class Palette(val bg: Int, val keyBg: Int, val specialBg: Int, val keyFg: Int, val accent: Int)

    private fun paletteFor(theme: KeyboardTheme): Palette = when (theme) {
        KeyboardTheme.SYSTEM -> Palette(
            bg = Color.parseColor("#E5E7EB"),
            keyBg = Color.WHITE,
            specialBg = Color.parseColor("#CBD5E1"),
            keyFg = Color.parseColor("#111827"),
            accent = Color.parseColor("#4F46E5")
        )
        KeyboardTheme.MIDNIGHT -> Palette(
            bg = Color.parseColor("#14161E"),
            keyBg = Color.parseColor("#333845"),
            specialBg = Color.parseColor("#242936"),
            keyFg = Color.WHITE,
            accent = Color.parseColor("#60A5FA")
        )
        KeyboardTheme.OCEAN -> Palette(
            bg = Color.parseColor("#0F2942"),
            keyBg = Color.parseColor("#244D73"),
            specialBg = Color.parseColor("#1A3B5C"),
            keyFg = Color.WHITE,
            accent = Color.parseColor("#38BDF8")
        )
        KeyboardTheme.FOREST -> Palette(
            bg = Color.parseColor("#142B21"),
            keyBg = Color.parseColor("#294D3B"),
            specialBg = Color.parseColor("#1F3D2E"),
            keyFg = Color.WHITE,
            accent = Color.parseColor("#34D399")
        )
    }
}
