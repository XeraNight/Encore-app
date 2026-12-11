import SwiftUI
import AVKit
import Speech
import SwiftData
import Combine
import OSLog


// MARK: - Figure screen
/// Full-screen page of one figure: the video on top (portrait or landscape frame, Porovnanie next to it)
/// and the notes on a dark glass card below. While writing, the formatting bar replaces everything
/// else at the bottom, and the top and bottom edges blur the content scrolling under them.
struct FigureDetailCard: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var node: CanvasNode

    var realtimeManager: CanvasRealtimeManager? = nil
    /// Set when the screen is shown over another one; nil = presented modally and closed with dismiss.
    var onClose: (() -> Void)? = nil
    var onWritingChange: ((Bool) -> Void)? = nil
    /// Removes the figure from the routine (the canvas offers "Vrátiť"); nil where that is not possible.
    var onDelete: (() -> Void)? = nil
    @Query private var dances: [Dance]
    @AppStorage("profileName") private var userName = "Tanečník"

    // Notes
    @State private var text = AttributedString()
    @State private var didLoadNotes = false
    @State private var saveTask: Task<Void, Never>? = nil
    @State private var sweepTrigger = 0
    @State private var isWriting = false
    @StateObject private var noteEditor = NoteEditorController()
    /// Voice notes the text had when the figure opened; one deleted from the text is removed on close.
    @State private var loadedVoiceFiles: Set<String> = []
    @State private var loadedPhotoFiles: Set<String> = []
    /// The empty notes' hint grows with the iPhone's text size, like the notes themselves.
    @ScaledMetric(relativeTo: .title2) private var placeholderTitleSize: CGFloat = 22
    @ScaledMetric(relativeTo: .body) private var placeholderTextSize = NoteStyle.defaultSize

    // Video
    @ObservedObject private var playback = FigureVideoPlayback.shared
    @State private var playerGeneration = 0
    @State private var videoUnavailable = false
    /// Width ÷ height of the playing video as filmed, nil until known.
    @State private var videoAspect: CGFloat? = nil
    @State private var showCamera = false
    @State private var showMediaPicker = false
    @State private var showDuelComparison = false
    /// Duel: my video and the model's side by side instead of one video.
    @State private var isDuel = false
    @State private var showModelPicker = false
    @State private var showJournal = false
    /// A piece of Denník being dragged to its place in the notes, and the spot it would go to now.
    @State private var placing: PendingPiece?
    @State private var placementTarget: Int?
    @State private var notesFrame: CGRect = .zero

    private struct PendingPiece: Equatable {
        let piece: PlacedPiece
        let noteId: UUID
    }
    @State private var showTimeline = false
    @State private var confirmDeleteVideo = false

    // Sharing with partner and coach
    @State private var shareStage: SharedVideoStore.Stage? = nil
    @State private var confirmShare = false
    @State private var confirmStopSharing = false
    @State private var confirmSaveToPhotos = false
    @State private var videoNotice: String? = nil
    @State private var videoError: String? = nil
    @State private var successCount = 0
    @State private var showEditFigure = false

    private var rotation: Int { ((node.videoRotation ?? 0) % 360 + 360) % 360 }

    /// Portrait frame when the picture is upright-tall after the user's rotation.
    private var isPortraitLayout: Bool {
        let natural = (videoAspect ?? 1) < 1
        return rotation % 180 == 0 ? natural : !natural
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                EllegancePageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        if isDuel {
                            FigureDuelSlots(
                                myPath: node.displayVideoPath,
                                modelPath: node.activeTargetVideoPath,
                                height: min((geo.size.width - 32) * 0.8, geo.size.height * 0.45),
                                onAddMine: { showMediaPicker = true },
                                onAddModel: { showModelPicker = true },
                                onCompare: { showDuelComparison = true }
                            )
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                        } else {
                            videoSection(width: geo.size.width - 32, screenHeight: geo.size.height)
                                .transition(.opacity.combined(with: .scale(scale: 0.97)))
                        }
                        HomeSectionHeader(title: String(localized: "POZNÁMKY"), systemImage: "note.text")
                            .padding(.horizontal, 4)
                            .padding(.top, 4)
                        notesSheet
                        if AppFeatures.coachTools {
                            coachNotesCard
                            GuestNotesOnFigure(nodeId: node.id)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                    .frame(minHeight: geo.size.height - 60, alignment: .top)
                    // Empty space around the page: tap it to put the keyboard away.
                    .background {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { isWriting = false }
                    }
                }
                .softTopEdge()
                .scrollDismissesKeyboard(.interactively)
            }
            .overlay {
                if let pending = placing {
                    PlacementOverlay(piece: pending.piece, controller: noteEditor, notesFrame: notesFrame,
                                     target: $placementTarget)
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: placing)
            .safeAreaBar(edge: .top) { header }
            .safeAreaBar(edge: .bottom) {
                if let pending = placing {
                    // Under the notes, not over them: the page scrolls all the way to their end above it.
                    PlacementBar(hint: pending.piece.hint, canPlace: placementTarget != nil, onCancel: cancelPlacement) {
                        if let index = placementTarget { place(pending, at: index) }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if isWriting {
                    NoteFormatBar(onFormat: { noteEditor.apply($0) }, isRecording: noteEditor.isRecording,
                                  onVoice: { noteEditor.toggleRecording() },
                                  onBullets: { noteEditor.toggleBullets() }) { isWriting = false }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: isWriting)
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: placing)
        }
        .preferredColorScheme(.dark)

        .onAppear {
            if !didLoadNotes {
                text = RichNote.attributed(for: node)
                loadedVoiceFiles = Set(RichNote.voiceNotes(in: text).map(\.fileName))
                loadedPhotoFiles = Set(RichNote.photos(in: text).map(\.path))
                didLoadNotes = true
            }
            noteEditor.onUseVideo = { path, asModel in useVideo(path, asModel: asModel) }
            setupPlayer(for: node.displayVideoPath)
        }
        .onDisappear {
            noteEditor.stopRecording()
            noteEditor.player.stop()
            noteEditor.video.stop()
            persistNotes()
            removeDeletedVoiceNotes()
            releaseRemovedJournalNotes()
            playerGeneration += 1
            // Closed while writing: isWriting never turns false here, so the canvas gets its tab bar back now.
            onWritingChange?(false)
            // With the sound on, the video plays on in the mini player above the tab bar.
            playback.cardDidClose(nodeId: node.id)
        }
        .onChange(of: text) { scheduleSave() }
        // "Z denníka" must not say "V figúre" about a note that was just deleted from the text.
        .onChange(of: showJournal) { if showJournal { releaseRemovedJournalNotes() } }
        .onChange(of: node.notes) {
            // Changed from elsewhere (partner, coach, inbox): show it unless the user is typing.
            guard didLoadNotes, !isWriting else { return }
            let fresh = RichNote.attributed(for: node)
            if fresh != text { text = fresh }
        }
        .onChange(of: isWriting) { _, writing in
            if writing { sweepTrigger += 1 } else { noteEditor.stopRecording(); persistNotes() }
            onWritingChange?(writing || placing != nil)
        }
        // Placing takes the whole screen like writing: the tab bar goes away.
        .onChange(of: placing) { onWritingChange?(isWriting || placing != nil) }
        .onChange(of: node.displayVideoPath) { _, newValue in
            setupPlayer(for: newValue)
        }
        .onChange(of: showCamera) { _, isShowing in
            if isShowing { stopPlayer() } else { setupPlayer(for: node.displayVideoPath) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            DanceCameraView(ghostVideoPath: node.activeTargetVideoPath, savesToPhotos: true, saveTitle: String(localized: "Uložiť k figúre")) { localPath in
                replaceVideo(with: localPath)
                showCamera = false
                routineDidChange()
                // A shared figure keeps being shared: partner and coach get the new take.
                if node.sharedVideoPath != nil { Task { await shareVideo() } }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showMediaPicker) {
            UniversalMediaPickerSheet(
                slotTitle: String(localized: "Video figúry"),
                currentPath: node.videoPath,
                onSelectMedia: { path in
                    replaceVideo(with: path)
                    routineDidChange()
                },
                onClearMedia: {}
            )
        }
        .sheet(isPresented: $showModelPicker) {
            UniversalMediaPickerSheet(
                slotTitle: String(localized: "Vzor figúry"),
                currentPath: node.activeTargetVideoPath,
                onSelectMedia: { path in
                    node.activeTargetVideoPath = path
                    routineDidChange()
                },
                onClearMedia: {}
            )
        }
        .sheet(isPresented: $showJournal) {
            JournalInsertSheet(onInsert: insertFromJournal, onUseVideo: useJournalVideo)
        }
        .onChange(of: isDuel) { _, duel in
            // One player at a time: the duel plays its own two.
            if duel { stopPlayer() } else { setupPlayer(for: node.displayVideoPath) }
        }
        .sheet(isPresented: $showDuelComparison) {
            DualVideoComparisonView(
                pathA: $node.videoPath,
                pathB: $node.activeTargetVideoPath,
                figureName: node.figureName,
                onSaveCorrection: addCorrection
            )
        }
        .confirmationDialog("Odstrániť video?", isPresented: $confirmDeleteVideo, titleVisibility: .visible) {
            Button("Odstrániť video", role: .destructive) { Task { await deleteVideo() } }
        } message: {
            Text(deleteVideoMessage)
        }
        .modifier(sharingDialogs)
        .sheet(isPresented: $showEditFigure) {
            FigureInRoutineSheet(node: node, barsPerMinute: barsPerMinute, onSave: {
                successCount += 1
                routineDidChange()
            }, onDelete: onDelete)
        }
    }

    private var barsPerMinute: Double? {
        node.routine.flatMap { dances.barsPerMinute(for: $0.danceName) }
    }

    /// "1, 2, 3 · 2 takty · 4 s" under the name, whatever of it is known.
    private var figureFacts: String? {
        var parts: [String] = []
        if !node.rhythm.isEmpty { parts.append(node.rhythm) }
        if let bars = node.bars {
            parts.append(RoutineTiming.barsText(bars))
            if let barsPerMinute { parts.append(RoutineTiming.text(RoutineTiming.seconds(bars: bars, barsPerMinute: barsPerMinute))) }
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    // MARK: - Sharing dialogs
    /// Kept apart from `body` so the compiler can type-check the long modifier chain.
    private var sharingDialogs: SharingDialogs { SharingDialogs(card: self) }

    fileprivate struct SharingDialogs: ViewModifier {
        let card: FigureDetailCard

        func body(content: Content) -> some View {
            card.applySharingDialogs(to: content)
        }
    }

    fileprivate func applySharingDialogs<V: View>(to content: V) -> some View {
        content
            .confirmationDialog("Zdieľať video s partnerom a trénerom?", isPresented: $confirmShare, titleVisibility: .visible) {
                Button("Zdieľať") { Task { await shareVideo() } }
            } message: {
                Text("Uvidia ho v tejto figúre ako zmenšenú kópiu (720p). Tvoj originál ostáva vo Fotkách. Zdieľané videá zaberajú tvoje miesto na videá, preto zruš zdieľanie, keď video už netreba.")
            }
            .confirmationDialog("Zrušiť zdieľanie?", isPresented: $confirmStopSharing, titleVisibility: .visible) {
                Button("Zrušiť zdieľanie", role: .destructive) { Task { await stopSharing() } }
            } message: {
                Text("Kópia sa zmaže zo servera aj z Encore u partnera a trénera. Tvoj originál vo Fotkách ostane. Kto si video uložil do svojich Fotiek, tomu ostane.")
            }
            .confirmationDialog("Uložiť video do tvojich Fotiek?", isPresented: $confirmSaveToPhotos, titleVisibility: .visible) {
                Button("Uložiť do Fotiek") { Task { await saveSharedCopyToPhotos() } }
            } message: {
                Text("Uložíš si vlastnú kópiu do albumu Encore. Ostane ti, aj keď partner zdieľanie zruší, a pozrieš si ju aj bez internetu.")
            }
            .alert("Video", isPresented: Binding(get: { videoError != nil }, set: { if !$0 { videoError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(videoError ?? "")
            }
            .task(id: videoNotice) {
                guard videoNotice != nil else { return }
                try? await Task.sleep(for: .seconds(3))
                withAnimation(.easeOut(duration: 0.25)) { videoNotice = nil }
            }
            .sensoryFeedback(.success, trigger: successCount)
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 10) {
            Button {
                persistNotes()
                if let onClose { onClose() } else { dismiss() }
            } label: {
                Text("Zavrieť")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .glassEffect(.regular, in: .capsule)
            }
            .buttonStyle(.pressable)

            // Name and rhythm can differ in this routine (a shortened variation, other counts).
            Button {
                showEditFigure = true
            } label: {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(node.figureName)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Image(systemName: "pencil")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.textSecondary)
                    }
                    if let figureFacts {
                        Text(figureFacts)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.gold300)
                            .lineLimit(1)
                            .contentTransition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable(scale: 0.97))
            .accessibilityHint("Upraviť názov, rytmus a takty figúry v tejto zostave")

            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    LiquidGlassCircleButton(icon: "book.pages", label: String(localized: "Denník")) { showJournal = true }

                    LiquidGlassCircleButton(icon: "person.line.dotted.person", label: isDuel ? String(localized: "Jedno video") : String(localized: "Duel: ja a vzor"),
                                            isActive: isDuel) {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85)) { isDuel.toggle() }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    // MARK: - Video
    @ViewBuilder
    private func videoSection(width: CGFloat, screenHeight: CGFloat) -> some View {
        let maxHeight = screenHeight * 0.72
        let defaultHeight = isPortraitLayout ? min(screenHeight * 0.55, width * 1.25) : width * 9 / 16
        // A fixed size; the whole screen is the system player (fullScreenButton).
        let height = min(max(defaultHeight, 150), maxHeight)
        // The frame hugs a playing video, so it has no bars at its sides.
        let shownAspect = playback.nodeId == node.id ? videoAspect.map { rotation % 180 == 0 ? $0 : 1 / $0 } : nil
        let boxWidth = shownAspect.map { min(width, height * $0) } ?? width

        VStack(spacing: 6) {
            ZStack {
                // Glass like the rest of the screen (§1A); a playing video fills the frame, so no black bars.
                Color.white.opacity(0.07)

                if let path = node.displayVideoPath {
                    if MediaResolver.isImagePath(path: path), let image = MediaResolver.resolveImage(path: path) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: rotation % 180 == 0 ? width : height, height: rotation % 180 == 0 ? height : width)
                            .rotationEffect(.degrees(Double(rotation)))
                    } else if playback.nodeId == node.id, let player = playback.player {
                        RotatableVideoView(player: player, rotation: rotation, size: CGSize(width: boxWidth, height: height))
                            .overlay(alignment: .bottomTrailing) { soundButton }
                            .overlay(alignment: .bottomLeading) { fullScreenButton(player) }
                    } else if videoUnavailable {
                        unavailableVideo(path: path)
                    } else {
                        ProgressView().tint(.white)
                    }
                } else {
                    emptyVideo
                }
            }
            .frame(width: boxWidth, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
            .overlay(alignment: .topTrailing) {
                if node.displayVideoPath != nil { videoMenu }
            }
            .overlay(alignment: .topLeading) { shareBadge }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: shareBadgeText)

            if node.videoPath != nil {
                timelineChip
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85), value: isPortraitLayout)
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85), value: rotation)
    }

    /// The video starts muted so music in the hall keeps playing. With the sound on it keeps playing
    /// after the card closes (mini player, Lock Screen, Dynamic Island).
    private var soundButton: some View {
        Button(action: playback.toggleSound) {
            Image(systemName: playback.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(playback.isMuted ? Color.white : Color.gold400)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 40, height: 40)
                .glassEffect(.regular.interactive(), in: .circle)
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.85))
        .padding(.trailing, 6)
        .padding(.bottom, 8)
        .sensoryFeedback(.selection, trigger: playback.isMuted)
        .accessibilityLabel(playback.isMuted ? "Zapnúť zvuk" : "Vypnúť zvuk")
    }

    /// The whole screen is the iPhone's own player, as in Fotky: its controls, scrubbing, close and swipe down.
    /// It shows the video as recorded ("Otočiť video" turns only the picture here).
    private func fullScreenButton(_ player: AVPlayer) -> some View {
        Button {
            FullScreenVideo.present(player)
        } label: {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(width: 40, height: 40)
                .glassEffect(.regular, in: .circle)
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.85))
        .padding(.leading, 6)
        .padding(.bottom, 8)
        .accessibilityLabel("Na celú obrazovku")
        .accessibilityIdentifier("figure.fullScreen")
    }

    /// The figure has a video, but it cannot be played here (deleted from Fotky, no access, offline).
    private func unavailableVideo(path: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "video.slash.fill")
                .font(.title2)
                .foregroundStyle(Color.gold400)
            Text(unavailableMessage(for: path))
                .font(.footnote)
                .foregroundStyle(Color.white.opacity(0.75))
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .accessibilityElement(children: .combine)
    }

    private func unavailableMessage(for path: String) -> String {
        if PhotoLibraryVideoStore.isReference(path) {
            return PhotoLibraryVideoStore.hasAccess
                ? String(localized: "Video bolo zmazané z Fotiek. Pridaj ho znova.")
                : String(localized: "Povoľ Encore prístup k Fotkám v Nastaveniach iPhonu.")
        }
        return node.videoPath == nil
            ? String(localized: "Zdieľané video sa nepodarilo načítať. Skontroluj pripojenie.")
            : String(localized: "Video sa nenašlo. Pridaj ho znova.")
    }

    private var emptyVideo: some View {
        VStack(spacing: 12) {
            Image(systemName: "video.badge.plus")
                .font(.title)
                .foregroundStyle(Color.gold400)
            Text("Pridaj video figúry")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            HStack(spacing: 10) {
                Button { showCamera = true } label: {
                    Label("Natočiť", systemImage: "record.circle")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Color.obsidian900)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(Color.gold400, in: Capsule())
                }
                Button { showMediaPicker = true } label: {
                    Label("Z Fotiek", systemImage: "photo.on.rectangle")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }
            }
            .buttonStyle(.pressable)
        }
    }

    private var videoMenu: some View {
        Menu {
            Button {
                node.videoRotation = (rotation + 90) % 360
                try? node.modelContext?.save()
            } label: { Label("Otočiť video", systemImage: "rotate.right") }
            if node.videoPath != nil {
                Button { showCamera = true } label: { Label("Natočiť znova", systemImage: "arrow.triangle.2.circlepath") }
                if node.sharedVideoPath == nil {
                    if AppFeatures.sharedVideos {
                        Button { confirmShare = true } label: { Label("Zdieľať s partnerom a trénerom", systemImage: "person.2.fill") }
                    }
                } else {
                    Button { confirmStopSharing = true } label: { Label("Zrušiť zdieľanie", systemImage: "person.2.slash") }
                }
                Button(role: .destructive) { confirmDeleteVideo = true } label: { Label("Odstrániť video", systemImage: "trash") }
            } else if node.sharedVideoPath != nil {
                Button { confirmSaveToPhotos = true } label: { Label("Uložiť do mojich Fotiek", systemImage: "square.and.arrow.down") }
            }
        } label: {
            GlassCircleLabel(icon: "ellipsis", size: 36)
        }
        .disabled(shareStage != nil)
        .accessibilityLabel("Možnosti videa")
        .padding(10)
    }

    /// String(localized: "Zdieľané"), the progress of a running share, or a short confirmation.
    @ViewBuilder
    private var shareBadge: some View {
        if let text = shareBadgeText {
            HStack(spacing: 6) {
                if shareStage != nil {
                    ProgressView().controlSize(.mini).tint(.white)
                } else {
                    Image(systemName: node.videoPath == nil ? "person.2.fill" : "checkmark.circle.fill")
                        .foregroundStyle(Color.gold400)
                }
                Text(text)
                    .contentTransition(.opacity)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .glassEffect(.regular, in: .capsule)
            .padding(10)
            .transition(.scale(scale: 0.85).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        }
    }

    private var shareBadgeText: String? {
        switch shareStage {
        case .compressing: return String(localized: "Pripravujem video…")
        case .uploading: return String(localized: "Nahrávam…")
        case nil: break
        }
        if let videoNotice { return videoNotice }
        guard node.sharedVideoPath != nil else { return nil }
        return node.videoPath == nil ? String(localized: "Zdieľané s tebou") : String(localized: "Zdieľané")
    }

    private var deleteVideoMessage: String {
        var parts = [node.videoPath.map(PhotoLibraryVideoStore.isReference) == true
            ? String(localized: "Video sa odstráni z figúry. Vo Fotkách ti ostane.")
            : String(localized: "Video sa zmaže z tejto figúry aj z telefónu.")]
        if node.sharedVideoPath != nil { parts.append(String(localized: "Zruší sa aj zdieľanie s partnerom a trénerom.")) }
        return parts.joined(separator: " ")
    }

    /// Drag to make the video taller or shorter; the notes follow.
    /// Every take of this figure by date.
    private var timelineChip: some View {
        let takes = node.timelineTakeCount
        return Button {
            showTimeline = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                Text(takes > 1 ? String(localized: "Časová os · \(takes) záberov") : String(localized: "Časová os figúry"))
            }
            .font(.footnote.weight(.semibold))
            .foregroundColor(Color.gold300)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(Color.white.opacity(0.07), in: Capsule())
            .frame(minHeight: 44)
        }
        .buttonStyle(.pressable)
        .sheet(isPresented: $showTimeline) { FigureTimelineView(node: node, onSaveCorrection: addCorrection) }
    }

    /// A new video: the old take stays in the figure's timeline and the new one joins it.
    private func replaceVideo(with path: String) {
        if let old = node.videoPath, old != path { node.recordTake(old, in: modelContext) }
        node.videoPath = path
        node.recordTake(path, in: modelContext)
    }

    // MARK: - Notes
    /// The notes like a notebook page: text with voice notes right where they were recorded.
    private var notesSheet: some View {
        ZStack(alignment: .topLeading) {
            FigureNotesEditor(text: $text, isEditing: $isWriting, controller: noteEditor)

            if text.characters.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hlavné slovo")
                        .font(.system(size: placeholderTitleSize, weight: .bold))
                    Text("Tu si píš poznámky k figúre…")
                        .font(.system(size: placeholderTextSize))
                }
                .foregroundStyle(Color.textPlaceholder)
                .padding(.horizontal, 5)
                .padding(.vertical, 8)
                .allowsHitTesting(false)
            }

        }
        .overlay(alignment: .bottomLeading) {
            if let error = noteEditor.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(Color.latinRed)
                    .padding(.horizontal, 5)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
        .padding(.horizontal, 4)
        .overlay { FieldEdgeSweep(trigger: sweepTrigger) }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { notesFrame = $0 }
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture { isWriting = true }
    }

    /// Remark from the coach: read-only here, written from the coach's own screen.
    @ViewBuilder
    private var coachNotesCard: some View {
        if let remark = node.coachNotes, !remark.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "person.badge.shield.checkmark.fill")
                    Text("Od trénera")
                    Spacer(minLength: 8)
                    if let author = node.coachNotesAuthor, !author.isEmpty {
                        Text(author).lineLimit(1)
                    }
                    if let date = node.coachNotesAt {
                        Text(date.formatted(.dateTime.day().month(.abbreviated)))
                    }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.gold400)

                Text(remark)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Saving
    private func scheduleSave() {
        guard didLoadNotes else { return }
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            persistNotes()
        }
    }

    // MARK: - From Denník
    /// Each kind on its own, dragged to its place first: the text, the voice note (the figure's own copy, so
    /// deleting it in Denník keeps it here) or the video (not copied: Denník keeps it, the text points to it).
    private func insertFromJournal(_ note: InstantNote, _ part: JournalPart) {
        Task {
            let piece: PlacedPiece
            switch part {
            case .text:
                piece = .text(note.text.trimmingCharacters(in: .whitespacesAndNewlines))
            case .voice:
                guard let audio = note.audioPath, let copy = await MediaStorageManager.copyVoiceNote(audio) else { return }
                piece = .voice(VoiceNoteRef(fileName: copy, duration: note.audioDuration ?? 0))
            case .video:
                guard let video = note.videoPath else { return }
                let portrait = await VideoStill.isPortrait(await MediaResolver.videoURL(path: video)) ?? false
                piece = .video(VideoNoteRef(path: video, isPortrait: portrait))
            case .photo:
                guard let photo = note.imagePath, let copy = await MediaStorageManager.copyPhoto(photo) else { return }
                piece = .photo(PhotoNoteRef(path: copy.name, isPortrait: copy.isPortrait))
            }
            // After the sheet has gone, so the notes are visible.
            try? await Task.sleep(for: .milliseconds(350))
            placing = PendingPiece(piece: piece, noteId: note.id)
        }
    }

    private func place(_ pending: PendingPiece, at index: Int) {
        switch pending.piece {
        case .text(let text): noteEditor.insertText(text, at: index)
        case .voice(let ref): noteEditor.insertVoice(ref, at: index)
        case .video(let ref): noteEditor.insertVideo(ref, at: index)
        case .photo(let ref): noteEditor.insertPhoto(ref, at: index)
        }
        markInFigure(pending.noteId)
        placing = nil
        placementTarget = nil
        successCount += 1
    }

    /// A voice copy was made for this figure; not placed, it goes again.
    private func cancelPlacement() {
        if case .voice(let ref) = placing?.piece { MediaStorageManager.removeFile(named: ref.fileName) }
        if case .photo(let ref) = placing?.piece { MediaStorageManager.removeFile(named: ref.path) }
        placing = nil
        placementTarget = nil
    }

    private func useJournalVideo(_ note: InstantNote, asModel: Bool) {
        guard let video = note.videoPath else { return }
        useVideo(video, asModel: asModel)
        markInFigure(note.id)
    }

    /// A video (from Denník or from the notes) becomes my video or the model (then the duel shows both).
    private func useVideo(_ path: String, asModel: Bool) {
        if asModel {
            node.activeTargetVideoPath = path
            if !isDuel { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { isDuel = true } }
        } else {
            replaceVideo(with: path)
        }
        routineDidChange()
    }

    /// Denník shows the note as already in a figure.
    private func markInFigure(_ noteId: UUID) {
        let descriptor = FetchDescriptor<InstantNote>(predicate: #Predicate { $0.id == noteId })
        guard let note = try? modelContext.fetch(descriptor).first else { return }
        note.importedAt = Date()
        note.linkedFigureId = node.id
        note.linkedRoutineId = node.routine?.id
        try? modelContext.save()
    }

    private func releaseRemovedJournalNotes() {
        guard didLoadNotes else { return }
        let videos = [node.videoPath, node.activeTargetVideoPath].compactMap { $0 } + node.mediaVault.map(\.filePath)
        InstantNote.releaseRemoved(fromFigure: node.id, notes: text, videos: videos, in: modelContext)
    }

    /// Recordings deleted from the text leave the phone when the figure closes (undo works until then).
    private func removeDeletedVoiceNotes() {
        let kept = Set(RichNote.voiceNotes(in: text).map(\.fileName))
        for file in loadedVoiceFiles.union(noteEditor.recordedFiles).subtracting(kept) {
            MediaStorageManager.removeFile(named: file)
        }
        // A photo placed and then taken out of the text leaves the phone too; its own copy is all there is.
        let keptPhotos = Set(RichNote.photos(in: text).map(\.path))
        for file in loadedPhotoFiles.union(noteEditor.placedPhotoFiles).subtracting(keptPhotos) {
            MediaStorageManager.removeFile(named: file)
        }
    }

    /// Saves the notes if they really changed. Opening the screen never saves anything.
    /// Formatting changes stay on this phone; only a change of the plain text is synced.
    private func persistNotes() {
        saveTask?.cancel()
        saveTask = nil
        guard didLoadNotes else { return }
        guard RichNote.attributed(for: node) != text else { return }

        let plain = RichNote.plain(text)
        let plainChanged = plain != node.notes
        let hasFormatting = text != AttributedString(plain)
        node.notes = plain
        node.notesRichData = hasFormatting ? RichNote.encode(text) : nil
        try? modelContext.save()

        guard plainChanged else { return }
        realtimeManager?.broadcastNodeUpdated(node: node, senderName: userName)
        if let routine = node.routine {
            routine.updatedAt = Date()
            routine.lastModifiedBy = userName
            try? routine.modelContext?.save()
            SupabaseSyncManager.shared.syncRoutineOnBackground(routine)
        }
    }

    /// A shared copy is withdrawn first; if that fails nothing is deleted, so the user can retry.
    private func deleteVideo() async {
        guard let videoPath = node.videoPath else { return }
        if let shared = node.sharedVideoPath {
            do {
                try await SharedVideoStore.stopSharing(shared)
            } catch {
                videoError = error.localizedDescription
                return
            }
            node.replaceSharedVideoPath(nil)
        }
        stopPlayer()
        // A file only this figure used is gone now, so its take leaves the timeline too; a Fotky take or a
        // video Denník still has stays.
        if MediaStorageManager.removeVideoIfUnused(videoPath, in: modelContext, ignoring: node.id) {
            node.mediaVault.filter { $0.filePath == videoPath }.forEach(modelContext.delete)
        }
        node.videoPath = nil
        routineDidChange()
    }

    // MARK: - Sharing
    private func shareVideo() async {
        guard let original = node.videoPath, shareStage == nil else { return }
        withAnimation { shareStage = .compressing }
        defer { withAnimation { shareStage = nil } }

        // The server checks that the figure is in your routine, so a brand new figure goes up first.
        if let routine = node.routine { await SupabaseSyncManager.shared.syncRoutineNow(routine) }
        do {
            let result = try await SharedVideoStore.share(originalPath: original, nodeId: node.id) { stage in
                withAnimation { shareStage = stage }
            }
            node.replaceSharedVideoPath(result.videoPath)
            routineDidChange()
            videoNotice = String(localized: "Zdieľané · \(result.usage.text)")
            successCount += 1
        } catch {
            videoError = error.localizedDescription
        }
    }

    private func stopSharing() async {
        guard let shared = node.sharedVideoPath else { return }
        do {
            try await SharedVideoStore.stopSharing(shared)
            node.replaceSharedVideoPath(nil)
            routineDidChange()
            videoNotice = String(localized: "Zdieľanie zrušené")
            successCount += 1
        } catch {
            videoError = error.localizedDescription
        }
    }

    /// The viewer keeps an own copy in Fotky; the shared copy itself stays as it is.
    private func saveSharedCopyToPhotos() async {
        guard let shared = node.sharedVideoPath else { return }
        guard await PhotoLibraryVideoStore.requestAccess() else {
            videoError = String(localized: "Povoľ Encore prístup k Fotkám v Nastaveniach iPhonu.")
            return
        }
        guard let cached = await SharedVideoStore.localURL(for: shared) else {
            videoError = String(localized: "Video sa nepodarilo stiahnuť. Skontroluj pripojenie.")
            return
        }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).mp4")
        do {
            try FileManager.default.copyItem(at: cached, to: copy)
            _ = try await PhotoLibraryVideoStore.save(videoAt: copy)
            videoNotice = String(localized: "Uložené do Fotiek")
            successCount += 1
        } catch {
            try? FileManager.default.removeItem(at: copy)
            videoError = String(localized: "Video sa nepodarilo uložiť do Fotiek.")
        }
    }

    /// Saves, syncs the routine and updates the partner's open canvas.
    /// A correction from the comparison becomes one more line in the notes, synced like any edit.
    private func addCorrection(_ correction: FigureCorrection) {
        persistNotes()   // keep anything typed but not saved yet
        let updated = RichNote.appending(correction.noteLine, to: node)
        node.notes = updated.plain
        node.notesRichData = updated.rich
        routineDidChange()
    }

    private func routineDidChange() {
        try? node.modelContext?.save()
        if let routine = node.routine {
            routine.updatedAt = Date()
            routine.lastModifiedBy = userName
            try? routine.modelContext?.save()
            SupabaseSyncManager.shared.syncRoutineOnBackground(routine)
        }
        realtimeManager?.broadcastNodeUpdated(node: node, senderName: userName)
    }

    // MARK: - Player
    /// Reopening the figure whose video plays in the mini player takes it back into the card, sound and position kept.
    private func setupPlayer(for path: String?) {
        playerGeneration += 1
        videoUnavailable = false
        playback.cardDidOpen(nodeId: node.id)
        guard let path, !MediaResolver.isImagePath(path: path) else {
            stopPlayer()
            return
        }

        // A video in Fotky is looked up asynchronously. Only the newest request may start a player:
        // closing the card or opening the camera meanwhile bumps the generation.
        let generation = playerGeneration
        Task { @MainActor in
            let url = await MediaResolver.videoURL(path: path)
            guard generation == playerGeneration else { return }
            if let url { startPlayer(url) } else { videoUnavailable = true }
        }
    }

    private func startPlayer(_ url: URL) {
        playback.show(url: url, nodeId: node.id, title: node.figureName, subtitle: node.routine?.name ?? "Encore")
        Task { @MainActor in
            videoAspect = await VideoStill.aspectRatio(url)
        }
    }

    private func stopPlayer() {
        playerGeneration += 1
        playback.stop(nodeId: node.id)
    }

}

