package com.enesseval.kilitkelime.ui.lists

import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.learning.ListImport
import com.enesseval.kilitkelime.core.learning.SharedList
import com.enesseval.kilitkelime.core.learning.UserListException
import com.enesseval.kilitkelime.core.learning.UserLists
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.TintedButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.words.SearchFieldPlain
import com.enesseval.kilitkelime.ui.loadData
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

private const val MAX_FILE_BYTES = 1_000_000

/** "Liste içe aktar" (docs/SYNC.md, 2026-12-05): paste or pick a file, preview, create. */
@Composable
fun ImportListSheet(onClose: () -> Unit) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val pro by app.model.isPro.collectAsState()
    var title by rememberSaveable { mutableStateOf(ListImport.DEFAULT_TITLE) }
    var text by rememberSaveable { mutableStateOf("") }
    var source by rememberSaveable { mutableStateOf("paste") }
    var error by remember { mutableStateOf<String?>(null) }
    var busy by remember { mutableStateOf(false) }
    val data by loadData { db -> Preferences.load(db).level to ListImport.index(db) }
    val preview = remember(text, data) { data?.let { (level, index) -> ListImport.preview(text, level, index) } }

    fun open(uri: Uri) = scope.launch {
        error = null
        val file = withContext(Dispatchers.IO) { readFile(context, uri) }
        val extension = file?.first?.substringAfterLast('.', "")?.lowercase()
        val body = file?.second
        when {
            body == null -> error = "Bu dosya okunamadı"
            extension == "txt" -> { text = body; source = "file" }
            extension == "csv" -> { text = ListImport.csvToText(body); source = "file" }
            // A shared list goes the same way as one opened from outside the app.
            extension == SharedList.FILE_EXTENSION -> {
                val shared = runCatching { SharedList.decode(body) }.getOrNull()
                if (shared == null) {
                    error = "Bu dosya okunamadı"
                    return@launch
                }
                val list = app.model.writeAndRequeue("import", keepCurrent = false) { db -> UserLists.import(shared, db) }
                Analytics.send(Analytics.Event.listImported, mapOf("source" to "file"))
                router.toast = "\"${list.title}\" eklendi"
                onClose()
                router.openList(list.id)
            }
            else -> error = "Bu dosya okunamadı"
        }
    }
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri -> if (uri != null) open(uri) }

    fun create() {
        val ready = preview ?: return
        val level = data?.first ?: return
        if (busy || ready.count == 0) return
        busy = true
        scope.launch {
            try {
                val list = app.model.writeAndRequeue("list-import", keepCurrent = false) { db ->
                    ListImport.create(title, ready, level, pro, db)
                }
                Analytics.send(
                    Analytics.Event.listImported,
                    mapOf("count" to "${ready.count}", "matched" to "${ready.matched}", "custom" to "${ready.custom}", "source" to source),
                )
                router.toast = ListImport.message(list.title, ready)
                onClose()
                router.openList(list.id)
                app.account.sync()
            } catch (e: UserListException) {
                if (e.reason == UserListException.Reason.LIMIT_REACHED) {
                    onClose()
                    router.showPaywall(PaywallTrigger.LISTS)
                } else error = "Liste oluşturulamadı"
            } finally {
                busy = false
            }
        }
    }

    Column(
        Modifier.padding(horizontal = 20.dp).navigationBarsPadding().imePadding().padding(bottom = 16.dp).verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("Liste içe aktar", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
        Text("Liste adı", style = KelimeType.ui(13.sp), color = c.ink2)
        SearchFieldPlain(title, ListImport.DEFAULT_TITLE) { title = it.take(UserLists.MAX_TITLE) }
        Box(Modifier.fillMaxWidth().heightIn(min = 140.dp, max = 220.dp).clip(RoundedCornerShape(12.dp)).background(c.surface2).padding(12.dp)) {
            if (text.isEmpty()) {
                Text("Her satıra bir kelime yaz ya da yapıştır.\nAnlamını da ekleyebilirsin: abandon - terk etmek", style = KelimeType.ui(15.sp), color = c.ink2)
            }
            BasicTextField(
                text,
                { text = it; if (it.isEmpty()) source = "paste" },
                textStyle = KelimeType.ui(15.sp).copy(color = c.ink),
                cursorBrush = SolidColor(c.accent),
                modifier = Modifier.fillMaxWidth(),
            )
        }
        TintedButton("Dosyadan seç") { picker.launch(arrayOf("*/*")) }
        error?.let { Text(it, style = KelimeType.ui(13.sp), color = c.amberInk) }
        if (preview != null) {
            Text(
                buildAnnotatedString {
                    withStyle(SpanStyle(fontWeight = FontWeight.Bold, color = c.ink)) { append("${preview.count} kelime") }
                    append(" · ${preview.matched} uygulamada · ${preview.custom} yeni")
                },
                style = KelimeType.ui(14.sp), color = c.ink2,
            )
            val small = KelimeType.ui(13.sp)
            if (preview.skipped > 0) {
                Text("Atlandı: ${preview.skipped}", style = small, color = c.amberInk)
                if (preview.noMeaning.isNotEmpty()) Text("Anlamı yok: ${preview.noMeaning.joinToString(", ")}", style = small, color = c.ink2)
                if (preview.tooLong.isNotEmpty()) Text("Çok uzun (40+ harf): ${preview.tooLong.joinToString(", ")}", style = small, color = c.ink2)
                if (preview.overLimit > 0) Text("İlk ${ListImport.MAX_LINES} satır alındı, ${preview.overLimit} satır alınmadı", style = small, color = c.ink2)
            }
            if (preview.repeats.isNotEmpty()) Text("Tekrar: ${preview.repeats.joinToString(", ")}", style = small, color = c.ink2)
        }
        PrimaryButton("Listeyi oluştur", enabled = !busy && (preview?.count ?: 0) > 0) { create() }
    }
}

/** The file's name and text (UTF-8, else Windows-1254 as Turkish Excel writes), or null. */
private fun readFile(context: android.content.Context, uri: Uri): Pair<String, String>? = runCatching {
    val resolver = context.contentResolver
    val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
        if (it.moveToFirst()) it.getString(0) else null
    } ?: uri.lastPathSegment.orEmpty()
    val bytes = resolver.openInputStream(uri)?.use { input ->
        val out = java.io.ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (out.size() <= MAX_FILE_BYTES) {
            val read = input.read(buffer)
            if (read < 0) break
            out.write(buffer, 0, read)
        }
        out.toByteArray()
    } ?: return null
    if (bytes.size > MAX_FILE_BYTES) return null
    val utf8 = bytes.toString(Charsets.UTF_8)
    val body = if ('\uFFFD' in utf8) String(bytes, charset("windows-1254")) else utf8
    name to body.removePrefix("\uFEFF")
}.getOrNull()
