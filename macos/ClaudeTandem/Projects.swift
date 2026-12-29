// Projects: every project Tandem can see, on a grid of the places it can be.
//
// A place is one profile's Claude on one Mac (a "side": Madoka, Madoka@Junipera, Ji-su, …).
// Columns are places, grouped by profile name, this Mac first in each group; rows are
// projects. A cell says what that place has: the project itself, an old copy, or the
// project on its way. A flat list showed the total but not where anything was, and a menu
// of "Ask for It as Personal" didn't say from which Mac (2026-11-08); here every project
// has one next step, named by the place it goes to. Projects that exist only on claude.ai
// are listed too, from the profile's own Claude (its cached project list), with a cloud in
// every column of that profile: Claude shows them on every Mac signed in to the account.
// They can't be moved: their files and chats stay on Anthropic's servers.
import AppKit
import SwiftUI

// MARK: model

struct Place: Identifiable, Hashable {
    let side: String, mac: String, name: String, color: String?, here: Bool
    var id: String { side }
}

struct PlaceGroup: Identifiable {
    let name: String, color: String?, places: [Place]
    var id: String { name }
}

/// One row: a shared project, a project defined in one place only, or one only on claude.ai.
struct PRow: Identifiable, Hashable {
    let name: String
    let shared: Bool
    let side: String?            // the one place, for a project that isn't shared
    var cloud: String? = nil     // the profile's name, for a project only on claude.ai
    var id: String { cloud.map { "\u{2}\(name)\u{1}\($0)" } ?? (shared ? name : "\(name)\u{1}\(side ?? "")") }
}

enum CellState { case none, holds, coming, copy, only, cloud }

extension Store {
    /// Every place, this Mac first, then the others by name. A Mac without a card (an older
    /// Tandem) gives only side names: its default profile takes this Mac's default profile's
    /// name, any other the profile id, so it lands in the right column group.
    var places: [Place] {
        let ms = (ledger?.machines ?? []).sorted { ($0.this == true ? 0 : 1, $0.mac) < ($1.this == true ? 0 : 1, $1.mac) }
        let named = ms.flatMap(\.sides).filter { $0.name != nil }
        func fallback(_ s: MSide) -> (String, String?) {
            let prof = s.profile ?? (s.side.contains("@") ? String(s.side.split(separator: "@")[1]) : "default")
            let twin = named.first { ($0.profile ?? "") == prof }
            return (twin?.name ?? prof, twin?.color)
        }
        return ms.flatMap { m in
            m.sides.map { s in
                let f = s.name == nil ? fallback(s) : (s.name!, s.color)
                return Place(side: s.side, mac: m.mac, name: f.0, color: s.color ?? f.1, here: m.this == true)
            }
        }
    }

    /// Places grouped by profile name, the default profile's group first.
    var placeGroups: [PlaceGroup] {
        let all = places
        var names: [String] = []
        for p in all where !names.contains(p.name) { names.append(p.name) }
        let defaults = Set(all.filter { !$0.side.contains("@") }.map(\.name))
        names.sort { (defaults.contains($0) ? 0 : 1) < (defaults.contains($1) ? 0 : 1) }
        return names.map { n in
            let ps = all.filter { $0.name == n }
            return PlaceGroup(name: n, color: ps.first(where: \.here)?.color ?? ps.first?.color, places: ps)
        }
    }

    var projectRows: [PRow] {
        let shared = (ledger?.projects ?? []).map { PRow(name: $0.name, shared: true, side: nil) }
        let local = (ledger?.unshared ?? []).map { PRow(name: $0.project, shared: false, side: $0.side) }
        let cloud = (ledger?.cloud ?? []).map { PRow(name: $0.project, shared: false, side: nil, cloud: $0.name ?? $0.profile) }
        return shared + local + cloud
    }

    /// The colour of the profile a place belongs to: this Mac's colour for it, as in the
    /// column header. Each Mac picks its own colour for a profile (Junipera is green on
    /// Madoka, blue on Ji-su), so a mark coloured by its own Mac read as a different account.
    func groupColor(_ place: Place) -> String? {
        placeGroups.first { $0.name == place.name }?.color ?? place.color
    }

    func shared(_ r: PRow) -> LProject? { r.shared ? ledger?.projects.first { $0.name == r.name } : nil }

