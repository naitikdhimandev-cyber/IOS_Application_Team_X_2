import SwiftUI
import MapKit

// MARK: - Alerts Main View (Image 2)
struct AlertsView: View {
    @Environment(\.dismiss) private var dismiss
    private let net = NetworkManager.shared
    
    @State private var selectedInviteOuting: OutingDTO? = nil
    /// Called after the user joins from an invite. The Outings screen closes this sheet and opens the outing there
    /// as a normal pushed screen (not a sheet inside a sheet).
    var onOpenOuting: ((String) -> Void)? = nil
    
    var currentUserName: String {
        AuthManager.shared.currentUser?.fullName ?? "You"
    }
    
    var currentUserId: String? {
        AuthManager.shared.currentUser?.id
    }
    
    // MARK: - Computed Outing & Crew Invites (New / Pending)
    var pendingInvites: [OutingDTO] {
        net.outings.filter { $0.isPendingInvite(forUser: currentUserId, userName: currentUserName) }
    }
    
    var pendingCrewInvites: [CrewDTO] {
        net.crews.filter { $0.isPendingInvite(forUser: currentUserId) }
    }
    
    var totalPendingCount: Int {
        pendingInvites.count + pendingCrewInvites.count
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "F3F4F6")
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header: Circular Back Button + Title & Subtitle
                        headerSection
                        
                        // Section 1: New Invites (Outings & Crews)
                        if totalPendingCount > 0 {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("New (\(totalPendingCount))")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(hex: "1F2937"))
                                
                                ForEach(pendingInvites) { outing in
                                    inviteAlertCard(outing: outing)
                                }
                                