// MARK: - A Denník note in a figure
extension InstantNote {
    /// A note of which nothing is left in the figure it was added to (a routine's or the library's) goes back among
    /// the new ones in Denník, without its badge.
    static func releaseRemoved(fromFigure figureId: UUID, notes: AttributedString, videos: [String], in context: ModelContext) {
        let descriptor = FetchDescriptor<InstantNote>(predicate: #Predicate { $0.linkedFigureId == figureId })
        let removed = ((try? context.fetch(descriptor)) ?? []).filter { !$0.isStill(in: notes, videos: videos) }
        guard !removed.isEmpty else { return }
        removed.forEach { $0.backToNew() }
        try? context.save()
    }

    /// Whether a figure still holds something of this note: more than half of its words (the dancer may reword it
    /// there), a voice note of the same length (the figure keeps its own copy under another name), its video, or a
    /// photo (a copy too).
    func isStill(in figureNotes: AttributedString, videos: [String]) -> Bool {
        let mine = Self.words(text)
        if !mine.isEmpty, mine.intersection(Self.words(RichNote.plain(figureNotes))).count * 2 > mine.count { return true }
        if audioPath != nil, RichNote.voiceNotes(in: figureNotes).contains(where: { abs($0.duration - (audioDuration ?? 0)) < 0.1 }) {
            return true
        }
        if let videoPath, videos.contains(videoPath) || figureNotes.runs.contains(where: { $0.videoNote?.path == videoPath }) {
            return true
        }
        return imagePath != nil && !RichNote.photos(in: figureNotes).isEmpty
    }

    private static func words(_ text: String) -> Set<String> {
        Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init))
    }
}