    /// The project's name on claude.ai, when it was renamed there and this Mac still has the
    /// old one: Claude shows the new name, spaces.json keeps the old (finding 34).
    func cloudName(_ r: PRow) -> String? {
        if !r.shared { return ledger?.unshared.first { $0.project == r.name && $0.side == r.side }?.cloudName }
        let mine = (ledger?.machines ?? []).filter { $0.this == true }.flatMap(\.sides)
        return mine.compactMap { $0.renamed?[r.name] }.first
    }

    /// Places whose Claude defines the project, on any Mac.
    func definers(_ project: String) -> [String] {
        (ledger?.machines ?? []).flatMap { $0.sides.filter { $0.projects?.contains(project) ?? false }.map(\.side) }
    }

    func cell(_ r: PRow, _ side: String) -> CellState {
        if let c = r.cloud { return place(side)?.name == c ? .cloud : .none }
        guard r.shared else { return r.side == side ? .only : .none }
        let p = shared(r)
        if home(r) == side { return p?.state == "sent" ? .coming : .holds }
        return definers(r.name).contains(side) ? .copy : .none
    }

    /// Where the project is now: its holder, or its one place.
    /// A project just shared has no handoff recorded yet: the one place that has it holds it.
    func home(_ r: PRow) -> String? {
        guard r.shared else { return r.side }
        if let h = shared(r)?.holder { return h }
        let d = definers(r.name)
        return d.count == 1 ? d[0] : nil
    }

    func place(_ side: String?) -> Place? { places.first { $0.side == side } }
    func placeLabel(_ side: String?) -> String {
        guard let pl = place(side) else { return side ?? "" }
        return "\(pl.mac) · \(pl.name)"
    }

    /// Dropping a project's dot on another place: hand it off from here, or ask for it.
    /// A project only on this Mac is shared first, then handed off.
    func move(_ r: PRow, to side: String) {
        guard r.cloud == nil, let from = home(r), from != side else { return }
        if !r.shared {
            if isMine(from) { share(r.name, as: from) { self.draft(r.name, from: from, to: side) } }
        } else if isMine(from) { draft(r.name, from: from, to: side) }
        else if isMine(side) { ask(r.name, as: side) }
    }

    /// Whether a drop on this place does something, so only those cells light up.
    func canMove(_ r: PRow, to side: String) -> Bool {
        guard r.cloud == nil, let from = home(r), from != side else { return false }
        return isMine(from) || (r.shared && isMine(side))
    }
}

func hexColor(_ hex: String?) -> Color { hex.map { Color(nsColor: NSColor(hex: $0)) } ?? .secondary }

// MARK: the page

struct ProjectsView: View {
    @ObservedObject var store: Store
    @ViewState private var group = "kind"
    @ViewState private var selected: String?
    @ViewState private var grewBy: CGFloat = 0

    static let col: CGFloat = 56

    /// The name column fits the longest name (capped; longer ones truncate with a tooltip),
    /// so the dots sit right beside the names instead of at the far edge of the window.
    static func nameWidth(_ rows: [PRow]) -> CGFloat {
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let widest = rows.map { ($0.name as NSString).size(withAttributes: [.font: font]).width }.max() ?? 120
        return min(max(ceil(widest), 120), 260) + 18 + 8 + 4   // + icon, spacing, slack
    }