                                ForEach(pendingCrewInvites) { crew in
                                    crewInviteAlertCard(crew: crew)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            // Clean Empty State
                            VStack(spacing: 12) {
                                Image(systemName: "bell.slash")
                                    .font(.system(size: 38))
                                    .foregroundStyle(Color(hex: "94A3B8"))
                                
                                Text("No Alerts Yet")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(hex: "1F2937"))
                                
                                Text("When friends invite you to outings or join your plans, updates will appear right here.")
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color(hex: "64748B"))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
                .frame(maxWidth: .infinity)
            }
            .navigationBarBackButtonHidden(true)
            .task {
                // Opening Alerts should show the newest invites, not whatever was cached when the app last synced.
                await net.fetchOutings()
                await net.fetchCrews()
            }
            .sheet(item: $selectedInviteOuting) { outing in
                OutingInviteDetailSheet(outing: outing) { joinedOuting in
                    selectedInviteOuting = nil
                    onOpenOuting?(joinedOuting.id)
                    dismiss()
                }
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Circular Back Chevron Button
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(hex: "1F2937"))
                    .frame(width: 42, height: 42)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Alerts")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "111827"))
                
                Text("Your plans, people & updates")
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: "64748B"))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }
    
    // MARK: - Pending Invite Card (Image 2)
    @ViewBuilder
    private func inviteAlertCard(outing: OutingDTO) -> some View {
        let hostName = outing.creator_name ?? "Friend"
        let hostAvatar = net.registeredUsers.first(where: { $0.full_name.lowercased() == hostName.lowercased() })?.uiImage
        
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                // Host Avatar
                if let avatar = hostAvatar {
                    Image(uiImage: avatar)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 46, height: 46)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "FF6542"), Color(hex: "FF8566")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 46, height: 46)
                        .overlay(
                            Text(String(hostName.prefix(1)).uppercased())
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        )
                }
                
                // Description Text + Timestamp + Action Button perfectly aligned
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top) {
                            (Text(hostName).bold() + Text(" invited you to join ") + Text("\(outing.title).").bold())
                                .font(.system(size: 15))
                                .foregroundStyle(Color(hex: "111827"))
                                .lineLimit(2)
                            
                            Spacer()
                            
                            Text("New")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(hex: "64748B"))
                        }
                        
                        // Date & Time
                        Text(formattedInviteDateTime(outing: outing))
                            .font(.system(size: 13))
                            .foregroundStyle(Color(hex: "64748B"))
                    }
                    
                    // "View invite" Action Button (aligned with alert text)
                    Button {
                        selectedInviteOuting = outing
                    } label: {
                        Text("View invite")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 9)
                            .background(
                                LinearGradient(
                                    colors: [Color(hex: "FF6542"), Color(hex: "FF5029")],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Color(hex: "FF5029").opacity(0.3), radius: 6, y: 3)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
    }
    
    // MARK: - Crew Invite Alert Card
    @ViewBuilder
    private func crewInviteAlertCard(crew: CrewDTO) -> some View {
        let creatorUser = net.registeredUsers.first(where: { $0.id == crew.creator_id })
        let creatorName = creatorUser?.full_name ?? "A friend"
        let creatorAvatar = creatorUser?.uiImage
        
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                // Crew Logo or Creator Avatar
                if let uiImg = crew.uiImage {
                    Image(uiImage: uiImg)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.1), radius: 4, y: 2)
                } else if let avatar = creatorAvatar {
                    Image(uiImage: avatar)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.1), radius: 4, y: 2)
                } else {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "FF6542"), Color(hex: "FF8566")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                        .overlay(
                            Text(crew.accent_emoji.isEmpty ? String(crew.name.prefix(1)).uppercased() : crew.accent_emoji)
                                .font(.system(size: 22))
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
                }
                
                // Description Text + Timestamp + Actions aligned with text
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top) {
                            (Text(creatorName).bold() + Text(" invited you to join the crew ") + Text(crew.name).bold())
                                .font(.system(size: 15))
                                .foregroundStyle(Color(hex: "111827"))
                                .lineLimit(2)
                            
                            Spacer()
                            
                            Text("Crew")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(OutingTheme.brandOrange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(OutingTheme.brandOrange.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        
                        Text(crew.motto.isEmpty ? "Official Crew" : crew.motto)
                            .font(.system(size: 13))
                            .foregroundStyle(Color(hex: "64748B"))
                    }
                    
                    // Action Buttons aligned with alert text
                    HStack(spacing: 10) {
                        Button {
                            let haptic = UINotificationFeedbackGenerator()
                            haptic.notificationOccurred(.success)
                            Task {
                                _ = await net.respondCrewInvite(crewId: crew.id, accept: true)
                            }
                        } label: {
                            Text("Join Crew")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(
                                    LinearGradient(
                                        colors: [Color(hex: "FF6542"), Color(hex: "FF5029")],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .shadow(color: Color(hex: "FF5029").opacity(0.3), radius: 6, y: 3)
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            let haptic = UIImpactFeedbackGenerator(style: .light)
                            haptic.impactOccurred()
                            Task {
                                _ = await net.respondCrewInvite(crewId: crew.id, accept: false)
                            }
                        } label: {
                            Text("Decline")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: "64748B"))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color(hex: "F1F5F9"))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
    }
    
    // MARK: - Generic Activity Row
    private func activityRow(
        avatarName: String,
        attributedText: Text,
        timeText: String,
        avatarColor: String
    ) -> some View {
        let avatarImg = net.registeredUsers.first(where: { $0.full_name.lowercased().contains(avatarName.lowercased()) })?.uiImage
        
        return HStack(alignment: .center, spacing: 12) {
            if let img = avatarImg {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color(hex: avatarColor))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(String(avatarName.prefix(1)).uppercased())
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    )
            }
            
            VStack(alignment: .leading, spacing: 3) {
                attributedText
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: "111827"))
                    .lineLimit(2)
                
                Text(timeText)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: "64748B"))
            }
            
            Spacer()
        }
        .padding(16)
    }
    
    private func formattedInviteDateTime(outing: OutingDTO) -> String {
        let df = DateFormatter()
        df.dateFormat = "EEE, d MMM · h:mm a"
        return df.string(from: outing.parsedDate)
    }
}