// MARK: - Looping Player view helpers
class LoopingPlayerUIView: UIView {
    private let playerLayer = AVPlayerLayer()
    private var playerLooper: AVPlayerLooper?
    private var queuePlayer: AVQueuePlayer?
    private var rate: Float
    private var isPaused = false

    init(url: URL, rate: Float) {
        self.rate = rate
        super.init(frame: .zero)

        let playerItem = AVPlayerItem(asset: AVURLAsset(url: url))
        let player = AVQueuePlayer(playerItem: playerItem)
        player.actionAtItemEnd = .none
        self.queuePlayer = player

        playerLooper = AVPlayerLooper(player: player, templateItem: playerItem)
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)

        // Audio session through the coordinator, so it never collides with the camera.
        Task { [weak self] in
            try? await AudioSessionCoordinator.shared.activate(.player)
            guard let self, !self.isPaused else { return }
            player.play()
            player.rate = self.rate
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    func setRate(_ newRate: Float) {
        rate = newRate
        if !isPaused { queuePlayer?.rate = newRate }
    }

    func setPaused(_ paused: Bool) {
        guard paused != isPaused else { return }
        isPaused = paused
        if paused {
            queuePlayer?.pause()
        } else {
            queuePlayer?.play()
            queuePlayer?.rate = rate
        }
    }

    func stop() {
        queuePlayer?.pause()
        playerLooper?.disableLooping()
        playerLooper = nil
        queuePlayer = nil
        Task {
            await AudioSessionCoordinator.shared.deactivate(.player)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// A clip that plays in a loop. Tap the video (or the small button) to pause and resume.
/// Looping preview for any stored video path (app file, Supabase or Fotky). It looks the video up itself,
/// so callers never have to know where the video lives.
struct LoopingVideoPlayer: View {
    let videoPath: String
    let rate: Float

    private enum Source: Equatable { case loading, ready(URL), missing }

    @State private var source: Source = .loading

    var body: some View {
        ZStack {
            switch source {
            case .loading:
                Color.obsidian800
                ProgressView().tint(Color.gold400)
            case .ready(let url):
                LoopingPlayback(videoURL: url, rate: rate)
                    .transition(.opacity)
            case .missing:
                Color.obsidian800
                VStack(spacing: 6) {
                    Image(systemName: "video.slash.fill")
                        .font(.title3)
                        .foregroundColor(Color.gold400)
                    Text(missingMessage)
                        .font(.caption)
                        .foregroundColor(Color.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(12)
            }
        }
        .animation(.easeOut(duration: 0.2), value: source)
        .task(id: videoPath) {
            source = .loading
            source = await MediaResolver.videoURL(path: videoPath).map(Source.ready) ?? .missing
        }
    }

    private var missingMessage: String {
        guard PhotoLibraryVideoStore.isReference(videoPath) else { return String(localized: "Video sa nenašlo.") }
        return PhotoLibraryVideoStore.hasAccess
            ? String(localized: "Video bolo zmazané z Fotiek.")
            : String(localized: "Povoľ Encore prístup k Fotkám v Nastaveniach iPhonu.")
    }
}

/// A clip playing on a loop; a tap or the corner button pauses it.
struct LoopingPlayback: View {
    let videoURL: URL
    let rate: Float

    @State private var isPaused = false

    var body: some View {
        LoopingPlayerLayerView(videoURL: videoURL, rate: rate, isPaused: isPaused)
            .contentShape(Rectangle())
            .onTapGesture { isPaused.toggle() }
            .overlay {
                if isPaused {
                    Image(systemName: "play.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .glassEffect(.regular, in: .circle)
                        .allowsHitTesting(false)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .overlay(alignment: .bottomLeading) {
                LiquidGlassCircleButton(
                    icon: isPaused ? "play.fill" : "pause.fill",
                    label: isPaused ? String(localized: "Prehrať video") : String(localized: "Pozastaviť video"),
                    size: 36
                ) { isPaused.toggle() }
                .padding(10)
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isPaused)
            .sensoryFeedback(.selection, trigger: isPaused)
    }
}

private struct LoopingPlayerLayerView: UIViewRepresentable {
    let videoURL: URL
    let rate: Float
    let isPaused: Bool

    func makeUIView(context: Context) -> LoopingPlayerUIView {
        LoopingPlayerUIView(url: videoURL, rate: rate)
    }

    func updateUIView(_ uiView: LoopingPlayerUIView, context: Context) {
        uiView.setRate(rate)
        uiView.setPaused(isPaused)
    }

    static func dismantleUIView(_ uiView: LoopingPlayerUIView, context: Context) {
        uiView.stop()
    }
}

// MARK: - Speech Recognition Manager
@MainActor
class SpeechRecognizerHelper: ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var audioLevel: CGFloat = 0.0
    /// Slovak message when dictation cannot start (permission denied, no recogniser, engine failure).
    @Published var errorMessage: String?
    
    private var audioEngine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer: SFSpeechRecognizer?
    
    init() {
        // Dictation follows the device language; Slovak when that language has no recognizer.
        self.recognizer = SFSpeechRecognizer() ?? SFSpeechRecognizer(locale: Locale(identifier: "sk-SK"))
    }
    
    func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        Task {
            if #available(iOS 17.0, *) {
                _ = await AVAudioApplication.requestRecordPermission()
            } else {
                AVAudioSession.sharedInstance().requestRecordPermission { _ in }
            }
        }
    }
    
    func startTranscribing() {
        errorMessage = nil
        Task {
            guard await ensurePermissions() else { return }
            beginTranscribing()
        }
    }

    /// Asks for both permissions the first time and explains clearly when one was refused.
    private func ensurePermissions() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speechStatus == .authorized else {
            errorMessage = String(localized: "Povoľ rozpoznávanie reči v Nastaveniach iPhonu (Encore → Rozpoznávanie reči).")
            return false
        }
        let micGranted = await AVAudioApplication.requestRecordPermission()
        guard micGranted else {
            errorMessage = String(localized: "Povoľ mikrofón v Nastaveniach iPhonu (Encore → Mikrofón).")
            return false
        }
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = String(localized: "Rozpoznávanie reči teraz nie je dostupné. Skontroluj pripojenie na internet.")
            return false
        }
        return true
    }

    private func beginTranscribing() {
        guard let recognizer = recognizer, recognizer.isAvailable else { return }

        // ✅ Audio session cez koordinátora — aktivujeme .speech PRED štartom audioEngine.
        // Koordinátor nastaví .record/.measurement a bezpečne odovzdá session od .player.
        Task {
            do {
                try await AudioSessionCoordinator.shared.activate(.speech)
            } catch {
                Logger.audio.error("Speech audio session activation failed: \(error.localizedDescription, privacy: .public)")
                return
            }

            audioEngine = AVAudioEngine()
            request = SFSpeechAudioBufferRecognitionRequest()

            guard let audioEngine = audioEngine, let request = request else { return }
            request.shouldReportPartialResults = true
            request.taskHint = .dictation
            request.addsPunctuation = true
            request.contextualStrings = [
                "Waltz", "Valčík", "Tango", "Slowfox", "Quickstep", "Samba", "Cha-Cha", "Čača", "Rumba", "Paso Doble", "Jive",
                "Chassé", "Rondé", "Fleckerl", "Contra Check", "Whisk", "Feather Step", "Hover Corte", "Telemark", "Impetus",
                "Natural Spin Turn", "Reverse Pivot", "Botafogo", "Volta", "Samba Rolls", "New York", "Spot Turn", "Alemana",
                "Rumba Walks", "Sliding Doors", "Opening Out", "Promenade", "Appell", "Huit", "Chasse Cape", "Link", "Whip",
                "Fallaway", "Toe Heel", "MPM", "BPM", "Sway", "Rise & Fall", "CBMP", "CBM", "Pohyb", "Držanie", "Rám", "Nášľap",
                "Chodidlo", "Rotácia", "Panva", "Partnerka", "Partner", "Tréner", "Rytmus", "Akcent", "Zdvih", "Klesanie"
            ]

            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            // No microphone (a call in progress, no input) gives a format of 0 Hz, and tapping it raises an exception that
            // cannot be caught and stops the app.
            guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
                errorMessage = String(localized: "Mikrofón teraz nie je dostupný. Skús to znova.")
                self.audioEngine = nil
                self.request = nil
                await AudioSessionCoordinator.shared.deactivate(.speech)
                return
            }

            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                request.append(buffer)
                
                // Native Apple AVFoundation Audio Metering (RMS / Decibel Calculation)
                guard let channelData = buffer.floatChannelData?[0] else { return }
                let frames = Int(buffer.frameLength)
                guard frames > 0 else { return }
                
                var sum: Float = 0
                for i in 0..<frames {
                    let sample = channelData[i]
                    sum += sample * sample
                }
                let rms = sqrt(sum / Float(frames))
                let avgPower = 20 * log10(max(rms, 0.0001))
                let normalized = CGFloat(max(0.0, min(1.0, (avgPower + 45) / 45)))
                
                Task { @MainActor in
                    self?.audioLevel = normalized
                }
            }

            audioEngine.prepare()
            do {
                try audioEngine.start()
            } catch {
                errorMessage = String(localized: "Mikrofón sa nepodarilo spustiť. Skús to znova.")
                inputNode.removeTap(onBus: 0)
                self.audioEngine = nil
                self.request = nil
                await AudioSessionCoordinator.shared.deactivate(.speech)
                return
            }

            isRecording = true
            transcript = ""
            audioLevel = 0.0

            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self = self else { return }

                let text = result?.bestTranscription.formattedString ?? ""
                let isDone = error != nil || result?.isFinal == true

                DispatchQueue.main.async {
                    // A cancelled task reports an empty result: never wipe what was already heard.
                    if !text.isEmpty { self.transcript = text }
                    if isDone {
                        self.stopTranscribing()
                    }
                }
            }
        }
    }
    
    /// Stops transcribing and returns the best transcript captured so far.
    /// We capture transcript BEFORE cancelling the task to avoid race condition
    /// where async main-queue callback would arrive after task is nil.
    @discardableResult
    func stopTranscribing() -> String {
        let capturedTranscript = transcript
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()

        audioEngine = nil
        request = nil
        task = nil
        isRecording = false
        audioLevel = 0.0

        Task {
            await AudioSessionCoordinator.shared.deactivate(.speech)
        }

        return capturedTranscript
    }
}

/// Notes captured on Home that are not in any figure yet; one tap copies the text or uses the video.
/// Deleting notes belongs to the Notes screen, not here.
struct InstantNotesInboxSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(filter: #Predicate<InstantNote> { $0.importedAt == nil },
           sort: \InstantNote.createdAt, order: .reverse) private var instantNotes: [InstantNote]