    var body: some View {
        let rows = store.projectRows
        let nameWidth = Self.nameWidth(rows)
        // A List, so selection, arrow keys and VoiceOver work like Finder's; the column
        // titles and the legend are rows too, so they share the rows' insets and line up.
        ScrollViewReader { proxy in
        List(selection: $selected) {
            Section { header(nameWidth).selectionDisabled() }
            if store.ledger == nil {
                Text("Reading the shared drive…").foregroundStyle(.secondary).selectionDisabled()
            } else if rows.isEmpty {
                Text("No projects yet. Make one in Claude, then share it to hand it off.").foregroundStyle(.secondary).selectionDisabled()
            }
            ForEach(sections(rows), id: \.0) { title, list in
                Section("\(title) · \(list.count)") {
                    ForEach(list) { r in ProjectGridRow(store: store, r: r, nameWidth: nameWidth).tag(r.id) }
                }
            }
            Section { legend.padding(.top, 8).selectionDisabled() }
        }
        .listStyle(.inset)
        // Wait for the ledger that has the moved row in its new place, then go to it.
        .onAppear { reveal(rows, proxy) }
        .onChange(of: store.ledgerAt) { reveal(store.projectRows, proxy) }
        }
        // The inspector adds its minimum width to the window's minimum on top of the
        // grid's, open or closed (measured: closed, 1028 pt = sidebar + grid + 260; open,
        // its own width again on top). So the grid asks for that much less, and the window
        // fits the sidebar and grid, plus the panel's width only while it's open.
        .frame(minWidth: gridWidth(nameWidth) - Self.inspectorMin)
        .navigationSubtitle(subtitle(rows))
        .toolbar {
            // Finder's Group By: a menu button, so the toolbar stays one group of icons
            ToolbarItem {
                Menu {
                    Picker("Group By", selection: $group) {
                        Text("Kind").tag("kind")
                        Text("Where It Is").tag("where")
                        Text("Profile").tag("profile")
                    }
                    .pickerStyle(.inline)
                } label: { Label("Group By", systemImage: "rectangle.3.group") }
                .help("Group the projects by kind, by the Mac they’re on, or by profile")
            }
            ToolbarItem(placement: .primaryAction) { CheckNowButton(store: store) }
        }
        // Opening the inspector makes SwiftUI widen the window by about twice the panel's
        // width. Trim it to the panel's own width, and give that back when it closes, so
        // selecting and deselecting doesn't ratchet the window wider each time.
        .onChange(of: selected != nil) { wasOpen, open in
            guard open != wasOpen, let w = store.app?.window else { return }
            let before = w.frame
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                var f = w.frame
                if open {
                    let want = before.width + Self.inspectorIdeal
                    if f.width > want { f.size.width = want }
                    grewBy = f.width - before.width
                } else if grewBy > 0 {
                    f.size.width = max(f.width - grewBy, w.minSize.width)
                    grewBy = 0
                }
                if f != w.frame { w.setFrame(f, display: true, animate: true) }
            }
        }
        .inspector(isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } })) {
            Group {
                if let r = rows.first(where: { $0.id == selected }) { ProjectInspector(store: store, r: r) }
                else { Text("Select a project").foregroundStyle(.secondary) }
            }
            .inspectorColumnWidth(min: Self.inspectorMin, ideal: Self.inspectorIdeal, max: 360)
        }
    }

    static let inspectorMin: CGFloat = 260, inspectorIdeal: CGFloat = 290

    /// Names, every place's column, the groups' padding, and the list's insets.
    func gridWidth(_ nameWidth: CGFloat) -> CGFloat {
        nameWidth + Self.col * CGFloat(max(store.places.count, 2)) + 4 * CGFloat(store.placeGroups.count) + 40
    }

    func subtitle(_ rows: [PRow]) -> String {
        let s = rows.filter(\.shared).count, c = rows.filter { $0.cloud != nil }.count
        let one = rows.count - s - c
        var parts = [String(localized: "\(rows.count) projects", comment: "Projects subtitle: how many projects in all"),
                     String(localized: "\(s) shared", comment: "Projects subtitle: how many are shared between Macs"),
                     String(localized: "\(one) on one Mac", comment: "Projects subtitle: how many exist on a single Mac only")]
        if c > 0 { parts.append(String(localized: "\(c) on claude.ai", comment: "Projects subtitle: how many live on claude.ai")) }
        return parts.joined(separator: " · ")
    }

    /// Select and scroll to the project a move just changed: its shared row once it is
    /// shared, else its one row. Kept until that row exists, then cleared.
    func reveal(_ rows: [PRow], _ proxy: ScrollViewProxy) {
        guard let name = store.reveal, let read = store.ledgerAt, read > store.revealAt,
              let r = rows.first(where: { $0.name == name && $0.shared }) ?? rows.first(where: { $0.name == name && $0.cloud == nil })
        else { return }
        store.reveal = nil
        selected = r.id
        DispatchQueue.main.async { withAnimation { proxy.scrollTo(r.id, anchor: .center) } }
    }

    func sections(_ rows: [PRow]) -> [(String, [PRow])] {
        let sorted = rows.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        func keep(_ t: String, _ f: (PRow) -> Bool) -> (String, [PRow])? {
            let l = sorted.filter(f); return l.isEmpty ? nil : (t, l)
        }
        let onCloud = keep(String(localized: "On claude.ai · on every Mac", comment: "Projects list section heading")) { $0.cloud != nil }
        switch group {
        case "where":
            let macs = store.places.map(\.mac).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            return macs.compactMap { m in keep(String(localized: "On \(m)", comment: "Projects list section heading: the Mac the projects are on")) { store.place(store.home($0))?.mac == m } }
                + [keep(String(localized: "Not recorded", comment: "Projects list section heading: projects with no recorded place")) { store.home($0) == nil && $0.cloud == nil }, onCloud].compactMap { $0 }
        case "profile":
            return store.placeGroups.compactMap { g in keep(g.name) { store.place(store.home($0))?.name == g.name || $0.cloud == g.name } }
                + [keep(String(localized: "Not recorded", comment: "Projects list section heading: projects with no recorded place")) { store.home($0) == nil && $0.cloud == nil }].compactMap { $0 }
        default:
            return [keep(String(localized: "Shared · moves between places", comment: "Projects list section heading"), \.shared), keep(String(localized: "Only on one Mac", comment: "Projects list section heading")) { !$0.shared && $0.cloud == nil },
                    onCloud].compactMap { $0 }
        }
    }

    /// Profile names over their columns, then each column's Mac.
    func header(_ nameWidth: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            Color.clear.frame(width: nameWidth, height: 1)
            ForEach(store.placeGroups) { g in
                VStack(spacing: 4) {
                    Text(g.name).font(.callout.weight(.semibold)).lineLimit(1)
                    Rectangle().fill(hexColor(g.color)).frame(width: Self.col * CGFloat(g.places.count), height: 2)
                    HStack(spacing: 0) {
                        ForEach(g.places) { pl in
                            Text(pl.mac).font(.caption).foregroundStyle(pl.here ? Color.accentColor : .secondary)
                                .frame(width: Self.col).help(pl.here ? String(localized: "\(pl.mac) · \(pl.name) — this Mac", comment: "Tooltip on a column header: Mac · profile, and this is the Mac you are on") : "\(pl.mac) · \(pl.name)")
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
            Spacer(minLength: 0)
        }
    }

    var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                legendItem(.holds, String(localized: "Has it", comment: "Projects legend, capitalised: this place holds the project"))
                legendItem(.coming, String(localized: "On its way", comment: "Projects legend, capitalised: the project is being sent to this place"))
                legendItem(.copy, String(localized: "Old copy, locked", comment: "Projects legend: a stale, locked copy is here"))
                legendItem(.only, String(localized: "Only here", comment: "Projects legend, capitalised: the project exists only in this place"))
                HStack(spacing: 5) {
                    CloudSpan(tint: .secondary).frame(width: 36)
                    Text("On claude.ai, every Mac", comment: "Projects legend, capitalised: one claude.ai project, on every Mac signed in to it")
                }
            }
            Text("Drag a project’s mark to another profile or Mac to move it there. A project only on this Mac is shared first.").foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Text("A project on claude.ai is on every Mac signed in to that account. Tandem doesn’t move it.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                InfoButton(text: String(localized: "A project made on claude.ai, or in the Claude app on your phone, lives on Anthropic’s servers, so Claude shows it wherever that account is signed in. Tandem lists it from that profile’s Claude on this Mac, as of when Claude last loaded its project list. Its files and chats stay with the account, so Tandem can’t move it to another profile."))
            }
            Button("How to move one to another account with Claude in Chrome") { store.openMoveGuide() }
                .buttonStyle(.link)
        }
        .font(.caption)
    }

    func legendItem(_ s: CellState, _ t: String) -> some View {
        HStack(spacing: 5) { CellMark(state: s, tint: .secondary); Text(t).foregroundStyle(.secondary) }
    }
}

