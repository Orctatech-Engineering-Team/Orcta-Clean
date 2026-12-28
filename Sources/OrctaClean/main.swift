import AppKit
import Sparkle
import SwiftUI

@main
struct OrctaCleanApp: App {
    @State private var model = StorageModel()
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            MainView(model: model, checkForUpdates: appDelegate.checkForUpdates)
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    appDelegate.checkForUpdates()
                }
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var updaterController: SPUStandardUpdaterController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    func checkForUpdates() {
        updaterController?.checkForUpdates(nil)
    }
}

struct MainView: View {
    @Bindable var model: StorageModel
    let checkForUpdates: () -> Void
    @State private var selection: Section = .overview

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Development"
    }

    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $selection) { section in
                Label(section.rawValue, systemImage: section.symbol)
                    .tag(section)
            }
            .listStyle(.sidebar)
            .navigationTitle("Orcta Clean")
        } detail: {
            Group {
                switch selection {
                case .overview:
                    OverviewView(model: model)
                case .scan:
                    ScanView(model: model)
                case .cleanup:
                    CleanupView(model: model)
                case .developer:
                    DeveloperView(model: model)
                case .downloads:
                    DownloadsView(model: model)
                case .history:
                    HistoryView(model: model)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: checkForUpdates) {
                    Label("Update · \(appVersion)", systemImage: "arrow.down.circle")
                }
                .help("Check GitHub Releases for an update from version \(appVersion).")
            }
        }
        .alert("Move selected items to Trash?", isPresented: $model.showCleanupConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Move to Trash", role: .destructive) {
                Task { await model.trashSelectedCaches() }
            }
        } message: {
            Text("Only the selected cache folders will be moved to Trash. Apps may recreate them or need to download files again.")
        }
        .alert("Move selected developer data to Trash?", isPresented: $model.showDeveloperConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Move to Trash", role: .destructive) {
                Task { await model.trashSelectedDeveloperItems() }
            }
        } message: {
            Text("Selected build caches and emulator data will be moved to Trash. Emulators lose their installed apps and saved state; build data may need to be regenerated.")
        }
        .alert("Move selected Downloads items to Trash?", isPresented: $model.showDownloadsConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Move to Trash", role: .destructive) {
                Task { await model.trashSelectedDownloads() }
            }
        } message: {
            Text("Review the selected files first. Installers and archives may be useful later; this action moves them to Trash, not permanent deletion.")
        }
    }
}

enum Section: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case scan = "Smart Scan"
    case cleanup = "Application Caches"
    case developer = "Developer Cleanup"
    case downloads = "Downloads"
    case history = "History"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: "internaldrive"
        case .scan: "magnifyingglass"
        case .cleanup: "sparkles"
        case .developer: "hammer"
        case .downloads: "arrow.down.circle"
        case .history: "clock.arrow.circlepath"
        }
    }
}

struct OverviewView: View {
    @Bindable var model: StorageModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                pageHeader("Storage overview", subtitle: "Understand what is using space on this Mac.")

                HStack(spacing: 16) {
                    MetricCard(title: "Capacity", value: ByteCountFormatter.string(fromByteCount: model.capacity, countStyle: .file), symbol: "internaldrive")
                    MetricCard(title: "Used", value: ByteCountFormatter.string(fromByteCount: model.used, countStyle: .file), symbol: "chart.pie")
                    MetricCard(title: "Available", value: ByteCountFormatter.string(fromByteCount: model.available, countStyle: .file), symbol: "externaldrive")
                }

                GroupBox("Disk usage") {
                    VStack(alignment: .leading, spacing: 12) {
                        ProgressView(value: model.capacity > 0 ? Double(model.used) / Double(model.capacity) : 0)
                            .tint(.orange)
                        Text("\(model.capacity > 0 ? Int(Double(model.used) / Double(model.capacity) * 100) : 0)% used · macOS reports available space, which can include purgeable space.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }

                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Ready to find the biggest space users?")
                            .font(.headline)
                        Text("Choose a folder to scan. Orcta Clean will report sizes without changing files.")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        Task { await model.chooseAndScan() }
                    } label: {
                        Label(model.isScanning ? "Scanning…" : "Choose folder to scan", systemImage: "folder.badge.magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(model.isScanning)
                }
                .padding(18)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))

                if let report = model.report {
                    ScanSummary(report: report)
                }
            }
            .padding(28)
        }
    }
}