    let onImportText: (String) -> Void
    let onImportVideo: (String) -> Void

    @State private var isExpanded = false
    @State private var importCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "tray.and.arrow.down.fill")
                        .foregroundColor(Color.gold400)
                    Text("Vložiť z Poznámok")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Text("\(instantNotes.count)")
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .foregroundColor(Color.obsidian900)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.gold400, in: Capsule())
                        .contentTransition(.numericText())
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundColor(Color.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(14)
                .homeCard(cornerRadius: 16)
            }
            .buttonStyle(.pressable)
            .accessibilityHint(isExpanded ? "Skryť poznámky" : "Ukázať poznámky z Domova")

            if isExpanded {
                if instantNotes.isEmpty {
                    Text("Všetky poznámky z Domova sú už pri figúrach.")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.65))
                        .padding(.horizontal, 4)
                        .transition(.opacity)
                } else {
                    ForEach(instantNotes) { note in
                        noteCard(note)
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: importCount)
    }

    private func noteCard(_ note: InstantNote) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(EncoreTime.dayAndClock(note.createdAt))
                .font(.caption)
                .foregroundColor(Color.textSecondary)

            if !note.text.isEmpty {
                Text(note.text)
                    .font(.callout)
                    .foregroundColor(.white)
                    .lineLimit(4)
            }
            if note.videoPath != nil {
                Label("Video", systemImage: "video.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Color.gold400)
            }

            HStack(spacing: 8) {
                if !note.text.isEmpty {
                    chip(String(localized: "Vložiť text"), icon: "text.quote") {
                        onImportText(note.text)
                        markImported(note)
                    }
                }
                if let videoPath = note.videoPath {
                    chip(String(localized: "Použiť video"), icon: "video.badge.plus") {
                        onImportVideo(videoPath)
                        markImported(note)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .homeCard(cornerRadius: 16)
    }

    private func chip(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.footnote.weight(.bold))
                .foregroundColor(Color.obsidian900)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(Color.gold400, in: Capsule())
        }
        .buttonStyle(.pressable)
    }

    /// The note stays (it can be found under Poznámky); it only leaves this list.
    private func markImported(_ note: InstantNote) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
            note.importedAt = Date()
        }
        try? modelContext.save()
        importCount += 1
    }
}