// MARK: a row

struct ProjectGridRow: View {
    @ObservedObject var store: Store
    let r: PRow
    let nameWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: r.cloud != nil ? "cloud" : r.shared ? "folder" : "desktopcomputer").foregroundStyle(.secondary).frame(width: 18)
                Text(r.name).lineLimit(1).truncationMode(.tail)
                    .help(store.cloudName(r).map { String(localized: "\(r.name) — called “\($0)” in Claude", comment: "Tooltip: the project's name here, and the different name Claude shows for it") } ?? r.name)
            }
            .frame(width: nameWidth, alignment: .leading)
            ForEach(store.placeGroups) { g in
                HStack(spacing: 0) {
                    if let c = r.cloud {
                        // One project on claude.ai, the same on every Mac: one mark across the
                        // profile's columns, not one per Mac (which read as two copies).
                        let w = ProjectsView.col * CGFloat(g.places.count)
                        if c == g.name {
                            CloudSpan(tint: hexColor(g.color)).padding(.horizontal, 6).frame(width: w, height: 26)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(String(localized: "\(g.name): on claude.ai, on every Mac", comment: "VoiceOver: a claude.ai project's one mark under its profile"))
                                .help(String(localized: "On claude.ai in \(g.name): one project, the same on every Mac signed in to it"))
                        } else {
                            Color.clear.frame(width: w, height: 26)
                        }
                    } else {
                        ForEach(g.places) { pl in PlaceCell(store: store, r: r, place: pl, width: ProjectsView.col, height: 26) }
                    }
                }
                .padding(.horizontal, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
        .contextMenu { ProjectActions(store: store, r: r, menu: true) }
    }
}

