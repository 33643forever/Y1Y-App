import AppKit
import XCTest
@testable import Y1Y

@MainActor
final class PanelGeometryAndSessionTests: XCTestCase {
    func testSizeUsesMinimumAndFiveTimesMaximum() {
        let service = PanelGeometryService()
        let largeScreen = CGRect(x: 0, y: 0, width: 4_000, height: 3_000)

        XCTAssertEqual(
            service.constrainedSize(
                ResponsePanelSize(width: 10, height: 20),
                visibleFrame: largeScreen
            ),
            .defaultSize
        )
        XCTAssertEqual(
            service.constrainedSize(
                ResponsePanelSize(width: 9_000, height: 9_000),
                visibleFrame: largeScreen
            ),
            PanelGeometryService.theoreticalMaximumSize
        )
        XCTAssertEqual(
            PanelGeometryService.theoreticalMaximumSize.width,
            PanelGeometryService.minimumSize.width * 5
        )
        XCTAssertEqual(
            PanelGeometryService.theoreticalMaximumSize.height,
            PanelGeometryService.minimumSize.height * 5
        )
    }

    func testSizeAndPositionStayInsideVisibleFrame() {
        let service = PanelGeometryService()
        let visibleFrame = CGRect(x: 100, y: 80, width: 900, height: 650)
        let requests = [
            CGRect(x: -900, y: -900, width: 100, height: 100),
            CGRect(x: 2_000, y: 2_000, width: 2_000, height: 2_000),
            CGRect(
                x: CGFloat.infinity,
                y: CGFloat.nan,
                width: CGFloat.infinity,
                height: CGFloat.nan
            )
        ]

        for request in requests {
            let result = service.constrainedFrame(
                request,
                to: visibleFrame
            )
            XCTAssertTrue(visibleFrame.contains(result))
            XCTAssertTrue(result.width.isFinite)
            XCTAssertTrue(result.height.isFinite)
        }
    }

    func testBestScreenUsesLargestIntersection() {
        let service = PanelGeometryService()
        let screens = [
            CGRect(x: 0, y: 0, width: 1_000, height: 800),
            CGRect(x: 1_000, y: 0, width: 1_200, height: 900)
        ]
        let mostlySecondScreen = CGRect(
            x: 900,
            y: 100,
            width: 700,
            height: 500
        )

        XCTAssertEqual(
            service.primaryScreenIndex(
                for: mostlySecondScreen,
                visibleFrames: screens
            ),
            1
        )
        XCTAssertTrue(
            screens[1].contains(
                service.constrainedFrame(
                    mostlySecondScreen,
                    toBestVisibleFrame: screens
                )
            )
        )
    }

    func testPromptFrameAtScreenEdgeKeepsItsWidthAndHeight() {
        let screen = CGRect(x: 0, y: 0, width: 900, height: 700)
        let requested = CGRect(x: 750, y: 550, width: 210, height: 244)
        let expected = CGRect(x: 690, y: 456, width: 210, height: 244)

        XCTAssertEqual(
            PanelGeometryService().positionedFrame(requested, inside: screen),
            expected
        )
        XCTAssertEqual(
            PanelCascadePlacementService().nextFrame(
                requestedFrame: requested,
                existingFrames: [],
                visibleFrame: screen
            ),
            expected
        )
    }

    func testCascadeProducesDistinctVisibleOriginsAndTerminatesWhenDense() {
        let service = PanelCascadePlacementService()
        let visibleFrame = CGRect(x: 0, y: 0, width: 900, height: 700)
        let requestedFrame = CGRect(x: 300, y: 300, width: 280, height: 220)
        var frames: [CGRect] = []

        for _ in 0..<12 {
            let next = service.nextFrame(
                requestedFrame: requestedFrame,
                existingFrames: frames,
                visibleFrame: visibleFrame
            )
            XCTAssertTrue(visibleFrame.contains(next))
            XCTAssertFalse(frames.contains { $0.origin == next.origin })
            frames.append(next)
        }

        let onlyFrame = CGRect(x: 0, y: 0, width: 280, height: 220)
        XCTAssertEqual(
            service.nextFrame(
                requestedFrame: onlyFrame,
                existingFrames: Array(repeating: onlyFrame, count: 100),
                visibleFrame: onlyFrame
            ),
            onlyFrame
        )
    }

    func testSessionsKeepStateAndCancellationIndependent() {
        let firstService = AIService()
        let secondService = AIService()
        let first = PanelSession(
            selectedText: "first",
            aiService: firstService
        )
        let second = PanelSession(
            selectedText: "second",
            aiService: secondService
        )

        firstService.responseText = "first response"
        firstService.errorMessage = "first error"
        firstService.isLoading = true
        secondService.responseText = "second response"
        secondService.isLoading = true
        first.pinState = .pinned
        first.transition(to: .response)

        first.close()

        XCTAssertFalse(firstService.isLoading)
        XCTAssertTrue(secondService.isLoading)
        XCTAssertEqual(secondService.responseText, "second response")
        XCTAssertNil(secondService.errorMessage)
        XCTAssertEqual(second.pinState, .unpinned)
        XCTAssertEqual(second.phase, .promptList)
    }