// MARK: - Outing Invite Details Sheet
struct OutingInviteDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    private let net = NetworkManager.shared
    let seedOuting: OutingDTO
    var onJoined: ((OutingDTO) -> Void)? = nil
    
    @State private var isJoining = false
    @State private var hasJoined = false
    @State private var isDeclining = false
    @State private var showingActionFailed = false
    @State private var venueCoordinate: CLLocationCoordinate2D? = nil
    
    /// At most this many names are listed; the rest become "+N more" so the card never grows.
    private let maxNamesShown = 3
    
    init(outing: OutingDTO, onJoined: ((OutingDTO) -> Void)? = nil) {
        self.seedOuting = outing
        self.onJoined = onJoined
    }
    
    /// The newest copy from the app's synced data (refreshed every few seconds while this sheet is open),
    /// falling back to the one that was tapped. This is what makes "who's going" live.
    private var outing: OutingDTO {
        net.outings.first(where: { $0.id == seedOuting.id }) ?? seedOuting
    }
    
    var currentUserName: String {
        AuthManager.shared.currentUser?.fullName ?? "You"
    }
    
    private func isMe(_ r: RSVPDTO) -> Bool {
        if let uid = AuthManager.shared.currentUser?.id, let rid = r.user_id, !rid.isEmpty {
            return rid == uid
        }
        return r.user_name.lowercased() == currentUserName.lowercased()
    }
    
    var isAlreadyGoing: Bool {
        hasJoined || outing.rsvps.contains { isMe($0) && $0.status.lowercased() == "going" }
    }
    
    // Everyone currently going (the host counts)
    var goingMembers: [RSVPDTO] {
        outing.rsvps.filter { $0.status.lowercased() == "going" }
    }
    
    var attendeeCount: Int {
        max(goingMembers.count, 1)
    }
    
    /// "Rayyan", "Rayyan & Asha", "Rayyan, Asha, Dev +2 more"
    var attendeeDisplayNames: String {
        let names = goingMembers.map { $0.user_name }
        if names.isEmpty { return "\(outing.creator_name ?? "Host") is going" }
        let shown = Array(names.prefix(maxNamesShown))
        var text: String
        switch shown.count {
        case 1: text = shown[0]
        case 2: text = "\(shown[0]) & \(shown[1])"
        default: text = shown.joined(separator: ", ")
        }
        let extra = names.count - shown.count
        if extra > 0 { text += " +\(extra) more" }
        return text
    }
    
    private var trimmedNotes: String {
        outing.notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var hasVenue: Bool {
        !outing.venue_name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var venueQuery: String {
        [outing.venue_name, outing.venue_address]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "F3F4F6")
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                Button {
                                    dismiss()
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Color(hex: "1F2937"))
                                        .frame(width: 36, height: 36)
                                        .background(Color.black.opacity(0.07))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                                
                                Spacer()
                            }
                            .padding(.top, 14)
                            
                            Text("Outing details")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: "111827"))
                            
                            heroCard
                            whosGoingCard
                            
                            // The plan: only when the host actually wrote something
                            if !trimmedNotes.isEmpty {
                                thePlanCard
                            }
                            
                            locationSection
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                    
                    bottomActionButton
                }
            }
        }
        .task {
            // Vercel has no live push channel, so poll while the sheet is open: new joiners, a changed venue or
            // new notes appear within a few seconds without the user doing anything.
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                if Task.isCancelled { break }
                await net.fetchOutings()
            }
        }
        .task(id: venueQuery) {
            await locateVenue()
        }
        .alert("Something went wrong", isPresented: $showingActionFailed) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your response could not be saved. Please check your connection and try again.")
        }
    }
    
    // MARK: - Avatar (profile photo when the person has one, otherwise their initial)
    @ViewBuilder
    private func personAvatar(userId: String?, name: String, color: String, size: CGFloat, border: Bool = false) -> some View {
        let image = profileImage(userId: userId, name: name)
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color(hex: color))
                    .frame(width: size, height: size)
                    .overlay(
                        Text(String(name.prefix(1)).uppercased())
                            .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    )
            }
        }
        .overlay(Circle().stroke(Color.white, lineWidth: border ? 2 : 0))
    }
    
    private func profileImage(userId: String?, name: String) -> UIImage? {
        if let uid = userId, !uid.isEmpty {
            if let me = AuthManager.shared.currentUser, me.id == uid, let img = me.uiImage { return img }
            if let user = net.registeredUsers.first(where: { $0.id == uid }) { return user.uiImage }
        }
        return net.registeredUsers.first(where: { $0.full_name.lowercased() == name.lowercased() })?.uiImage
    }
    
    // MARK: - 1. Hero Card
    private var heroCard: some View {
        let hostName = outing.creator_name ?? "Host"
        
        return VStack(alignment: .leading, spacing: 12) {
            Text(outing.title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                
                Text(formattedEventDateTime(outing: outing))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.95))
            }
            
            HStack(spacing: 8) {
                personAvatar(userId: outing.creator_id, name: hostName, color: "FFFFFF40", size: 24)
                
                // Re-evaluated every 30 s so "Just now" becomes "5 min ago", "1h ago" ... on its own.
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    Text(hostLine(hostName: hostName, now: context.date))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(
                colors: [Color(red: 255/255, green: 104/255, blue: 68/255), Color(red: 255/255, green: 76/255, blue: 45/255)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color(hex: "FF5029").opacity(0.28), radius: 10, y: 5)
    }
    
    private func hostLine(hostName: String, now: Date) -> String {
        guard let created = outing.createdDate else { return "Hosted by \(hostName)" }
        return "Hosted by \(hostName) · \(relativeTime(from: created, now: now))"
    }
    
    private func relativeTime(from date: Date, now: Date) -> String {
        let diff = max(0, Int(now.timeIntervalSince(date)))
        if diff < 60 { return "Just now" }
        if diff < 3600 { return "\(diff / 60) min ago" }
        if diff < 86400 { return "\(diff / 3600)h ago" }
        return "\(diff / 86400)d ago"
    }
    
    // MARK: - 2. Who's Going Card
    private var whosGoingCard: some View {
        let palette = ["FF6542", "3B82F6", "10B981", "F59E0B"]
        let members = Array(goingMembers.prefix(maxNamesShown))
        let extra = goingMembers.count - members.count
        
        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Who's Going · \(attendeeCount) going")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "111827"))
                
                Text(attendeeDisplayNames)
                    .font(.system(size: 13))
                    .foregroundStyle(Color(hex: "64748B"))
                    .lineLimit(1)
            }
            
            Spacer()
            
            HStack(spacing: -8) {
                if members.isEmpty {
                    personAvatar(userId: outing.creator_id, name: outing.creator_name ?? "Host", color: palette[0], size: 30, border: true)
                } else {
                    ForEach(Array(members.enumerated()), id: \.element.id) { idx, member in
                        personAvatar(userId: member.user_id, name: member.user_name, color: palette[idx % palette.count], size: 30, border: true)
                    }
                    if extra > 0 {
                        Circle()
                            .fill(Color(hex: "E2E8F0"))
                            .frame(width: 30, height: 30)
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .overlay(
                                Text("+\(extra)")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(hex: "475569"))
                            )
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.03), radius: 6, y: 2)
    }
    
    // MARK: - 3. The Plan Card (shown only when the host wrote a note)
    private var thePlanCard: some View {
        let category = outing.venue_category.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("The Plan")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "111827"))
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: "FF6542"))
            }
            
            Text(trimmedNotes)
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: "334155"))
                .lineSpacing(3)
            
            if !category.isEmpty {
                Text(category)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: "475569"))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(hex: "F1F5F9"))
                    .clipShape(Capsule())
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.03), radius: 6, y: 2)
    }
    
    // MARK: - 4. Location (nothing is shown or defaulted until a venue is really chosen)
    @ViewBuilder
    private var locationSection: some View {
        if hasVenue {
            mapLocationCard
        } else {
            HStack(spacing: 12) {
                Image(systemName: "hand.thumbsup.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(hex: "FF6542"))
                Text("Deciding together. Vote on cards to lock the venue.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(hex: "475569"))
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.03), radius: 6, y: 2)
        }
    }
    
    private var mapLocationCard: some View {
        let venueName = outing.venue_name.trimmingCharacters(in: .whitespacesAndNewlines)
        let venueAddress = outing.venue_address.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return VStack(spacing: 0) {
            // The map is drawn only once the venue has really been located; we never show a made-up position.
            if let coordinate = venueCoordinate {
                Map(initialPosition: .region(
                    MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012))
                )) {
                    Annotation(venueName, coordinate: coordinate) {
                        ZStack {
                            Circle().fill(Color(hex: "FF6542").opacity(0.2)).frame(width: 44, height: 44)
                            Circle().fill(Color(hex: "FF6542")).frame(width: 24, height: 24)
                            Circle().fill(Color.white).frame(width: 10, height: 10)
                        }
                    }
                }
                .id("\(coordinate.latitude),\(coordinate.longitude)")
                .frame(height: 150)
                .allowsHitTesting(false)
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(venueName)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: "111827"))
                    
                    if !venueAddress.isEmpty {
                        Text(venueAddress)
                            .font(.system(size: 12))
                            .foregroundStyle(Color(hex: "64748B"))
                    }
                }
                
                Spacer()
                
                Button {
                    openDirections()
                } label: {
                    HStack(spacing: 4) {
                        Text("Directions")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(Color(hex: "1E293B"))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.03), radius: 6, y: 2)
    }
    
    /// Finds the real position of the chosen venue (Apple Maps search). Leaves the map hidden if it cannot.
    private func locateVenue() async {
        guard hasVenue, !venueQuery.isEmpty else {
            venueCoordinate = nil
            return
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = venueQuery
        if let here = LocationManager.shared.userLocation {
            request.region = MKCoordinateRegion(center: here.coordinate, latitudinalMeters: 50_000, longitudinalMeters: 50_000)
        }
        do {
            let response = try await MKLocalSearch(request: request).start()
            venueCoordinate = response.mapItems.first?.placemark.coordinate
        } catch {
            venueCoordinate = nil
        }
    }
    
    // MARK: - 5. Bottom Action Button
    private var bottomActionButton: some View {
        HStack(spacing: 12) {
            if !isAlreadyGoing {
                Button {
                    declineOutingAction()
                } label: {
                    Group {
                        if isDeclining {
                            ProgressView()
                        } else {
                            Text("Decline")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(hex: "64748B"))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color(hex: "F1F5F9"))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isDeclining || isJoining)
            }
            
            Button {
                joinOutingAction()
            } label: {
                HStack(spacing: 8) {
                    if isJoining {
                        ProgressView()
                            .tint(.white)
                    } else {
                        HStack(spacing: 6) {
                            if isAlreadyGoing {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 15, weight: .bold))
                            }
                            Text(isAlreadyGoing ? "You're Going" : "Join Outing")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    LinearGradient(
                        colors: isAlreadyGoing
                            ? [Color(hex: "10B981"), Color(hex: "059669")]
                            : [Color(hex: "FF6542"), Color(hex: "FF5029")],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Color(hex: "FF5029").opacity(isAlreadyGoing ? 0 : 0.3), radius: 8, y: 4)
            }
            .disabled(isJoining || isDeclining)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .overlay(
            Rectangle()
                .fill(Color(hex: "E2E8F0"))
                .frame(height: 1),
            alignment: .top
        )
    }
    
    // MARK: - Actions
    /// Declining is saved on the server and the host is told in the outing chat ("X declined the invite.").
    private func declineOutingAction() {
        guard !isDeclining else { return }
        isDeclining = true
        HapticFeedbackEngine.impact(.light)
        Task {
            let saved = await NetworkManager.shared.updateRSVP(outingId: outing.id, userName: currentUserName, status: "Declined")
            await MainActor.run {
                isDeclining = false
                if saved {
                    dismiss()
                } else {
                    showingActionFailed = true
                }
            }
        }
    }
    
    private func joinOutingAction() {
        if isAlreadyGoing {
            dismiss()
            onJoined?(outing)
            return
        }
        guard !isJoining else { return }
        isJoining = true
        HapticFeedbackEngine.impact(.medium)
        
        Task {
            let saved = await NetworkManager.shared.updateRSVP(outingId: outing.id, userName: currentUserName, status: "Going")
            await MainActor.run {
                isJoining = false
                guard saved else {
                    showingActionFailed = true
                    return
                }
                hasJoined = true
                HapticFeedbackEngine.success()
                
                // Short delay to show the joined state, then hand over to the Outings screen,
                // which opens the outing as a normal screen.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    dismiss()
                    onJoined?(outing)
                }
            }
        }
    }
    
    private func openDirections() {
        let query = venueQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "http://maps.apple.com/?daddr=\(query)") {
            UIApplication.shared.open(url)
        }
    }
    
    private func formattedEventDateTime(outing: OutingDTO) -> String {
        let df = DateFormatter()
        df.dateFormat = "EEE, d MMM · h:mm a"
        return df.string(from: outing.parsedDate)
    }
}