/// One place's cell for one project. The dot can be dragged to another place's cell to
/// hand the project off from here or to ask for it here.
struct PlaceCell: View {
    @ObservedObject var store: Store
    let r: PRow
    let place: Place
    let width: CGFloat, height: CGFloat
    var caption = false
    @ViewState private var targeted = false

    var body: some View {
        let s = store.cell(r, place.side)
        let canDrag = (s == .holds || s == .coming || (s == .only && store.isMine(place.side))) && store.home(r) == place.side
        let cell = ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(targeted ? Color.accentColor.opacity(0.25) : place.here ? Color.accentColor.opacity(0.05) : .clear)
            VStack(spacing: 3) {
                CellMark(state: s, tint: hexColor(store.groupColor(place)))
                if caption { Text(captionText(s)).font(.caption2).foregroundStyle(.secondary) }
            }
        }
        .frame(width: width, height: height)
        .contentShape(RoundedRectangle(cornerRadius: 6))
        Group {
            // The whole cell is the handle, not just the 12 pt mark inside it.
            if canDrag {
                cell.draggable(r.name) {
                    Label(r.name, systemImage: r.shared ? "folder" : "desktopcomputer")
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.regularMaterial, in: Capsule())
                }
                .help(!r.shared ? String(localized: "Drag to another profile or Mac to share it and hand it off")
                      : store.isMine(place.side) ? String(localized: "Drag to another profile or Mac to hand it off")
                      : String(localized: "Drag to another profile or Mac to ask for it"))
            } else {
                cell
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(place.mac) · \(place.name): \(captionText(s).isEmpty ? String(localized: "not here", comment: "VoiceOver, after Mac · profile: the project is not in this place") : captionText(s))")
        .dropDestination(for: String.self) { items, _ in
            guard items.first == r.name, store.canMove(r, to: place.side) else { return false }
            store.move(r, to: place.side); return true
        } isTargeted: { t in targeted = t && store.canMove(r, to: place.side) }
    }

    func captionText(_ s: CellState) -> String {
        switch s {
        case .holds: return String(localized: "has it", comment: "Projects grid cell caption, lower case: this place holds the project")
        case .coming: return String(localized: "on its way", comment: "Projects grid cell caption, lower case: the project is being sent here")
        case .copy: return String(localized: "old copy", comment: "Projects grid cell caption, lower case: a stale, locked copy is here")
        case .only: return String(localized: "only here", comment: "Projects grid cell caption, lower case: the project exists only here")
        case .cloud: return String(localized: "on claude.ai", comment: "Projects grid cell caption, lower case: the project lives on claude.ai")
        case .none: return ""
        }
    }
}

/// A claude.ai project: one band across all of a profile's Mac columns, so a single mark
/// says "on every Mac" where a dot in one column read as "on this Mac only".
struct CloudSpan: View {
    let tint: Color
    var body: some View {
        Capsule().fill(tint.opacity(0.22))
            .overlay(Capsule().strokeBorder(tint.opacity(0.5), lineWidth: 1))
            .overlay(Image(systemName: "cloud.fill").font(.system(size: 10)).foregroundStyle(tint))
            .frame(height: 16)
    }
}

struct CellMark: View {
    let state: CellState
    let tint: Color
    var body: some View {
        switch state {
        case .holds: Circle().fill(tint).frame(width: 12, height: 12)
        case .coming: Image(systemName: "arrow.right.circle.fill").foregroundStyle(tint).font(.system(size: 13))
        case .copy: Circle().strokeBorder(tint.opacity(0.6), lineWidth: 2).frame(width: 12, height: 12)
        case .only: RoundedRectangle(cornerRadius: 3).fill(tint).frame(width: 12, height: 12)
        case .cloud: Image(systemName: "cloud.fill").foregroundStyle(tint.opacity(0.7)).font(.system(size: 11)).frame(width: 16, height: 12)
        case .none: Color.clear.frame(width: 12, height: 12)
        }
    }
}

// MARK: actions

