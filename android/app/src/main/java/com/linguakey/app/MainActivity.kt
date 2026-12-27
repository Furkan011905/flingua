package com.linguakey.app

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.linguakey.app.data.*

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val store = LinguaKeyStore(this)
        setContent {
            MaterialTheme(
                colorScheme = lightColorScheme(
                    primary = Color(0xFF4F46E5),
                    secondary = Color(0xFF06B6D4),
                    background = Color(0xFFF3F4F6),
                    surface = Color.White
                )
            ) {
                LinguaKeyMainScreen(store)
            }
        }
    }
}

@Composable
fun LinguaKeyMainScreen(store: LinguaKeyStore) {
    var selectedTab by remember { mutableIntStateOf(0) }
    val tabs = listOf(
        "Kurulum" to Icons.Rounded.Keyboard,
        "Geçmiş" to Icons.Rounded.MenuBook,
        "Sözlük" to Icons.Rounded.LibraryAdd,
        "Ayarlar" to Icons.Rounded.Settings,
        "Destek" to Icons.Rounded.Favorite
    )

    Scaffold(
        containerColor = Color(0xFFF3F4F6),
        bottomBar = {
            NavigationBar(
                containerColor = Color.White,
                tonalElevation = 4.dp
            ) {
                tabs.forEachIndexed { index, (title, icon) ->
                    NavigationBarItem(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        icon = { Icon(icon, contentDescription = title) },
                        label = { Text(title, fontSize = 11.sp) }
                    )
                }
            }
        }
    ) { padding ->
        Box(modifier = Modifier.padding(padding).fillMaxSize()) {
            when (selectedTab) {
                0 -> SetupTab()
                1 -> HistoryTab(store)
                2 -> DictionaryTab(store)
                3 -> SettingsTab(store)
                4 -> DonateTab()
            }
        }
    }
}

@Composable
fun SetupTab() {
    val context = LocalContext.current
    var testText by remember { mutableStateOf("") }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(22.dp))
                .background(
                    Brush.linearGradient(
                        listOf(Color(0xFF4F46E5), Color(0xFF2563EB), Color(0xFF06B6D4))
                    )
                )
                .padding(20.dp)
        ) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Türkçe Yaz, Anında Öğren", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Text(
                    "Mesajların karşı tarafa Türkçe gider; klavyenin üst çubuğunda seçtiğin 10 dilden birindeki karşılığı görünür.",
                    color = Color.White.copy(alpha = 0.9f),
                    fontSize = 14.sp
                )
            }
        }

        Card(
            shape = RoundedCornerShape(20.dp),
            colors = CardDefaults.cardColors(containerColor = Color.White)
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("Klavyeyi Etkinleştirme", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                Text("1. Aşağıdaki butondan LinguaKey TR Klavye'yi etkinleştir.", fontSize = 13.sp)
                Text("2. Ardından Klavye Seç butonundan LinguaKey'i aktif klavyen yap.", fontSize = 13.sp)

                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(
                        onClick = {
                            context.startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                        },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Klavyeyi Aç")
                    }
                    FilledTonalButton(
                        onClick = {
                            val imm = context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                            imm.showInputMethodPicker()
                        },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Klavye Seç")
                    }
                }
            }
        }

        Card(
            shape = RoundedCornerShape(20.dp),
            colors = CardDefaults.cardColors(containerColor = Color.White)
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Burada Test Et", fontWeight = FontWeight.Bold, color = Color(0xFF4F46E5))
                OutlinedTextField(
                    value = testText,
                    onValueChange = { testText = it },
                    placeholder = { Text("Türkçe bir şeyler yazmayı dene...") },
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.fillMaxWidth().heightIn(min = 100.dp)
                )
            }
        }
    }
}

