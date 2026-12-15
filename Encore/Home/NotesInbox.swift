import SwiftUI
import SwiftData

extension InstantNote {
    var kindIcon: String {
        if audioPath != nil { return "waveform" }
        if videoPath != nil { return "video.fill" }
        if imagePath != nil { return "photo.fill" }
        return "text.alignleft"
    }

    var previewText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if audioPath != nil { return String(localized: "Hlasová poznámka · \(voiceTimeString(audioDuration ?? 0))") }
        if imagePath != nil { return String(localized: "Fotka") }
        return videoPath != nil ? String(localized: "Tréningové video") : String(localized: "Prázdna poznámka")
    }
}

// MARK: - Home strip
/// Not-yet-imported notes under the capture field on Home. One note fills the row; more notes scroll
/// and snap to the same left edge as the rest of the screen.
struct NotesInboxStrip: View {
    let notes: [InstantNote]
    let onOpenAll: () -> Void
    let onOpenNote: (InstantNote) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// A note that is also a reflection asks first: deleting it deletes the reflection too.
    @State private var noteToConfirm: InstantNote?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "DENNÍK"), systemImage: "book.pages", count: notes.count) {
                Button(action: onOpenAll) {
                    HStack(spacing: 4) {
                        Text("Všetky")
                        Image(systemName: "chevron.right")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Color.white.opacity(0.7))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Celý denník")
            }

            if notes.isEmpty {
                Text("Čo zapíšeš alebo nahráš, uloží sa do Denníka. Neskôr to jedným ťuknutím pridáš k figúre.")
                    .font(.caption)
                    .foregroundColor(Color.white.opacity(0.78))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            } else if notes.count == 1, let note = notes.first {
                card(note, isFullWidth: true)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 10) {
                        ForEach(notes.prefix(12)) { note in
                            card(note, isFullWidth: false)
                                .transition(.asymmetric(
                                    insertion: .scale(scale: 0.7, anchor: .leading).combined(with: .opacity),
                                    removal: .opacity
                                ))
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.vertical, 2)
                }
                .scrollTargetBehavior(.viewAligned)
                // Cards slide out to the screen edge on a phone; in a column of a wide screen they stop at its edge.
                .scrollClipDisabled(sizeClass != .regular)
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.8), value: notes.map(\.id))
        .sensoryFeedback(.selection, trigger: notes.first?.isPinned)
        .confirmationDialog("Zmazať poznámku?", isPresented: Binding(get: { noteToConfirm != nil }, set: { if !$0 { noteToConfirm = nil } }),
                            titleVisibility: .visible, presenting: noteToConfirm) { note in
            Button("Zmazať", role: .destructive) { remove(note) }
            Button("Ponechať", role: .cancel) {}
        } message: { _ in
            Text(InstantNote.reflectionDeleteWarning)
        }
    }

    private func remove(_ note: InstantNote) {
        note.delete(in: modelContext)
        try? modelContext.save()
    }

    private func card(_ note: InstantNote, isFullWidth: Bool) -> some View {
        Button { onOpenNote(note) } label: { NoteCard(note: note, isFullWidth: isFullWidth) }
            .buttonStyle(.pressable)
            .contextMenu {
                Button {
                    note.isPinned.toggle()
                    try? modelContext.save()
                } label: {
                    Label(note.isPinned ? "Odopnúť" : "Pripnúť", systemImage: note.isPinned ? "pin.slash" : "pin")
                }
                Button(role: .destructive) {
                    if note.reflection(in: modelContext) != nil { noteToConfirm = note } else { remove(note) }
                } label: {
                    Label("Zmazať", systemImage: "trash")
                }
            }
    }
}

private struct NoteCard: View {
    let note: InstantNote
    var isFullWidth = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: note.kindIcon)
                    .font(.caption2.weight(.bold))
                    .foregroundColor(Color.gold400)
                if note.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(Color.gold300)
                        .accessibilityLabel("Pripnutá")
                }
                Spacer(minLength: 0)
                Text(note.createdAt, format: .relative(presentation: .numeric, unitsStyle: .abbreviated))
                    .font(.caption2.weight(.medium))
                    .foregroundColor(Color.textSecondary)
            }

            Text(note.previewText)
                .font(.footnote.weight(.medium))
                .foregroundColor(.white.opacity(0.92))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .topLeading)

            if let dance = note.danceName {
                Text(dance)
                    .font(.caption2.weight(.bold))
                    .foregroundColor(Color.obsidian900)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.gold400, in: Capsule())
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(width: isFullWidth ? nil : 186, height: 118, alignment: .topLeading)
        .frame(maxWidth: isFullWidth ? .infinity : nil, alignment: .topLeading)
        .homeCard(cornerRadius: 16)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Edit one note