extension Store {
    /// The guide to copying a claude.ai project to another account with Claude in Chrome.
    func openMoveGuide() {
        let file = "moving-claude-ai-projects.md"
        let url = app?.helpURL("docs/\(file)", translated: file)
            ?? URL(string: "https://github.com/altsang/claude-tandem/blob/main/docs/\(file)")!
        NSWorkspace.shared.open(url)
    }

    /// One line on where a project is, from this Mac's point of view.
    func status(_ r: PRow) -> String {
        if let c = r.cloud {
            return String(localized: "On claude.ai in \(c). Claude shows it on every Mac signed in to that account. Tandem doesn’t move it, but you can copy it to another account with Claude in Chrome.", comment: "Project status; the placeholder is the profile")
        }
        guard r.shared else {
            return isMine(r.side) ? String(localized: "Only in \(placeLabel(r.side)). Drag its mark to another place to move it: it’s shared first, its folder copied to the shared drive and checked file by file.")
                                  : String(localized: "Only in \(placeLabel(r.side)). It can be moved from \(place(r.side)?.mac ?? String(localized: "that Mac")).")
        }
        guard let p = shared(r) else { return "" }
        let at = ago(p.last?.at)
        switch p.state {
        case "held": return isMine(p.holder) ? String(localized: "\(placeLabel(p.holder)) has it, since \(at). Drag its mark to another place to hand it off.", comment: "Project status: place, then a relative time such as “2 hours ago”")
                                             : String(localized: "\(placeLabel(p.holder)) has it, since \(at). Drag its mark to a place on this Mac to ask for it.", comment: "Project status: place, then a relative time such as “2 hours ago”")
        case "sent": return String(localized: "On its way to \(placeLabel(p.holder)), sent \(at).", comment: "Project status: place, then a relative time such as “2 hours ago”")
        case "unreadable": return String(localized: "Its newest ownership record is on the drive but hasn’t downloaded yet.")
        default:
            if let h = home(r) { return String(localized: "Shared from \(placeLabel(h)). Drag its mark to another place to hand it off.") }
            return String(localized: "No handoff recorded yet.")
        }
    }
}

extension Store {
    /// Copies a project's folder into the shared drive and switches the project to the copy.
    /// The switch edits spaces.json, which a running Claude rewrites from memory, so that
    /// profile's Claude has to be closed. Quitting it takes away whatever is on screen, so
    /// ask first, and open it again afterwards — also when sharing failed.
    func share(_ project: String, as side: String, then: (() -> Void)? = nil) {
        guard let p = profile(forSide: side) else { return }
        let go = { (reopen: Bool) in
            let job = Job(kind: "log", title: String(localized: "Share \(project)", comment: "Title of the job that shares a project"))
            // with a next step, the log sheet would sit in front of it: show the log only alone
            if then == nil { self.logJob = job }
            self.run(job, self.profileArgs(side) + ["migrate", project]) { j in
                if reopen, let now = self.profile(forSide: side) { self.app?.openDesktop(now) }
                if j.code != 0 { self.logJob = j } else { self.revealProject(project); then?() }
            }
        }
        guard p.open else { go(false); return }
        let a = NSAlert()
        a.messageText = String(localized: "Quit Claude (\(p.name)) to share “\(project)”?", comment: "Alert title: profile, then project")
        a.informativeText = then == nil
            ? String(localized: "Sharing copies the project’s folder to the shared drive and switches the project to the copy, so either Mac can work on it. Claude has to be closed for the switch. It opens again when sharing is done.")
            : String(localized: "Sharing copies the project’s folder to the shared drive and switches the project to the copy, so either Mac can work on it. Claude has to be closed for the switch. It opens again when sharing is done. Then you write the note for the handoff.")
        a.addButton(withTitle: String(localized: "Quit Claude and Share"))
        a.addButton(withTitle: String(localized: "Cancel"))
        let answer = { (r: NSApplication.ModalResponse) in
            if r == .alertFirstButtonReturn { self.app?.cli(["quit", p.id]) { go(true) } }
        }
        // After the current event, never during it: a modal started while a drop is still
        // being delivered returns at once, as if the user had said no.
        DispatchQueue.main.async {
            if let w = self.app?.window, w.isVisible { a.beginSheetModal(for: w, completionHandler: answer) }
            else { answer(a.runModal()) }
        }
    }
}