struct ScanView: View {
    @Bindable var model: StorageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            pageHeader("Smart Scan", subtitle: "Scan a folder you choose. Scanning is read-only.")
            HStack {
                Button {
                    Task { await model.chooseAndScan() }
                } label: {
                    Label("Choose Folder", systemImage: "folder")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isScanning)

                if model.isScanning {
                    Button("Cancel Scan", role: .cancel) { model.cancelScan() }
                }
            }
            if model.isScanning {
                ProgressView(value: model.progress)
                Text(model.scanStatus).foregroundStyle(.secondary)
            }
            if let report = model.report {
                ScanSummary(report: report)
            } else {
                ContentUnavailableView("No scan yet", systemImage: "magnifyingglass", description: Text("Choose a folder to see its largest contents."))
            }
            Spacer()
        }
        .padding(28)
    }
}

struct ScanSummary: View {
    let report: ScanReport

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Scan results")
                .font(.title2.bold())
            Text("\(report.root.path) · \(report.filesScanned.formatted()) files · \(report.directoriesScanned.formatted()) folders")
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !report.largestDirectories.isEmpty {
                Text("Largest folders").font(.headline).padding(.top, 4)
                ForEach(report.largestDirectories) { item in
                    ScanItemRow(item: item, subtitle: "Folder")
                }
            }

            if !report.largeFiles.isEmpty {
                Text("Large files (100 MB+)").font(.headline).padding(.top, 4)
                ForEach(report.largeFiles) { item in
                    ScanItemRow(item: item, subtitle: item.url.path)
                }
            } else {
                Text("No files above 100 MB found.")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ScanItemRow: View {
    let item: ScanItem
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.isDirectory ? "folder" : "doc")
                .foregroundStyle(.tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.url.lastPathComponent).font(.body.weight(.medium))
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Text(ByteCountFormatter.string(fromByteCount: item.bytes, countStyle: .file))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct CleanupView: View {
    @Bindable var model: StorageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            pageHeader("Application caches", subtitle: "Known cache folders under your user account. Review before moving anything to Trash.")
            HStack {
                Button {
                    Task { await model.scanCaches() }
                } label: {
                    Label("Scan Caches", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isScanning)
                if !model.cacheItems.isEmpty {
                    Button("Select none") { model.selectedCacheIDs.removeAll() }
                    Spacer()
                    Text("\(model.selectedCacheBytes.formattedSize) selected")
                        .foregroundStyle(.secondary)
                    Button("Review cleanup") {
                        model.showCleanupConfirmation = true
                    }
                    .buttonStyle(.bordered)
                    .disabled(model.selectedCacheIDs.isEmpty)
                }
            }
            if model.isScanning {
                ProgressView(value: model.progress)
                Text(model.scanStatus).foregroundStyle(.secondary)
            }
            if model.cacheItems.isEmpty && !model.isScanning {
                ContentUnavailableView("Cache scan not run", systemImage: "sparkles", description: Text("Scanning is read-only. Select individual cache folders before cleanup."))
            } else {
                List(model.cacheItems) { item in
                    CacheRow(
                        item: item,
                        isSelected: model.selectedCacheIDs.contains(item.id),
                        toggle: { model.toggleCache(item) }
                    )
                }
                .listStyle(.inset)
            }
            Text("Cache data may be recreated, and an app may need to download files again. Orcta Clean does not scan or select Application Support data.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(28)
    }
}

struct CacheRow: View {
    let item: CacheItem
    let isSelected: Bool
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Toggle(item.name, isOn: Binding(get: { isSelected }, set: { _ in toggle() }))
                .toggleStyle(.checkbox)
            VStack(alignment: .leading, spacing: 3) {
                Text("App cache · modified \(item.modified.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(item.url.path).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                Text("Review required · app may recreate this data").font(.caption2).foregroundStyle(.orange)
            }
            Spacer()
            Text(item.bytes.formattedSize).font(.callout.monospacedDigit())
        }
        .padding(.vertical, 4)
    }
}

struct DeveloperView: View {
    @Bindable var model: StorageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            pageHeader("Developer cleanup", subtitle: "Review Android emulator data, Gradle caches, and Xcode DerivedData.")
            HStack {
                Button {
                    Task { await model.scanDeveloperData() }
                } label: {
                    Label("Scan Developer Data", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isScanning)
                if !model.developerItems.isEmpty {
                    Button("Select none") { model.selectedDeveloperIDs.removeAll() }
                    Spacer()
                    Text("\(model.selectedDeveloperBytes.formattedSize) selected").foregroundStyle(.secondary)
                    Button("Review cleanup") { model.showDeveloperConfirmation = true }
                        .buttonStyle(.bordered)
                        .disabled(model.selectedDeveloperIDs.isEmpty)
                }
            }
            Text("Nothing is selected automatically. Emulator folders contain emulator state; caches can be rebuilt but may require downloads.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if model.isScanning {
                ProgressView()
                Text(model.scanStatus).foregroundStyle(.secondary)
            } else if model.developerItems.isEmpty {
                ContentUnavailableView("No developer data scanned", systemImage: "hammer", description: Text("Run a scan to inspect supported developer folders."))
            } else {
                List(model.developerItems) { item in
                    HStack(spacing: 12) {
                        Toggle(item.name, isOn: Binding(
                            get: { model.selectedDeveloperIDs.contains(item.id) },
                            set: { _ in model.toggleDeveloperItem(item) }
                        ))
                        .toggleStyle(.checkbox)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.kind).font(.caption.weight(.medium))
                            Text(item.url.path).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                            Text(item.explanation).font(.caption2).foregroundStyle(item.isAdvanced ? .orange : .secondary)
                        }
                        Spacer()
                        Text(item.bytes.formattedSize).font(.callout.monospacedDigit())
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.inset)
            }
            Spacer(minLength: 0)
        }
        .padding(28)
    }
}

