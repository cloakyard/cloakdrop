import AppKit
import SwiftUI
import DownloadModels

/// The main window: a sidebar + content list with a persistent detail panel. The source-list
/// sidebar keeps its system material while the content and detail panes share a quieter content
/// surface, matching Notes. The detail stays open so the layout has a single, left-side collapse
/// affordance.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 208, ideal: 244, max: 300)
        } detail: {
            PersistentInspectorSplitView(visibleDownloads: model.filteredDownloads)
        }
        .sheet(isPresented: $model.isAddSheetPresented) {
            AddDownloadSheet()
        }
        .sheet(isPresented: $model.isBatchSheetPresented) {
            BatchAddSheet()
        }
        .sheet(item: $model.pendingDownloadRepair) { download in
            DownloadRepairSheet(download: download)
        }
        .sheet(isPresented: $model.isPlaylistSheetPresented) { PlaylistImportSheet() }
        .alert("Couldn’t Change Download", isPresented: Binding(
            get: { model.downloadOperationError != nil },
            set: { if !$0 { model.downloadOperationError = nil } }
        )) {
            Button("OK") { model.downloadOperationError = nil }
        } message: {
            Text(model.downloadOperationError ?? "")
        }
        // A streaming manifest resolved into renditions — pick a quality before the grab is queued.
        .sheet(item: $model.pendingMediaSelection) { selection in
            MediaPickerSheet(selection: selection)
        }
        // One bottom toast slot: the "reading video" indicator, or the extraction error (which is
        // already localized by `friendlyExtractionMessage`). A single slot means the two can never
        // stack on top of each other; the error takes precedence when both would show.
        .overlay(alignment: .bottom) {
            if let error = model.mediaExtractionError {
                toast {
                    Label {
                        Text(error)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
            } else if !model.movingDownloadIDs.isEmpty {
                toast { ProgressView("Moving download…").controlSize(.small) }
            } else if model.isResolvingMedia {
                toast { Label("Reading video…", systemImage: "sparkles.tv") }
            }
        }
        .animation(reduceMotion ? nil : .default, value: model.isResolvingMedia)
        .animation(reduceMotion ? nil : .default, value: model.mediaExtractionError)
        .disabled(!model.isNetworkReady)
        .overlay {
            if !model.isNetworkReady {
                if let error = model.startupError {
                    ContentUnavailableView {
                        Label("Startup", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Try Again") { model.retryBootstrap() }
                    }
                } else {
                    ProgressView()
                }
            }
        }
        // A download for the same URL already exists — confirm before adding a duplicate. Fires for
        // every intake path (sheet, batch, drop, clipboard, browser/`cloakdrop://` capture). The
        // buttons drive the FIFO, so the isPresented setter is intentionally a no-op.
        .alert(
            "Download Again?",
            isPresented: Binding(get: { model.currentDuplicateAdd != nil }, set: { _ in }),
            presenting: model.currentDuplicateAdd
        ) { duplicate in
            Button("Download Again") { model.confirmDuplicateAdd() }
            if duplicate.existingIsOnDisk {
                Button("Reveal in Finder") { model.revealExistingDuplicate() }
            }
            Button("Cancel", role: .cancel) { model.cancelDuplicateAdd() }
        } message: { duplicate in
            switch duplicate.reason {
            case .sameURL:
                Text("“\(duplicate.existingFileName)” is already in your downloads. Download it again?")
            case .sameETag:
                Text("You already downloaded “\(duplicate.existingFileName)” from this server. Download it again?")
            case .sameContent:
                Text("“\(duplicate.existingFileName)” — same name and size — is already in your downloads. Download it again?")
            }
        }
    }

    /// System glass owns the floating status surface. A rounded rectangle accommodates
    /// multiline errors without the excessive end padding of a tall capsule.
    private func toast(@ViewBuilder content: () -> some View) -> some View {
        content()
            .font(.callout)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .modifier(FloatingChrome(shape: RoundedRectangle(cornerRadius: Design.cardRadius)))
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
    }
}

/// A Notes-style content/detail pair whose detail pane is part of the permanent window layout.
/// SwiftUI's `inspector` can still be collapsed by dragging its divider to the trailing edge even
/// when `isPresented` is always true. Keeping the detail in this bounded split prevents that hidden
/// state altogether while preserving a small, useful resize range.
private struct PersistentInspectorSplitView: View {
    let visibleDownloads: [Download]

    private static let minimumWidth = 300.0
    private static let idealWidth = 320.0
    private static let maximumWidth = 360.0

    @Environment(\.displayScale) private var displayScale
    @AppStorage("mainInspectorWidth") private var storedWidth = Self.idealWidth

    private var inspectorWidth: CGFloat {
        CGFloat(storedWidth.clamped(to: Self.minimumWidth...Self.maximumWidth))
    }

    var body: some View {
        HStack(spacing: 0) {
            DownloadListView(visibleDownloads: visibleDownloads)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            InspectorDivider(
                width: $storedWidth,
                range: Self.minimumWidth...Self.maximumWidth
            )

            InspectorView(hasVisibleDownloads: !visibleDownloads.isEmpty)
                .frame(width: inspectorWidth)
                .background(Color(nsColor: .textBackgroundColor))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .top, spacing: 0) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(height: 1 / displayScale)
        }
        .onAppear { storedWidth = Double(inspectorWidth) }
    }
}