extension Store {
    /// Gives a project the name it has on claude.ai. The name is in spaces.json, which a
    /// running Claude rewrites from memory, so that profile's Claude is closed first, as
    /// for sharing, and opened again afterwards.
    func useCloudName(_ project: String, _ cloud: String, as side: String) {
        guard let p = profile(forSide: side) else { return }
        let go = { (reopen: Bool) in
            let job = Job(kind: "log", title: String(localized: "Rename \(project)", comment: "Title of the job that renames a project"))
            self.run(job, self.profileArgs(side) + ["names", "--fix", project]) { j in
                if reopen, let now = self.profile(forSide: side) { self.app?.openDesktop(now) }
                if j.code != 0 { self.logJob = j }
            }
        }
        guard p.open else { go(false); return }
        let a = NSAlert()
        a.messageText = String(localized: "Quit Claude (\(p.name)) to rename “\(project)”?", comment: "Alert title: profile, then project")
        a.informativeText = String(localized: "It’s called “\(cloud)” on claude.ai. Claude has to be closed to change the name it keeps on this Mac. It opens again when that’s done.")
        a.addButton(withTitle: String(localized: "Quit Claude and Rename"))
        a.addButton(withTitle: String(localized: "Cancel"))
        let answer = { (r: NSApplication.ModalResponse) in
            if r == .alertFirstButtonReturn { self.app?.cli(["quit", p.id]) { go(true) } }
        }
        DispatchQueue.main.async {
            if let w = self.app?.window, w.isVisible { a.beginSheetModal(for: w, completionHandler: answer) }
            else { answer(a.runModal()) }
        }
    }
}

/// The next steps for a project: the primary one first. Used by the inspector's buttons
/// and by the row's right-click menu.
struct ProjectActions: View {
    @ObservedObject var store: Store
    let r: PRow
    let menu: Bool

    /// Moving is by drag; the menu's Move To is the same thing for the keyboard and VoiceOver.
    /// Only Receive and Take Back get a button: finishing or cancelling an arrival isn’t a move.
    var body: some View {
        let p = store.shared(r)
        if r.shared, let h = store.home(r), store.isMine(h), p?.state == "sent" {
            Button("Receive") { store.selection = "handoffs"; store.startReceive(r.name, as: h) }
        }
        // Sent from here and not received yet: the sender can still change its mind.
        if r.shared, p?.state == "sent", let from = p?.last?.machine, store.isMine(from) {
            Button("Take Back") { store.takeBack(r.name, as: from) }
                .help(String(localized: "Cancel this handoff. \(store.placeLabel(p?.holder)) hasn’t received it yet, so it stays with \(store.placeLabel(from)).", comment: "Tooltip: the receiving place, then the sending place"))
        }
        if menu {
            let targets = store.places.filter { store.canMove(r, to: $0.side) }
            if !targets.isEmpty {
                Menu("Move To") {
                    ForEach(targets) { pl in Button("\(pl.mac) · \(pl.name)") { store.move(r, to: pl.side) } }
                }
            }
            if !r.shared, let s = r.side, store.isMine(s) {
                Button("Share Without Moving") { store.share(r.name, as: s) }
                if let c = store.cloudName(r) {
                    Button("Rename to “\(c)”, as in Claude") { store.useCloudName(r.name, c, as: s) }
                }
            }
            Divider()
            secondary(p)
        }
    }

    @ViewBuilder func secondary(_ p: LProject?) -> some View {
        let here = (r.cloud.map { c in store.places.filter { $0.name == c }.map(\.side) }
                    ?? (r.shared ? store.definers(r.name) : [r.side].compactMap { $0 })).filter(store.isMine)
        ForEach(here, id: \.self) { s in
            Button(here.count > 1 ? String(localized: "Open in Claude as \(store.place(s)?.name ?? s)", comment: "Menu item: the placeholder is a profile") : String(localized: "Open in Claude")) {
                if r.shared { store.openInClaude(r.name, as: s) }
                else if let pr = store.profile(forSide: s) { store.app?.openDesktop(pr) }
            }
        }
        if let p {
            Button("History…") { store.runLog(String(localized: "History of \(p.name)", comment: "Title of a project's history log"), ["log", p.name]) }
            Button("Show in the Shared Drive") { store.showInFinder(p.name) }
            if let d = p.doc?.name, let root = store.ledger?.root {
                Button("Open the Newest Brief") { NSWorkspace.shared.open(URL(fileURLWithPath: "\(root)/Projects/\(p.name)/\(d)")) }
            }
            ForEach(store.mySides.filter { store.heldHere($0).contains(p.name) }, id: \.self) { s in
                Button("Unlock It for \(store.label(s))") { store.runLog(String(localized: "Unlock \(p.name)", comment: "Title of the job that unlocks a project"), store.profileArgs(s) + ["release", p.name]) }
            }
        }
    }
}