struct DownloadsView: View {
    @Bindable var model: StorageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            pageHeader("Downloads analyzer", subtitle: "Find large installers and archives in your Downloads folder.")
            HStack {
                Button {
                    Task { await model.scanDownloads() }
                } label: {
                    Label("Analyze Downloads", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isScanning)
                if !model.downloadItems.isEmpty {
                    Button("Select none") { model.selectedDownloadIDs.removeAll() }
                    Spacer()
                    Text("\(model.selectedDownloadBytes.formattedSize) selected").foregroundStyle(.secondary)
                    Button("Review cleanup") { model.showDownloadsConfirmation = true }
                        .buttonStyle(.bordered)
                        .disabled(model.selectedDownloadIDs.isEmpty)
                }
            }
            Text("Only top-level files in Downloads are listed. Review each item; files are never selected automatically.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if model.isScanning {
                ProgressView()
                Text(model.scanStatus).foregroundStyle(.secondary)
            } else if model.downloadItems.isEmpty {
                ContentUnavailableView("No Downloads scan yet", systemImage: "arrow.down.circle", description: Text("Run an analysis to find large installers and archives."))
            } else {
                List(model.downloadItems) { item in
                    HStack(spacing: 12) {
                        Toggle(item.url.lastPathComponent, isOn: Binding(
                            get: { model.selectedDownloadIDs.contains(item.id) },
                            set: { _ in model.toggleDownload(item) }
                        ))
                        .toggleStyle(.checkbox)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(item.kind) · \(item.modified.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(item.url.path).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(item.bytes.formattedSize).font(.callout.monospacedDigit())
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.inset)
            }
            Spacer(minLength: 0)
        }
        .padding(28)
    }
}

struct HistoryView: View {
    @Bindable var model: StorageModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            pageHeader("Cleanup history", subtitle: "A local record of actions taken by Orcta Clean.")
            if model.history.isEmpty {
                ContentUnavailableView("No cleanup activity", systemImage: "clock.arrow.circlepath", description: Text("Completed cleanup operations will appear here."))
            } else {
                List(model.history) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        Label(entry.message, systemImage: entry.symbol)
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
        }
        .padding(28)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        GroupBox {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol).font(.title3).foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(.callout).foregroundStyle(.secondary)
                    Text(value).font(.title2.bold()).monospacedDigit()
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 6)
        }
    }
}