@Composable
fun HistoryTab(store: LinguaKeyStore) {
    var items by remember { mutableStateOf(store.loadHistory()) }

    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("Öğrenilenler", fontSize = 22.sp, fontWeight = FontWeight.Bold)
            if (items.isNotEmpty()) {
                TextButton(onClick = {
                    store.clearHistory()
                    items = emptyList()
                }) {
                    Text("Temizle", color = Color.Red)
                }
            }
        }
        Spacer(modifier = Modifier.height(10.dp))

        if (items.isEmpty()) {
            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Henüz kaydedilmiş cümle yok.", color = Color.Gray)
            }
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                items(items) { item ->
                    Card(
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = Color.White),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text(item.turkish, fontWeight = FontWeight.Medium)
                            Text("[${item.languageBadge}] ${item.translated}", color = Color(0xFF4F46E5), fontSize = 14.sp)
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun DictionaryTab(store: LinguaKeyStore) {
    var tr by remember { mutableStateOf("") }
    var target by remember { mutableStateOf("") }
    var entries by remember { mutableStateOf(store.loadCustomDictionary()) }

    Column(modifier = Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Özel Sözlük", fontSize = 22.sp, fontWeight = FontWeight.Bold)

        Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
            Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    value = tr,
                    onValueChange = { tr = it },
                    label = { Text("Türkçe (ör. knk)") },
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth()
                )
                OutlinedTextField(
                    value = target,
                    onValueChange = { target = it },
                    label = { Text("Karşılığı (ör. bro)") },
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth()
                )
                Button(
                    onClick = {
                        store.addCustomEntry(tr, target)
                        tr = ""
                        target = ""
                        entries = store.loadCustomDictionary()
                    },
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("Sözlüğe Ekle")
                }
            }
        }

        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(entries) { entry ->
                Card(shape = RoundedCornerShape(14.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(entry.turkish, fontWeight = FontWeight.SemiBold)
                            Text(entry.target, color = Color(0xFF4F46E5), fontSize = 13.sp)
                        }
                        IconButton(onClick = {
                            store.deleteCustomEntry(entry.turkish)
                            entries = store.loadCustomDictionary()
                        }) {
                            Icon(Icons.Rounded.Delete, contentDescription = "Sil", tint = Color.Red)
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun SettingsTab(store: LinguaKeyStore) {
    var selectedLang by remember { mutableStateOf(store.targetLanguage) }
    var selectedTheme by remember { mutableStateOf(store.keyboardTheme) }
    var liveEnabled by remember { mutableStateOf(store.isLiveTranslationEnabled) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Text("Ayarlar", fontSize = 22.sp, fontWeight = FontWeight.Bold)

        Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(16.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text("Canlı Google Translate Çevirisi", fontWeight = FontWeight.SemiBold)
                    Text("Yazdıkların internet üzerinden anında çevrilir.", fontSize = 12.sp, color = Color.Gray)
                }
                Switch(checked = liveEnabled, onCheckedChange = {
                    liveEnabled = it
                    store.isLiveTranslationEnabled = it
                })
            }
        }

        Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Hedef Dil (10 Dil)", fontWeight = FontWeight.Bold)
                TargetLanguage.entries.forEach { lang ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(if (selectedLang == lang) Color(0xFFEEF2FF) else Color.Transparent)
                            .clickable {
                                selectedLang = lang
                                store.targetLanguage = lang
                            }
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("${lang.turkishName} (${lang.badge})", fontWeight = FontWeight.Medium)
                        if (selectedLang == lang) {
                            Icon(Icons.Rounded.CheckCircle, contentDescription = null, tint = Color(0xFF4F46E5))
                        }
                    }
                }
            }
        }

        Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Klavye Teması", fontWeight = FontWeight.Bold)
                KeyboardTheme.entries.forEach { theme ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(if (selectedTheme == theme) Color(0xFFEEF2FF) else Color.Transparent)
                            .clickable {
                                selectedTheme = theme
                                store.keyboardTheme = theme
                            }
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(theme.displayName)
                        if (selectedTheme == theme) {
                            Icon(Icons.Rounded.CheckCircle, contentDescription = null, tint = Color(0xFF4F46E5))
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun DonateTab() {
    val context = LocalContext.current
    var selectedTier by remember { mutableStateOf("☕ Kahve Ismarla (₺50)") }
    val iban = "TR00 0000 0000 0000 0000 0000 00"
    val tiers = listOf(
        "☕ Kahve Ismarla (₺50)" to "Geliştirici ekibine küçük bir motivasyon",
        "🚀 Geliştirmeye Destek (₺150)" to "Yeni özellikler ve sunucu giderleri",
        "💎 Süper Destekçi (₺300)" to "Projenin büyümesine büyük katkı"
    )

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(22.dp))
                .background(
                    Brush.linearGradient(
                        listOf(Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF4F46E5))
                    )
                )
                .padding(22.dp)
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Icon(Icons.Rounded.Favorite, contentDescription = null, tint = Color.White, modifier = Modifier.size(44.dp))
                Spacer(modifier = Modifier.height(8.dp))
                Text("LinguaKey Ekibine Destek Ol", color = Color.White, fontSize = 19.sp, fontWeight = FontWeight.Bold)
                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    "Uygulamayı ücretsiz ve reklamsız geliştirebilmemiz için destek olabilirsiniz.",
                    color = Color.White.copy(alpha = 0.9f),
                    fontSize = 13.sp
                )
            }
        }

        tiers.forEach { (title, subtitle) ->
            val selected = selectedTier == title
            Card(
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = Color.White),
                modifier = Modifier
                    .fillMaxWidth()
                    .border(
                        width = if (selected) 2.dp else 0.dp,
                        color = if (selected) Color(0xFF8B5CF6) else Color.Transparent,
                        shape = RoundedCornerShape(16.dp)
                    )
                    .clickable { selectedTier = title }
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Text(title, fontWeight = FontWeight.SemiBold)
                    Text(subtitle, fontSize = 12.sp, color = Color.Gray)
                }
            }
        }

        Button(
            onClick = {
                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://github.com/sponsors/Furkan011905")))
            },
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier.fillMaxWidth().height(50.dp)
        ) {
            Text("Online Destek Sayfasına Git", fontWeight = FontWeight.Bold)
        }

        Card(shape = RoundedCornerShape(18.dp), colors = CardDefaults.cardColors(containerColor = Color.White)) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("IBAN ile Destek", fontWeight = FontWeight.Bold, color = Color(0xFF16A34A))
                Text(
                    iban,
                    fontFamily = FontFamily.Monospace,
                    fontSize = 13.sp,
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color(0xFFF3F4F6))
                        .padding(10.dp)
                )
                Button(
                    onClick = {
                        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                        cm.setPrimaryClip(ClipData.newPlainText("IBAN", iban))
                        Toast.makeText(context, "IBAN kopyalandı!", Toast.LENGTH_SHORT).show()
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("IBAN'ı Kopyala")
                }
            }
        }
    }
}