// MARK: the inspector

struct ProjectInspector: View {
    @ObservedObject var store: Store
    let r: PRow

    var body: some View {
        let p = store.shared(r)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.name).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    Text(r.cloud != nil ? String(localized: "On claude.ai", comment: "Inspector badge: the project lives on claude.ai")
                         : r.shared ? String(localized: "Shared", comment: "Inspector badge: the project is shared between Macs")
                         : String(localized: "Only on \(store.place(r.side)?.mac ?? String(localized: "one Mac"))", comment: "Inspector badge: the Mac the project is on"))
                        .font(.caption.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                }
                section(String(localized: "Where it is", comment: "Inspector section heading")) { miniGrid }
                Text(store.status(r)).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if r.cloud != nil {
                    Button("How to Move It to Another Account") { store.openMoveGuide() }
                        .buttonStyle(.link)
                }
                if let c = store.cloudName(r) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Called “\(c)” in Claude: it was renamed on claude.ai, and this Mac still has the old name.")
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        if !r.shared, let s = r.side, store.isMine(s) {
                            Button("Use the Name from Claude") { store.useCloudName(r.name, c, as: s) }
                                .buttonStyle(.bordered).controlSize(.regular)
                        } else if r.shared {
                            Text("It’s shared, so its name is also its folder on the shared drive: rename it with `tandem rename`.")
                                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if r.shared, let h = store.home(r), store.isMine(h), p?.state == "sent" {   // the one button: Receive
                    ProjectActions(store: store, r: r, menu: false).buttonStyle(.bordered).controlSize(.regular)
                }
                if let n = p?.last?.note, !n.isEmpty {
                    Text("“\(n)”").font(.callout).italic().fixedSize(horizontal: false, vertical: true)
                }
                if let h = p?.history, !h.isEmpty {
                    section(String(localized: "History", comment: "Inspector section heading")) {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(h.suffix(6).reversed().enumerated()), id: \.offset) { _, e in
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(ago(e.at)).foregroundStyle(.secondary).frame(width: 84, alignment: .leading)
                                    Text(historyLine(e.verb, store.placeLabel(e.side))).fixedSize(horizontal: false, vertical: true)
                                }.font(.caption)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// One history line: who did what. Whole sentences, so a language can put the place
    /// first; an unknown verb from a newer CLI shows as-is.
    func historyLine(_ v: String, _ place: String) -> String {
        switch v {
        case "handoff": return String(localized: "Sent by \(place)", comment: "Project history: the place that handed it off")
        case "claim", "pickup": return String(localized: "Received by \(place)", comment: "Project history: the place that received it")
        case "release": return String(localized: "Unlocked by \(place)", comment: "Project history: the place that unlocked it")
        default: return v.prefix(1).uppercased() + v.dropFirst() + " · " + place
        }
    }

    func section<C: View>(_ t: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(t).font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
            c()
        }
    }

    /// Profiles down, Macs across; drop the dot on another cell to move it.
    var miniGrid: some View {
        let macs = store.places.map(\.mac).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        return Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                Color.clear.frame(width: 1, height: 1)
                ForEach(macs, id: \.self) { m in Text(m).font(.caption).foregroundStyle(.secondary) }
            }
            ForEach(store.placeGroups) { g in
                GridRow {
                    Text(g.name).font(.caption).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
                    if let c = r.cloud {
                        // On claude.ai it is one project for every Mac: one cell across them.
                        let on = c == g.name
                        VStack(spacing: 3) {
                            if on { CloudSpan(tint: hexColor(g.color)).padding(.horizontal, 8) }
                            if on { Text("on claude.ai, every Mac", comment: "Inspector cell caption: a claude.ai project, one for every Mac").font(.caption2).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.1)))
                        .gridCellColumns(max(macs.count, 1))
                    } else {
                    ForEach(macs, id: \.self) { m in
                        if let pl = g.places.first(where: { $0.mac == m }) {
                            PlaceCell(store: store, r: r, place: pl, width: 84, height: 44, caption: true)
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.1)))
                        } else {
                            Text("—").foregroundStyle(.tertiary).frame(width: 84, height: 44)
                        }
                    }
                    }
                }
            }
        }
    }
}