func pageHeader(_ title: String, subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title).font(.largeTitle.bold())
        Text(subtitle).font(.callout).foregroundStyle(.secondary)
    }
}

@MainActor
@Observable
final class StorageModel {
    var capacity: Int64 = 0
    var available: Int64 = 0
    var used: Int64 { max(0, capacity - available) }
    var isScanning = false
    var progress = 0.0
    var scanStatus = ""
    var report: ScanReport?
    var cacheItems: [CacheItem] = []
    var selectedCacheIDs = Set<UUID>()
    var developerItems: [DeveloperItem] = []
    var selectedDeveloperIDs = Set<String>()
    var downloadItems: [DownloadItem] = []
    var selectedDownloadIDs = Set<UUID>()
    var showCleanupConfirmation = false
    var showDeveloperConfirmation = false
    var showDownloadsConfirmation = false
    var history: [HistoryEntry] = []
    private var scanTask: Task<Void, Never>?
    private var scanCancellation: ScanCancellation?
    private let historyKey = "OrctaClean.history.v1"

    var selectedCacheBytes: Int64 {
        cacheItems.filter { selectedCacheIDs.contains($0.id) }.reduce(0) { $0 + $1.bytes }
    }
    var selectedDeveloperBytes: Int64 {
        developerItems.filter { selectedDeveloperIDs.contains($0.id) }.reduce(0) { $0 + $1.bytes }
    }
    var selectedDownloadBytes: Int64 {
        downloadItems.filter { selectedDownloadIDs.contains($0.id) }.reduce(0) { $0 + $1.bytes }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let saved = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            history = saved
        }
        refreshVolume()
    }

    private func record(_ message: String, symbol: String = "checkmark.circle") {
        history.insert(HistoryEntry(message: message, symbol: symbol), at: 0)
        if history.count > 500 { history = Array(history.prefix(500)) }
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    func refreshVolume() {
        do {
            let values = try URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
            capacity = Int64(values.volumeTotalCapacity ?? 0)
            if let important = values.volumeAvailableCapacityForImportantUsage {
                available = important
            } else {
                available = Int64(values.volumeAvailableCapacity ?? 0)
            }
        } catch {
            scanStatus = "Could not read volume capacity: \(error.localizedDescription)"
        }
    }

    func chooseAndScan() async {
        let panel = NSOpenPanel()
        panel.title = "Choose a folder to scan"
        panel.message = "Orcta Clean will only inspect the folder you select."
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        await scan(url)
    }

    func scan(_ root: URL) async {
        cancelScan()
        isScanning = true
        progress = 0
        scanStatus = "Preparing scan…"
        let cancellation = ScanCancellation()
        scanCancellation = cancellation
        scanTask = Task { [weak self] in
            let result = await Task.detached(priority: .utility) {
                FileScanner.scan(root: root, cancellation: cancellation)
            }.value
            guard let self else { return }
            if cancellation.isCancelled {
                self.isScanning = false
                self.scanStatus = "Scan cancelled"
                return
            }
            self.report = result
            self.isScanning = false
            self.progress = 1
            self.scanStatus = result.errorMessage ?? "Scan complete"
            self.record("Scanned \(root.path): \(result.filesScanned.formatted()) files, \(result.directoriesScanned.formatted()) folders", symbol: "magnifyingglass")
        }
        await scanTask?.value
    }

    func cancelScan() {
        scanCancellation?.cancel()
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        scanStatus = "Scan cancelled"
    }

    func scanCaches() async {
        let root = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Caches", isDirectory: true)
        isScanning = true
        scanStatus = "Measuring user cache folders…"
        let items = await Task.detached(priority: .utility) {
            FileScanner.cacheFolders(in: root)
        }.value
        cacheItems = items
        selectedCacheIDs.removeAll()
        isScanning = false
        scanStatus = "Found \(items.count) cache folders"
        record("Measured \(items.count) application cache folders", symbol: "sparkles")
    }

    func scanDeveloperData() async {
        isScanning = true
        scanStatus = "Measuring developer data…"
        let home = FileManager.default.homeDirectoryForCurrentUser
        let items = await Task.detached(priority: .utility) {
            FileScanner.developerData(in: home)
        }.value
        developerItems = items
        selectedDeveloperIDs.removeAll()
        isScanning = false
        scanStatus = "Found \(items.count) developer cleanup candidates"
        record("Measured \(items.count) developer cleanup candidates", symbol: "hammer")
    }

    func scanDownloads() async {
        isScanning = true
        scanStatus = "Analyzing Downloads…"
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads", isDirectory: true)
        let items = await Task.detached(priority: .utility) {
            FileScanner.downloads(in: root)
        }.value
        downloadItems = items
        selectedDownloadIDs.removeAll()
        isScanning = false
        scanStatus = "Found \(items.count) large files and installers"
        record("Analyzed Downloads: found \(items.count) candidates", symbol: "arrow.down.circle")
    }

    func toggleCache(_ item: CacheItem) {
        if selectedCacheIDs.contains(item.id) {
            selectedCacheIDs.remove(item.id)
        } else {
            selectedCacheIDs.insert(item.id)
        }
    }

    func toggleDeveloperItem(_ item: DeveloperItem) {
        if selectedDeveloperIDs.contains(item.id) {
            selectedDeveloperIDs.remove(item.id)
        } else {
            selectedDeveloperIDs.insert(item.id)
        }
    }

    func toggleDownload(_ item: DownloadItem) {
        if selectedDownloadIDs.contains(item.id) {
            selectedDownloadIDs.remove(item.id)
        } else {
            selectedDownloadIDs.insert(item.id)
        }
    }

    func trashSelectedCaches() async {
        let selected = cacheItems.filter { selectedCacheIDs.contains($0.id) }
        guard !selected.isEmpty else { return }
        var removed: [UUID] = []
        var failures: [String] = []

        for item in selected {
            do {
                try FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
                removed.append(item.id)
                record("Moved cache \(item.url.lastPathComponent) (\(item.bytes.formattedSize)) to Trash")
            } catch {
                failures.append("\(item.url.lastPathComponent): \(error.localizedDescription)")
            }
        }

        cacheItems.removeAll { removed.contains($0.id) }
        selectedCacheIDs.removeAll()
        refreshVolume()
        if !failures.isEmpty {
            record("Some cache items could not be moved to Trash: \(failures.joined(separator: "; "))", symbol: "exclamationmark.triangle")
        }
    }

    func trashSelectedDeveloperItems() async {
        let selected = developerItems.filter { selectedDeveloperIDs.contains($0.id) }
        guard !selected.isEmpty else { return }
        var removed = Set<String>()
        var failures: [String] = []
        for item in selected {
            do {
                try FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
                removed.insert(item.id)
                record("Moved \(item.kind) \(item.name) (\(item.bytes.formattedSize)) to Trash")
            } catch {
                failures.append("\(item.name): \(error.localizedDescription)")
            }
        }
        developerItems.removeAll { removed.contains($0.id) }
        selectedDeveloperIDs.removeAll()
        refreshVolume()
        if !failures.isEmpty {
            record("Some developer items could not be moved to Trash: \(failures.joined(separator: "; "))", symbol: "exclamationmark.triangle")
        }
    }

    func trashSelectedDownloads() async {
        let selected = downloadItems.filter { selectedDownloadIDs.contains($0.id) }
        guard !selected.isEmpty else { return }
        var removed = Set<UUID>()
        var failures: [String] = []
        for item in selected {
            do {
                try FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
                removed.insert(item.id)
                record("Moved Download \(item.url.lastPathComponent) (\(item.bytes.formattedSize)) to Trash")
            } catch {
                failures.append("\(item.url.lastPathComponent): \(error.localizedDescription)")
            }
        }
        downloadItems.removeAll { removed.contains($0.id) }
        selectedDownloadIDs.removeAll()
        refreshVolume()
        if !failures.isEmpty {
            record("Some Downloads items could not be moved to Trash: \(failures.joined(separator: "; "))", symbol: "exclamationmark.triangle")
        }
    }
}