/// One note, laid out like Home: recording or video on top, the text field, then what to do with it.
struct NoteDetailSheet: View {
    @Bindable var note: InstantNote
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showFigurePicker = false
    @State private var confirmDelete = false
    @State private var sweepTrigger = 0
    /// The reflection whose words this note carries into Denník, when it is one: it follows what is changed here.
    @State private var reflection: TrainingLogEntry?
    @FocusState private var isWriting: Bool

    /// A voice note or a video goes to a figure as it is; only a text note is written here.
    private var showsText: Bool { (note.audioPath == nil && note.videoPath == nil && note.imagePath == nil) || note.hasText }
    /// Once the text field is shown it stays: deleting all of the text of a voice note must not make the field vanish
    /// under the dancer's hand.
    @State private var keepsEditor = false
    private var canAdd: Bool { note.hasText || note.audioPath != nil || note.videoPath != nil || note.imagePath != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        meta

                        if let audioPath = note.audioPath {
                            section(String(localized: "NAHRÁVKA"), systemImage: "waveform") {
                                VoiceNotePlayerView(fileName: audioPath)
                                    .padding(14)
                                    .homeCard()
                            }
                        }

                        if let videoPath = note.videoPath {
                            section("VIDEO", systemImage: "video.fill") {
                                LoopingVideoPlayer(videoPath: videoPath, rate: 1.0)
                                    .frame(height: 220)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(alignment: .bottomTrailing) {
                                        Button {
                                            Task { await FullScreenVideo.present(path: videoPath) }
                                        } label: {
                                            GlassCircleLabel(icon: "arrow.up.left.and.arrow.down.right", size: 32)
                                                .frame(width: 44, height: 44)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Na celú obrazovku")
                                        .padding(6)
                                    }
                            }
                        }

                        if let imagePath = note.imagePath, let image = MediaResolver.resolveImage(path: imagePath) {
                            section(String(localized: "FOTKA"), systemImage: "photo") {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity, maxHeight: 320)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .onTapGesture { FullScreenPhoto.present(path: imagePath) }
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityHint("Zväčší fotku")
                            }
                        }

                        if showsText || keepsEditor {
                            section("TEXT", systemImage: "text.alignleft") { editor }
                        }

                        actions
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
                .softTopEdge()
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Poznámka")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") {
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showFigurePicker) {
                FigurePickerSheet(note: note) { dismiss() }
            }
            .confirmationDialog("Zmazať poznámku?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Zmazať", role: .destructive) {
                    note.delete(in: modelContext)
                    try? modelContext.save()
                    dismiss()
                }
            } message: {
                if reflection != nil { Text(InstantNote.reflectionDeleteWarning) }
            }
            .onChange(of: isWriting) { _, writing in
                if writing { sweepTrigger += 1 }
            }
            .onChange(of: showsText, initial: true) { _, shows in if shows { keepsEditor = true } }
            .task { reflection = note.reflection(in: modelContext) }
            .onChange(of: note.text) { _, _ in reflection?.follow(note) }
            .onChange(of: note.danceName) { _, _ in reflection?.follow(note) }
        }
        .preferredColorScheme(.dark)
    }

    private var meta: some View {
        HStack(spacing: 10) {
            Image(systemName: note.kindIcon)
                .font(.footnote.weight(.bold))
                .foregroundColor(Color.gold400)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.08), in: Circle())
                .accessibilityHidden(true)
            Text(EncoreTime.longDayAndClock(note.createdAt))
                .font(.footnote.weight(.medium))
                .foregroundColor(Color.white.opacity(0.75))
            Spacer(minLength: 8)
            DanceMenuCapsule(selection: $note.danceName)
        }
    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            if note.text.isEmpty {
                Text("Napíš poznámku…")
                    .font(.callout)
                    .foregroundColor(Color.textPlaceholder)
                    .padding(.top, 8)
                    .padding(.leading, 5)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            TextEditor(text: $note.text)
                .focused($isWriting)
                .scrollContentBackground(.hidden)
                .font(.callout.weight(.medium))
                .foregroundColor(.white)
                .frame(minHeight: 160)
                .accessibilityLabel("Text poznámky")
        }
        .padding(12)
        .homeCard()
        .overlay { FieldEdgeSweep(trigger: sweepTrigger).padding(12) }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            if note.isImported {
                Label("Pridané k figúre", systemImage: "checkmark.seal.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Color.syncEmerald)
                    .frame(maxWidth: .infinity)
            }

            PrimarySheetButton(
                title: note.isImported ? String(localized: "Pridať k ďalšej figúre") : String(localized: "Pridať k figúre"),
                isLoading: false,
                isEnabled: canAdd
            ) {
                showFigurePicker = true
            }

            if !canAdd {
                Text("Najprv napíš text, ktorý chceš k figúre pridať.")
                    .font(.caption)
                    .foregroundColor(Color.textSecondary)
                    .transition(.opacity)
            }

            Button(role: .destructive) { confirmDelete = true } label: {
                Label("Zmazať poznámku", systemImage: "trash")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Color.latinRed)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.pressable)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: canAdd)
    }

    private func section<Content: View>(_ title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title, systemImage: systemImage)
            content()
        }
    }
}

