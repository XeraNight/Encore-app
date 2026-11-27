import SwiftUI
import Supabase
import OSLog

// MARK: - Owner Admin Console
/// The newest accounts at once, a search for the rest; gift a plan, ban or unban an account or delete it, see one
/// account's support card (OwnerUserDetailsView), the overview and the record of owner actions. Only the owner sees it (server `is_app_owner()`),
/// and every action is checked again on the server (RLS and owner functions), so the screen grants nothing
/// by itself. Moderation tool for App Review 1.2; described in the review notes (2.5.19).
struct OwnerAdminConsoleView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @ObservedObject private var authManager = AuthManager.shared

    enum Mode: Hashable { case search, email }
    @State private var copiedEmail: String?

    @State private var mode: Mode = .search
    @State private var directEmail = ""
    @State private var searchQuery = ""
    @State private var isSearching = false
    @State private var hasSearched = false
    @State private var searchFailed = false
    /// The newest accounts until something is typed, then the accounts found.
    @State private var searchResults: [AdminUserSearchItem] = []
    @State private var listsNewest = true
    @State private var selectedUserId: UUID?

    @State private var grantTier: SubscriptionTier = .premium
    @State private var grantDurationMonths = 0   // 0 = navždy
    @State private var grantNote = "Darované od majiteľa"
    @State private var isActionInProgress = false
    @State private var statusMessage: String?
    @State private var successCount = 0

    @State private var banReasonText = "Porušenie pravidiel komunity"
    @State private var userToBan: AdminUserSearchItem?
    @State private var userToDelete: AdminUserSearchItem?
    @State private var overview: OwnerOverview?
    /// The latest owner actions, newest first; the first few show until the owner opens all.
    @State private var record: [OwnerAction] = []
    @State private var showsWholeRecord = false

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        ownerHeader
                        if let overview { overviewSection(overview) }
                        PlannerChoice(options: [(Mode.search, "Hľadať človeka"), (Mode.email, "Podľa e-mailu")],
                                      selection: $mode)
                        if mode == .search {
                            searchSection
                            if !record.isEmpty { recordSection }
                        } else {
                            emailGrantSection
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: mode)
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: selectedUserId)
                }
                .softTopEdge()
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Majiteľská konzola")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavrieť") { dismiss() }
                }
            }
            .alert("Konzola", isPresented: Binding(get: { statusMessage != nil }, set: { if !$0 { statusMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(statusMessage ?? "")
            }
            .confirmationDialog(
                "Zablokovať účet?",
                isPresented: Binding(get: { userToBan != nil }, set: { if !$0 { userToBan = nil } }),
                titleVisibility: .visible,
                presenting: userToBan
            ) { user in
                Button("Zablokovať \(user.name)", role: .destructive) { setBan(true, for: user) }
                Button("Zrušiť", role: .cancel) {}
            } message: { _ in
                Text("Odhlási sa na všetkých zariadeniach a už sa neprihlási. Dá sa to vrátiť tlačidlom Odblokovať.")
            }
            .sheet(item: $userToDelete) { user in
                OwnerDeleteAccountSheet(user: user) {
                    selectedUserId = nil
                    statusMessage = "Účet \(user.name) je zmazaný."
                    successCount += 1
                    Task { await search() }
                }
            }
            // Loads again after every owner action, so the counts and the record stay current.
            .task(id: successCount) { await loadOverviewAndRecord() }
            .task(id: searchQuery) {
                // Searches as you type, after a short pause (a new letter cancels the previous search). The newest
                // accounts come at once.
                if !searchQuery.isEmpty { try? await Task.sleep(for: .milliseconds(350)) }
                guard !Task.isCancelled else { return }
                await search()
            }
            .sensoryFeedback(.success, trigger: successCount)
            .sensoryFeedback(.selection, trigger: selectedUserId)
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Header
    private var ownerHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: "crown.fill")
                .font(.title3)
                .foregroundColor(Color.gold400)
                .frame(width: 48, height: 48)
                .background(Color.gold500.opacity(0.16), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("MAJITEĽ")
                    .font(.system(.caption, design: .rounded).weight(.black))
                    .tracking(1.4)
                    .foregroundColor(Color.gold400)
                Text(authManager.userEmail)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(16)
        .homeCard(cornerRadius: 20)
    }

    // MARK: Search
    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: listsNewest ? "NAJNOVŠÍ POUŽÍVATELIA" : "NÁJDENÍ", systemImage: "person.2.fill",
                              count: searchResults.isEmpty ? nil : searchResults.count)
            PlannerTextField(placeholder: "Meno, ID tanečníka, klub alebo e-mail", text: $searchQuery,
                             systemImage: "magnifyingglass")
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if isSearching && searchResults.isEmpty {
                ProgressView()
                    .tint(Color.gold400)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            } else if searchFailed {
                hint("Používateľov sa nepodarilo načítať. Skontroluj pripojenie.")
            } else if hasSearched && searchResults.isEmpty {
                hint("Nikto sa nenašiel.")
            }
            ForEach(searchResults) { item in
                resultRow(item)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                // The account's card opens right under its row, not below the whole list.
                if item.id == selectedUserId {
                    userCard(item)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private func resultRow(_ item: AdminUserSearchItem) -> some View {
        let isOn = item.id == selectedUserId
        return Button {
            selectedUserId = isOn ? nil : item.id
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    Text([item.dancerCode, item.club].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundColor(Color.textSecondary)
                        .lineLimit(1)
                    if let email = item.email, !email.isEmpty {
                        Text(email)
                            .font(.caption)
                            .foregroundColor(Color.textSecondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 4) {
                    if item.isOwner {
                        badge("MAJITEĽ", color: Color.gold400)
                    } else if item.isBanned {
                        badge("ZABLOKOVANÝ", color: Color.latinRed)
                    } else if item.tier != .free {
                        badge(item.tier.title.uppercased(), color: Color.gold400)
                    }
                    if let createdAt = item.createdAt {
                        Text("od \(OwnerUserDetailsView.date(createdAt))")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
            .padding(12)
            .homeCard(cornerRadius: 16)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isOn ? Color.gold400.opacity(0.55) : .clear, lineWidth: 1))
        }
        .buttonStyle(.pressable(scale: 0.98))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Selected user
    private func userCard(_ user: AdminUserSearchItem) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
                Text(user.planText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color.gold300)
                if let email = user.email, !email.isEmpty { emailRow(email) }
                Text(user.id.uuidString)
                    .font(.caption2.monospaced())
                    .foregroundColor(.white.opacity(0.45))
                    .textSelection(.enabled)
            }

            OwnerUserDetailsView(userId: user.id, reload: successCount, isBusy: isActionInProgress, isReadOnly: user.isOwner, run: perform)

            if user.isOwner {
                ownerSelfNote
            } else {
                userActions(user)
            }
        }
        .padding(16)
        .homeCard(cornerRadius: 20)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.gold400.opacity(0.35), lineWidth: 1))
    }

    /// The whole address, never cut off: tap copies it.
    private func emailRow(_ email: String) -> some View {
        Button { UIPasteboard.general.string = email; copiedEmail = email } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(email)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: copiedEmail == email ? "checkmark" : "doc.on.doc")
                    .font(.caption.weight(.bold))
                    .foregroundColor(Color.gold400)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.success, trigger: copiedEmail)
        .accessibilityLabel("Skopírovať e-mail \(email)")
    }

    /// Gift a plan, ban or delete: what the owner does with someone else's account.
    @ViewBuilder
    private func userActions(_ user: AdminUserSearchItem) -> some View {
        HomeSectionHeader(title: "DAROVAŤ PLÁN", systemImage: "gift.fill")
        grantForm(actionTitle: "Udeliť \(user.name)") { grant(to: user) }

        HomeSectionHeader(title: "MODERÁCIA", systemImage: "shield.lefthalf.filled")
        if user.isBanned {
            Button { setBan(false, for: user) } label: {
                Label("Odblokovať účet", systemImage: "lock.open.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.pressable(scale: 0.97))
            .disabled(isActionInProgress)
        } else {
            PlannerTextField(placeholder: "Dôvod zablokovania", text: $banReasonText, systemImage: "text.bubble")
            Button { userToBan = user } label: {
                Label("Zablokovať účet", systemImage: "slash.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(Color.latinRed)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.latinRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.latinRed.opacity(0.35), lineWidth: 1))
            }
            .buttonStyle(.pressable(scale: 0.97))
            .disabled(isActionInProgress)
        }
        Button { userToDelete = user } label: {
            Label("Zmazať účet natrvalo", systemImage: "trash.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(Color.latinRed)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.pressable(scale: 0.97))
        .disabled(isActionInProgress)
    }

    /// The owner's own account is shown, never changed from here (the server refuses it too).
    private var ownerSelfNote: some View {
        Label {
            Text("Tvoj vlastný účet sa z konzoly nemení: ani plán, ani blokovanie, ani zmazanie, ani páry. Majiteľ má všetko odomknuté sám a plán nepotrebuje. Takú zmenu by vyžadovalo iné povolenie než táto konzola.")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "lock.shield.fill")
                .foregroundColor(Color.gold400)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gold500.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: E-mail
    private var emailGrantSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: "DAROVAŤ PODĽA E-MAILU", systemImage: "envelope.fill")
            Text("Pre kamaráta, partnerku alebo trénera, ktorí už majú účet v Encore. Plán sa im odomkne hneď, bez platby.")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            PlannerTextField(placeholder: "meno@domena.sk", text: $directEmail, systemImage: "envelope")
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            grantForm(actionTitle: "Udeliť plán",
                      isEnabled: !directEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { grantByEmail() }
        }
    }

    // MARK: Grant form (shared)
    private func grantForm(actionTitle: String, isEnabled: Bool = true, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            PlannerChoice(options: [(SubscriptionTier.premium, "Premium"), (.plus, "Plus"), (.free, "Zrušiť")],
                          selection: $grantTier)
            if grantTier != .free {
                PlannerChoice(options: [(0, "Navždy"), (12, "1 rok"), (6, "6 mes."), (1, "1 mes.")],
                              selection: $grantDurationMonths)
                    .transition(.opacity)
            }
            PlannerTextField(placeholder: "Poznámka (napr. partnerka, tréner)", text: $grantNote, systemImage: "note.text")
            PrimarySheetButton(title: grantTier == .free ? "Zrušiť darovaný plán" : actionTitle,
                               isLoading: isActionInProgress, isEnabled: isEnabled && !isActionInProgress, action: action)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: grantTier)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.white.opacity(0.65))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(.caption2, design: .rounded).weight(.black))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.14), in: Capsule())
    }

    // MARK: Overview
    private func overviewSection(_ overview: OwnerOverview) -> some View {
        HStack(spacing: 10) {
            statTile("\(overview.users)", "Používatelia", note: overview.newThisWeek > 0 ? "+\(overview.newThisWeek) za týždeň" : nil)
            statTile("\(overview.dancers)", "V KSIS")
            statTile("\(overview.plus)", "Plus")
            statTile("\(overview.premium)", "Premium")
        }
    }

    private func statTile(_ value: String, _ title: String, note: String? = nil) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(.white)
                .contentTransition(.numericText())
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundColor(Color.textSecondary)
            if let note {
                Text(note)
                    .font(.caption2)
                    .foregroundColor(Color.gold300)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, minHeight: 64)
        .padding(.vertical, 6)
        .homeCard(cornerRadius: 16)
    }

    // MARK: Record
    private var recordSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: "ZÁZNAM ZÁSAHOV", systemImage: "list.bullet.rectangle") {
                if record.count > 6 {
                    Button(showsWholeRecord ? "Menej" : "Všetky") { showsWholeRecord.toggle() }
                        .font(.caption.weight(.bold))
                        .foregroundColor(Color.gold400)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                ForEach(showsWholeRecord ? record : Array(record.prefix(6))) { action in
                    OwnerActionRow(action: action, showsTarget: true)
                }
            }
            .padding(14)
            .homeCard(cornerRadius: 18)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: showsWholeRecord)
    }

    /// Extras: the console works without them when they fail.
    private func loadOverviewAndRecord() async {
        let client = SupabaseConfig.client
        do {
            overview = try await client.rpc("owner_overview").execute().value
            record = try await client.rpc("owner_recent_actions").execute().value
        } catch {
            Logger.general.error("Owner overview failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Search
    /// The newest accounts, or the ones found by name (both name columns), dancer ID, club or e-mail, newest first;
    /// the owner may read every profile (RLS).
    private func search() async {
        // Characters that would change the PostgREST filter instead of being searched for.
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { !",()*%\\\"".contains($0) }
        let isSearch = query.count >= 2
        isSearching = true
        defer { isSearching = false }
        let client = SupabaseConfig.client

        struct ProfileDTO: Decodable {
            let id: UUID
            let name: String?
            let full_name: String?
            let club: String?
            let dancer_code: String?
            let email: String?
            let account_status: String?
            let created_at: Date?
        }
        struct EntitlementDTO: Decodable {
            let user_id: UUID
            let tier: String
            let expires_at: Date?
        }

        do {
            var filter = client
                .from("profiles")
                .select("id, name, full_name, club, dancer_code, email, account_status, created_at")
            if isSearch {
                filter = filter.or(["name", "full_name", "dancer_code", "club", "email"].map { "\($0).ilike.%\(query)%" }.joined(separator: ","))
            }
            let profiles: [ProfileDTO] = try await filter
                .order("created_at", ascending: false)
                .limit(30)
                .execute()
                .value
            let entitlements: [EntitlementDTO] = profiles.isEmpty ? [] : try await client
                .from("user_entitlements")
                .select("user_id, tier, expires_at")
                .in("user_id", values: profiles.map(\.id))
                .execute()
                .value
            let plans = Dictionary(entitlements.map { ($0.user_id, $0) }, uniquingKeysWith: { first, _ in first })

            guard !Task.isCancelled else { return }
            searchResults = profiles.map { profile in
                let plan = plans[profile.id]
                let expired = plan?.expires_at.map { $0 < Date() } ?? false
                return AdminUserSearchItem(
                    id: profile.id,
                    name: profile.name ?? profile.full_name ?? "Tanečník",
                    club: profile.club,
                    dancerCode: profile.dancer_code,
                    email: profile.email,
                    isBanned: profile.account_status == "banned",
                    tier: expired ? .free : plan.flatMap { SubscriptionTier(serverValue: $0.tier) } ?? .free,
                    expiresAt: expired ? nil : plan?.expires_at,
                    createdAt: profile.created_at,
                    isOwner: profile.id == authManager.currentUser?.id
                )
            }
            listsNewest = !isSearch
            hasSearched = isSearch
            searchFailed = false
        } catch {
            guard !Task.isCancelled else { return }
            Logger.general.error("Admin search failed: \(error.localizedDescription, privacy: .public)")
            searchFailed = true
        }
    }

    // MARK: - Actions
    /// The length of the gift picked in the form; none for "Navždy" and when the plan is taken away.
    private var grantLength: Int? {
        grantTier == .free || grantDurationMonths == 0 ? nil : grantDurationMonths
    }

    private func grantByEmail() {
        let email = directEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else { return }
        guard email.lowercased() != authManager.userEmail.lowercased() else {
            statusMessage = "Tvoj účet má všetko odomknuté, plán sa mu nemení."
            return
        }
        perform {
            let message = try await subscriptionManager.grantEntitlementByEmailAsOwner(
                targetEmail: email, tier: grantTier, durationMonths: grantLength, notes: grantNote)
            directEmail = ""
            return message
        }
    }

    private func grant(to user: AdminUserSearchItem) {
        perform {
            try await subscriptionManager.grantEntitlementAsOwner(
                targetUserId: user.id, tier: grantTier, durationMonths: grantLength, notes: grantNote)
            return grantTier == .free ? "\(user.name) už nemá darovaný plán." : "\(user.name) má teraz \(grantTier.title)."
        }
    }

    private func setBan(_ banned: Bool, for user: AdminUserSearchItem) {
        perform {
            try await subscriptionManager.setAccountBanStatusAsOwner(
                targetUserId: user.id, isBanned: banned, reason: banned ? banReasonText : "")
            return banned ? "Účet \(user.name) je zablokovaný." : "Účet \(user.name) je odblokovaný."
        }
    }

    /// Runs one owner action, shows its result and reloads the list, so the card shows the new state.
    private func perform(_ action: @escaping () async throws -> String) {
        isActionInProgress = true
        Task {
            defer { isActionInProgress = false }
            do {
                statusMessage = try await action()
                successCount += 1
                await search()
            } catch {
                statusMessage = "Nepodarilo sa: \(error.localizedDescription)"
            }
        }
    }
}

// MARK: - Admin User Search Item
struct AdminUserSearchItem: Identifiable, Equatable {
    let id: UUID
    let name: String
    let club: String?
    let dancerCode: String?
    let email: String?
    let isBanned: Bool
    /// The plan from `user_entitlements` (gift or App Store record); Free when none or expired.
    let tier: SubscriptionTier
    let expiresAt: Date?
    let createdAt: Date?
    /// The signed-in owner's own account (only the owner sees the console): it has everything and no plan row.
    var isOwner = false

    var planText: String {
        if isOwner { return "Majiteľ: všetko odomknuté" }
        guard tier != .free else { return "Plán: Free" }
        guard let expiresAt else { return "Plán: \(tier.title), navždy" }
        return "Plán: \(tier.title) do \(expiresAt.formatted(.dateTime.day().month().year()))"
    }
}