struct ScanItem: Identifiable {
    let id: String
    let url: URL
    let bytes: Int64
    let isDirectory: Bool
}

struct CacheItem: Identifiable {
    let id: UUID
    let url: URL
    let bytes: Int64
    let modified: Date
    var name: String { url.lastPathComponent }
}

struct DeveloperItem: Identifiable {
    let id: String
    let url: URL
    let bytes: Int64
    let kind: String
    let explanation: String
    let isAdvanced: Bool
    var name: String { url.lastPathComponent }
}

struct DownloadItem: Identifiable {
    let id: UUID
    let url: URL
    let bytes: Int64
    let modified: Date
    let kind: String
}

struct HistoryEntry: Codable, Identifiable {
    let id: UUID
    let date: Date
    let message: String
    let symbol: String

    init(message: String, symbol: String) {
        self.id = UUID()
        self.date = Date()
        self.message = message
        self.symbol = symbol
    }
}

struct ScanReport {
    let root: URL
    let filesScanned: Int
    let directoriesScanned: Int
    let largestDirectories: [ScanItem]
    let largeFiles: [ScanItem]
    let errorMessage: String?
}

enum FileScanner {
    static let largeFileThreshold: Int64 = 100 * 1024 * 1024
    static let resourceKeys: Set<URLResourceKey> = [
        .isDirectoryKey, .isSymbolicLinkKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey,
        .fileSizeKey, .contentModificationDateKey, .isRegularFileKey
    ]