// MARK: - A note that is also a reflection
extension InstantNote {
    /// The reflection of a training whose words this note carries into Denník (the debrief saves them as a note), or nil
    /// for a note of its own.
    func reflection(in context: ModelContext) -> TrainingLogEntry? {
        let noteId = id
        var descriptor = FetchDescriptor<TrainingLogEntry>(predicate: #Predicate { $0.noteId == noteId })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Said before a note that is also a reflection is deleted.
    static let reflectionDeleteWarning = String(localized: "Je to aj reflexia. ") + TrainingLogEntry.deleteWarning

    /// Deletes the note with what is only its own: its recording, photo and video, and the reflection whose words it carries.
    /// A reflection and its note are one text shown twice, so neither is left behind (`TrainingLogEntry.delete(in:)`
    /// does the same from the reflection's side). Every place that deletes a note comes here.
    @MainActor
    func delete(in context: ModelContext) {
        let video = videoPath
        if let reflection = reflection(in: context) { context.delete(reflection) }
        MediaStorageManager.removeFile(named: audioPath)
        MediaStorageManager.removeFile(named: imagePath)
        context.delete(self)
        // The video was never deleted with its note and stayed on the iPhone for good. It goes now, unless a figure (its
        // video, its notes) or something else also shows it.
        guard let video else { return }
        try? context.save()
        MediaStorageManager.removeVideoIfUnused(video, in: context)
    }
}

extension TrainingLogEntry {
    /// A reflection and its note in Denník are one text written twice. What changes in the note changes here too: the plan
    /// and the trends read this copy, and the next save of the reflection would put the old words and the old dance back
    /// into the note.
    func follow(_ note: InstantNote) {
        let words = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if reflectionNote != words { reflectionNote = words }
        if danceName != note.danceName { danceName = note.danceName }
    }
}

// MARK: - Add a note to a figure
/// Adds the note to a figure on a routine canvas: its text, voice note and video, each on its own line at the
/// end, as they are inside a figure (no date or label). Library figures hold only text, so they are offered
/// only for notes with text. The note stays in Denník and is only marked as imported, so it can be restored.
struct FigurePickerSheet: View {
    let note: InstantNote
    let onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var routines: [Routine]
    @Query(sort: \FigureLibraryItem.name) private var library: [FigureLibraryItem]
    @State private var search = ""

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

    /// A figure where its routine dances it: its number on the floor and the figures around it, so two of the same
    /// name can be told apart.
    private struct Spot: Identifiable {
        let node: CanvasNode
        let number: Int
        let neighbours: String
        var id: UUID { node.id }
    }

    private struct RoutineSpots: Identifiable {
        let routine: Routine
        let spots: [Spot]
        var id: UUID { routine.id }
    }

    /// The routines of the note's dance (all of them for a note without one), dance by dance, each with its figures in
    /// the order they are danced. The search finds a figure, a routine or a dance.
    private var matchingRoutines: [RoutineSpots] {
        routines
            .filter { note.danceName == nil || $0.danceName == note.danceName }
            .sorted { (DanceNames.rank($0.danceName), $0.name) < (DanceNames.rank($1.danceName), $1.name) }
            .compactMap { routine in
                let figures = routine.canvasNodes.sorted { $0.orderIndex < $1.orderIndex }
                let wholeRoutine = query.isEmpty
                    || [routine.name, DanceNames.display(routine.danceName)].contains { $0.lowercased().contains(query) }
                let spots: [Spot] = figures.indices.compactMap { index in
                    let node = figures[index]
                    guard wholeRoutine || node.figureName.lowercased().contains(query) else { return nil }
                    let before = index > 0 ? String(localized: "po: \(figures[index - 1].figureName)") : String(localized: "začiatok zostavy")
                    let after = index + 1 < figures.count ? " · " + String(localized: "pred: \(figures[index + 1].figureName)") : ""
                    return Spot(node: node, number: index + 1, neighbours: before + after)
                }
                return spots.isEmpty ? nil : RoutineSpots(routine: routine, spots: spots)
            }
    }

    private var matchingLibrary: [FigureLibraryItem] {
        library.filter { item in
            if let dance = note.danceName, item.danceName != dance { return false }
            return query.isEmpty || item.name.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        let groups = matchingRoutines
                        ForEach(groups) { group in
                            HomeSectionHeader(title: "\(DanceNames.display(group.routine.danceName)) · \(group.routine.name)".uppercased(),
                                              systemImage: "figure.dance")
                                .padding(.top, group.id == groups.first?.id ? 0 : 12)
                            ForEach(group.spots) { spot in
                                figureRow(title: spot.node.figureName, subtitle: spot.neighbours, number: spot.number) { add(to: spot.node) }
                            }
                        }
                        if note.hasText, !matchingLibrary.isEmpty {
                            HomeSectionHeader(title: String(localized: "KNIŽNICA FIGÚR"), systemImage: "books.vertical.fill")
                                .padding(.top, groups.isEmpty ? 0 : 12)
                            ForEach(matchingLibrary) { item in
                                figureRow(title: item.name, subtitle: item.danceName) { add(to: item) }
                            }
                        }
                        if groups.isEmpty && (!note.hasText || matchingLibrary.isEmpty) {
                            ContentUnavailableView.search(text: search)
                                .padding(.top, 40)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
                .softTopEdge()
            }
            .searchable(text: $search, prompt: "Hľadať figúru alebo zostavu")
            .navigationTitle("Vybrať figúru")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zrušiť") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func figureRow(title: String, subtitle: String, number: Int? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let number { FigureNumberDot(number: number) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundColor(Color.white.opacity(0.65))
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundColor(Color.gold400)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .homeCard()
        }
        .buttonStyle(.pressable(scale: 0.97))
        .accessibilityHint("Pridá poznámku k tejto figúre")
    }

    private var trimmedText: String { note.text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func finish() {
        note.importedAt = Date()
        try? modelContext.save()
        HapticFeedback.medium()
        dismiss()
        onDone()
    }

    private func add(to node: CanvasNode) {
        Task {
            var pieces: [AttributedString] = []
            if note.hasText { pieces.append(AttributedString(trimmedText)) }
            // The figure's own copy, so deleting the note in Denník keeps the recording in the figure.
            if let audio = note.audioPath, let copy = await MediaStorageManager.copyVoiceNote(audio) {
                pieces.append(NoteMedia.voice(VoiceNoteRef(fileName: copy, duration: note.audioDuration ?? 0)).piece)
            }
            if let video = note.videoPath {
                let portrait = await VideoStill.isPortrait(await MediaResolver.videoURL(path: video)) ?? false
                pieces.append(NoteMedia.video(VideoNoteRef(path: video, isPortrait: portrait)).piece)
            }
            if let photo = note.imagePath, let copy = await MediaStorageManager.copyPhoto(photo) {
                pieces.append(NoteMedia.photo(PhotoNoteRef(path: copy.name, isPortrait: copy.isPortrait)).piece)
            }
            guard !pieces.isEmpty else { return }
            let updated = RichNote.appending(pieces, to: node)
            node.notes = updated.plain
            node.notesRichData = updated.rich
            note.linkedFigureId = node.id
            note.linkedRoutineId = node.routine?.id
            if let routine = node.routine {
                routine.updatedAt = Date()
                SupabaseSyncManager.shared.syncRoutineOnBackground(routine)
            }
            finish()
        }
    }

    private func add(to item: FigureLibraryItem) {
        item.techniqueNotes = item.techniqueNotes.isEmpty ? trimmedText : item.techniqueNotes + "\n" + trimmedText
        note.linkedFigureId = item.id
        // Sent to the cloud like any change: without this the next download of the library wrote the old text back.
        FigureLibrarySync.push(item)
        finish()
    }
}