/// A one-pixel separator with a forgiving invisible hit target. A geometry container respects the
/// unified title bar's safe area, so the line and resize target start below toolbar controls
/// (notably the search field). Matching the toolbar hairline at the current display scale keeps the
/// two boundaries visually continuous. The drag origin is captured once per gesture so repeated
/// updates remain stable, and every input path clamps to the same bounds.
private struct InspectorDivider: View {
    @Environment(\.displayScale) private var displayScale
    @Binding var width: Double
    let range: ClosedRange<Double>

    @State private var dragOrigin: Double?

    var body: some View {
        GeometryReader { _ in
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(maxHeight: .infinity)
                .overlay {
                    ResizeCursorArea(width: $width, range: range)
                        .frame(width: 9)
                        .contentShape(Rectangle())
                        .gesture(resizeGesture)
                }
        }
        .frame(width: 1 / displayScale)
    }

    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let origin = dragOrigin ?? width
                dragOrigin = origin
                width = (origin - value.translation.width).clamped(to: range)
            }
            .onEnded { _ in dragOrigin = nil }
    }
}

/// Registers AppKit's native horizontal-resize cursor without balancing a manual cursor stack.
private struct ResizeCursorArea: NSViewRepresentable {
    @Binding var width: Double
    let range: ClosedRange<Double>

    func makeNSView(context: Context) -> CursorView {
        let view = CursorView()
        view.setAccessibilityElement(true)
        view.setAccessibilityRole(.slider)
        view.setAccessibilityLabel(String(localized: "Details"))
        return view
    }

    func updateNSView(_ nsView: CursorView, context: Context) {
        nsView.setAccessibilityMinValue(NSNumber(value: range.lowerBound))
        nsView.setAccessibilityMaxValue(NSNumber(value: range.upperBound))
        nsView.setAccessibilityValue(NSNumber(value: width))
        nsView.onAdjust = { delta in
            width = (width + delta).clamped(to: range)
        }
    }

    final class CursorView: NSView {
        var onAdjust: ((Double) -> Void)?

        override func resetCursorRects() {
            super.resetCursorRects()
            addCursorRect(bounds, cursor: .resizeLeftRight)
        }

        override func accessibilityPerformIncrement() -> Bool {
            onAdjust?(20)
            return true
        }

        override func accessibilityPerformDecrement() -> Bool {
            onAdjust?(-20)
            return true
        }
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(range.upperBound, max(range.lowerBound, self))
    }
}