    static func scan(root: URL, cancellation: ScanCancellation) -> ScanReport {
        let manager = FileManager.default
        let root = root.standardizedFileURL
        guard let enumerator = manager.enumerator(
            at: root,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [],
            errorHandler: { _, _ in
                return true
            }
        ) else {
            return ScanReport(root: root, filesScanned: 0, directoriesScanned: 0, largestDirectories: [], largeFiles: [], errorMessage: "Could not open the selected folder.")
        }

        var files = 0
        var directories = 0
        var childSizes: [String: (url: URL, bytes: Int64)] = [:]
        var largeFiles: [ScanItem] = []
        let rootDepth = root.pathComponents.count

        while let url = enumerator.nextObject() as? URL {
            if cancellation.isCancelled { break }
            do {
                let values = try url.resourceValues(forKeys: resourceKeys)
                if values.isSymbolicLink == true { enumerator.skipDescendants(); continue }
                if values.isDirectory == true {
                    directories += 1
                    continue
                }
                guard values.isRegularFile != false else { continue }
                files += 1
                let bytes = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
                guard bytes >= 0 else { continue }

                let relativeComponents = Array(url.standardizedFileURL.pathComponents.dropFirst(rootDepth))
                if let first = relativeComponents.first {
                    let childURL = root.appendingPathComponent(first, isDirectory: true)
                    let existing = childSizes[first]?.bytes ?? 0
                    childSizes[first] = (childURL, existing + bytes)
                }
                if bytes >= largeFileThreshold {
                    largeFiles.append(ScanItem(id: url.path, url: url, bytes: bytes, isDirectory: false))
                }
            } catch {
                continue
            }
        }

        let folderItems = childSizes.map { name, value in
            ScanItem(id: value.url.path, url: value.url, bytes: value.bytes, isDirectory: true)
        }.sorted { $0.bytes > $1.bytes }
        return ScanReport(
            root: root,
            filesScanned: files,
            directoriesScanned: directories,
            largestDirectories: Array(folderItems.prefix(30)),
            largeFiles: Array(largeFiles.sorted { $0.bytes > $1.bytes }.prefix(100)),
            errorMessage: cancellation.isCancelled ? "Scan cancelled" : nil
        )
    }