    func testManagerRemovesOnlyClosedSession() {
        let manager = FloatingPanelManager()
        let point = NSEvent.mouseLocation
        let firstID = manager.show(at: point, with: "first")
        let secondID = manager.show(at: point, with: "second")
        defer { manager.closeAll() }

        XCTAssertEqual(manager.activeSessionCount, 2)
        XCTAssertNotEqual(firstID, secondID)
        XCTAssertNotNil(manager.session(id: firstID)?.window)
        XCTAssertNotNil(manager.session(id: secondID)?.window)

        manager.close(id: firstID)

        XCTAssertEqual(manager.activeSessionCount, 1)
        XCTAssertNil(manager.session(id: firstID))
        XCTAssertNotNil(manager.session(id: secondID))
        XCTAssertTrue(manager.session(id: secondID)?.window?.isVisible == true)
    }

    func testWindowMoveKeepsCompactPanelAtItsNewPosition() async throws {
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        let manager = FloatingPanelManager()
        let id = manager.show(at: NSPoint(x: screen.midX, y: screen.midY), with: "selection")
        defer { manager.closeAll() }

        let panel = try XCTUnwrap(manager.session(id: id)?.window)
        let originalFrame = panel.frame
        XCTAssertEqual(originalFrame.width, 210)
        let destination = NSPoint(x: originalFrame.minX + 36, y: originalFrame.minY + 24)
        panel.setFrameOrigin(destination)
        try await Task.sleep(for: .milliseconds(250))

        XCTAssertTrue(panel.isVisible)
        XCTAssertEqual(panel.frame.origin, destination)
        XCTAssertEqual(panel.frame.size, originalFrame.size)
    }

    func testOutsideInteractionDismissesOnlyUnpinnedPanel() throws {
        let manager = FloatingPanelManager()
        let point = NSEvent.mouseLocation
        let unpinnedID = manager.show(at: point, with: "first")
        let pinnedID = manager.show(at: point, with: "second")
        defer { manager.closeAll() }

        let pinned = try XCTUnwrap(manager.session(id: pinnedID))
        pinned.pinState = .pinned
        manager.processOutsideClick()

        XCTAssertNil(manager.session(id: unpinnedID))
        XCTAssertTrue(pinned.window?.isVisible == true)
        XCTAssertEqual(pinned.window?.level, .floating)
    }

    func testBothPanelHeadersMoveTheirActualWindow() async throws {
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        let manager = FloatingPanelManager()
        let id = manager.show(at: NSPoint(x: screen.midX, y: screen.midY + 120), with: "selection")
        defer { manager.closeAll() }
        let session = try XCTUnwrap(manager.session(id: id))
        let panel = try XCTUnwrap(session.window)
        let contentView = try XCTUnwrap(panel.contentView)

        try await Task.sleep(for: .milliseconds(200))
        contentView.layoutSubtreeIfNeeded()
        let compactAreas = dragAreas(in: contentView)
        XCTAssertEqual(compactAreas.count, 2)
        let firstArea = try XCTUnwrap(compactAreas.first)
        try verifyDrag(in: firstArea, moves: panel)

        let responseSession = PanelSession(selectedText: "selection", phase: .response)
        let responseController = FloatingPanelController(session: responseSession)
        responseController.show(at: NSPoint(x: screen.midX, y: screen.midY + 120))
        defer { responseController.close() }

        try await Task.sleep(for: .milliseconds(400))
        let responsePanel = try XCTUnwrap(responseSession.window)
        let responseContent = try XCTUnwrap(responsePanel.contentView)
        responseContent.layoutSubtreeIfNeeded()
        XCTAssertTrue(responsePanel.styleMask.contains(.resizable))
        let hostedAreas = dragAreas(in: responseContent)
        let responseAreas = hostedAreas.filter { abs($0.bounds.height - 28) < 0.5 }
        XCTAssertEqual(responseAreas.count, 1, "Hosted drag areas: \(hostedAreas.map(\.bounds))")
        let responseArea = try XCTUnwrap(responseAreas.first)
        try verifyDrag(in: responseArea, moves: responsePanel)
    }

    private func dragAreas(in view: NSView) -> [WindowDragArea.DragView] {
        if let area = view as? WindowDragArea.DragView { return [area] }
        return view.subviews.flatMap(dragAreas(in:))
    }

    private func verifyDrag(in area: WindowDragArea.DragView, moves panel: NSWindow) throws {
        XCTAssertGreaterThanOrEqual(area.bounds.width, 12)
        XCTAssertGreaterThanOrEqual(area.bounds.height, 20)
        let origin = panel.frame.origin
        let center = NSPoint(x: area.bounds.midX, y: area.bounds.midY)
        let start = area.convert(center, to: nil)
        let offset = NSPoint(x: 36, y: 25)
        let shifted = NSPoint(x: start.x + offset.x, y: start.y + offset.y)

        area.mouseDown(with: try mouseEvent(.leftMouseDown, at: start, in: panel))
        area.mouseDragged(with: try mouseEvent(.leftMouseDragged, at: shifted, in: panel))
        area.mouseUp(with: try mouseEvent(.leftMouseUp, at: start, in: panel))

        XCTAssertEqual(panel.frame.origin, NSPoint(x: origin.x + offset.x, y: origin.y + offset.y))
    }

    private func mouseEvent(
        _ type: NSEvent.EventType,
        at point: NSPoint,
        in panel: NSWindow
    ) throws -> NSEvent {
        try XCTUnwrap(NSEvent.mouseEvent(
            with: type,
            location: point,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: panel.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        ))
    }
}
