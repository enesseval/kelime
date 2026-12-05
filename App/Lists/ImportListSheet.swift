import KelimeCore
import KelimeUI
import SwiftUI

import UniformTypeIdentifiers

/// Listeler › İçe aktar: paste words (or load a txt/csv file) and make them the learner's own list.
struct ImportListSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var title = "İçe aktarılan liste"
    @State private var text = ""
    @State private var source = "paste"
    @State private var plan: ListImport.Plan?
    @State private var picking = false
    @State private var working = false
    @State private var error: String?

    private static let placeholder = "Her satıra bir kelime yaz ya da yapıştır.\nAnlamını da ekleyebilirsin: abandon - terk etmek"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TextField("Liste adı", text: $title)
                        .font(KelimeFont.ui(17, relativeTo: .body))
                        .padding(14)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onChange(of: title) { _, new in if new.count > UserLists.maxTitle { title = String(new.prefix(UserLists.maxTitle)) } }
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $text)
                            .font(KelimeFont.ui(16, relativeTo: .body))
                            .scrollContentBackground(.hidden)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(8)
                            .frame(minHeight: 200)
                        if text.isEmpty {
                            Text(Self.placeholder)
                                .font(KelimeFont.ui(16, relativeTo: .body))
                                .foregroundStyle(Palette.ink2)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                    }
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Button { picking = true } label: {
                        Label("Dosyadan seç", systemImage: "doc")
                    }
                    .buttonStyle(GlassButtonStyle())
                    preview
                    if let error {
                        Text(error).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.amberInk)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle("Liste içe aktar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Vazgeç") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                Button { Task { await create() } } label: {
                    Text("Listeyi oluştur")
                }
                .buttonStyle(PrimaryButtonStyle(height: 54))
                .disabled((plan?.count ?? 0) == 0 || working)
                .opacity((plan?.count ?? 0) == 0 ? 0.5 : 1)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(.bar)
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: Self.fileTypes) { result in
                if case .success(let url) = result { Task { await load(url) } }
            }
            .task(id: text) {
                try? await Task.sleep(for: .milliseconds(200))
                let parsed = ListImport.parse(text)
                plan = await model.read { db in
                    try ListImport.plan(parsed, level: try Preferences.load(db).level, db: db)
                }
            }
        }
    }

    private static var fileTypes: [UTType] {
        [.plainText, .commaSeparatedText, UTType(filenameExtension: SharedList.fileExtension) ?? .data]
    }

    @ViewBuilder private var preview: some View {
        if let plan, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                let matched = plan.matched.count, fresh = plan.custom.count
                Text("**\(plan.count) kelime** · \(matched) uygulamada · \(fresh) yeni")
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                if plan.skippedCount > 0 {
                    Text("Atlandı: \(plan.skippedCount)")
                        .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                }
                if !plan.noMeaning.isEmpty { reason("Anlamı yok", plan.noMeaning) }
                if !plan.tooLong.isEmpty { reason("Çok uzun (40+ harf)", plan.tooLong) }
                if plan.unread > 0 {
                    Text("İlk \(ListImport.maxLines) satır alındı, \(plan.unread) satır alınmadı")
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                }
                if !plan.duplicates.isEmpty { reason("Tekrar", plan.duplicates) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func reason(_ label: String, _ words: [String]) -> some View {
        Text("\(label): \(words.joined(separator: ", "))")
            .font(KelimeFont.ui(13, relativeTo: .footnote))
            .foregroundStyle(Palette.ink2)
    }

    private func load(_ url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        error = nil
        let ext = url.pathExtension.lowercased()
        if ext == SharedList.fileExtension {
            let message = await model.importList(from: url)
            model.pendingToast = message
            dismiss()
            return
        }
        guard let data = try? Data(contentsOf: url),
              let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1254) else {
            error = "Dosya okunamadı."
            return
        }
        if ext == "csv" {
            text = ListImport.csvToText(content)
            source = "csv"
        } else {
            text = content
            source = "txt"
        }
        if title == "İçe aktarılan liste" {
            let name = url.deletingPathExtension().lastPathComponent
            if !name.isEmpty { title = String(name.prefix(UserLists.maxTitle)) }
        }
    }

    private func create() async {
        working = true
        defer { working = false }
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "İçe aktarılan liste" : title
        // Typing after a file load makes it pasted text again only if the learner clears the file; keep the source.
        switch await model.importWords(title: name, text: text, source: source) {
        case .done(let id, let message):
            model.pendingToast = message
            dismiss()
            model.router.wordsPath.append(.userList(id))
        case .limit:
            dismiss()
            try? await Task.sleep(for: .milliseconds(400))
            model.router.showPaywall(.lists)
        case .failed:
            error = "Liste eklenemedi."
        }
    }
}