    static func cacheFolders(in root: URL) -> [CacheItem] {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return contents.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey]),
                  values.isDirectory == true else { return nil }
            let bytes = directorySize(url)
            guard bytes > 0 else { return nil }
            return CacheItem(id: UUID(), url: url, bytes: bytes, modified: values.contentModificationDate ?? .distantPast)
        }.sorted { $0.bytes > $1.bytes }
    }

    static func developerData(in home: URL) -> [DeveloperItem] {
        var result: [DeveloperItem] = []
        let avdRoot = home.appendingPathComponent(".android/avd", isDirectory: true)
        if let avds = try? FileManager.default.contentsOfDirectory(
            at: avdRoot,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for url in avds where url.pathExtension == "avd" {
                let bytes = directorySize(url)
                if bytes > 0 {
                    result.append(DeveloperItem(
                        id: url.path,
                        url: url,
                        bytes: bytes,
                        kind: "Android emulator · Advanced",
                        explanation: "Contains emulator data and saved state. Removing it deletes that virtual device's state.",
                        isAdvanced: true
                    ))
                }
            }
        }

        let candidates: [(String, String, Bool)] = [
            (".gradle/caches", "Gradle build cache", false),
            (".gradle/wrapper/dists", "Gradle distributions", true),
            ("Library/Developer/Xcode/DerivedData", "Xcode DerivedData", false)
        ]
        for (relativePath, kind, isAdvanced) in candidates {
            let url = home.appendingPathComponent(relativePath, isDirectory: true)
            let bytes = directorySize(url)
            guard bytes > 0 else { continue }
            let explanation: String
            if relativePath == ".gradle/caches" {
                explanation = "Rebuildable dependency/build cache; builds may re-download dependencies."
            } else if relativePath == ".gradle/wrapper/dists" {
                explanation = "Downloaded Gradle versions; projects may download required versions again."
            } else {
                explanation = "Generated Xcode build data; Xcode can recreate it, but the next build may be slower."
            }
            result.append(DeveloperItem(
                id: url.path,
                url: url,
                bytes: bytes,
                kind: isAdvanced ? "\(kind) · Review" : kind,
                explanation: explanation,
                isAdvanced: isAdvanced
            ))
        }
        return result.sorted { $0.bytes > $1.bytes }
    }

    static func downloads(in root: URL) -> [DownloadItem] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [
                .isDirectoryKey, .isSymbolicLinkKey, .isRegularFileKey,
                .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey,
                .contentModificationDateKey
            ],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        let installerExtensions: Set<String> = ["dmg", "pkg", "zip", "tar", "tgz", "gz", "7z", "rar", "iso", "xz", "bz2"]
        return urls.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: [
                .isDirectoryKey, .isSymbolicLinkKey, .isRegularFileKey,
                .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey,
                .contentModificationDateKey
            ]), values.isSymbolicLink != true else { return nil }
            let ext = url.pathExtension.lowercased()
            let isAppBundle = values.isDirectory == true && ext == "app"
            let isInstallerOrArchive = installerExtensions.contains(ext) || isAppBundle
            let bytes: Int64
            if values.isDirectory == true {
                guard isAppBundle else { return nil }
                bytes = directorySize(url)
            } else {
                guard values.isRegularFile != false else { return nil }
                bytes = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
            }
            guard bytes > 0, isInstallerOrArchive || bytes >= largeFileThreshold else { return nil }
            let kind = isAppBundle ? "App bundle" : installerExtensions.contains(ext) ? "\(ext.uppercased()) installer/archive" : "Large file"
            return DownloadItem(
                id: UUID(),
                url: url,
                bytes: bytes,
                modified: values.contentModificationDate ?? .distantPast,
                kind: kind
            )
        }.sorted { $0.bytes > $1.bytes }
    }

    private static func directorySize(_ root: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey],
            options: [],
            errorHandler: { _, _ in true }
        ) else { return 0 }
        var total: Int64 = 0
        while let url = enumerator.nextObject() as? URL {
            if Task.isCancelled { break }
            guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey]) else { continue }
            if values.isSymbolicLink == true {
                enumerator.skipDescendants()
                continue
            }
            if values.isDirectory != true {
                total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
            }
        }
        return total
    }
}

final class ScanCancellation: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    func cancel() {
        lock.lock()
        cancelled = true
        lock.unlock()
    }
}

extension Int64 {
    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}
