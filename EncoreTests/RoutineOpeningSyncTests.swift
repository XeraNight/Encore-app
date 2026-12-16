import Testing
import Foundation
import SwiftData
@testable import Encore

/// What a routine takes from the cloud when it opens: the newer version, a routine that came down empty, and the
/// figures this iPhone lacks even when its own version looks newer (opened offline first, given a figure there).
struct RoutineOpeningSyncTests {
    private let earlier = Date(timeIntervalSince1970: 1_800_000_000)
    private let later = Date(timeIntervalSince1970: 1_800_001_000)
    private let a = UUID(), b = UUID(), c = UUID()

    @Test func aNewerCloudVersionWins() {
        let plan = SupabaseSyncManager.openingPlan(cloudUpdatedAt: later, localUpdatedAt: earlier, localFigureIds: [a], cloudFigureIds: [a, b])
        #expect(plan.adoptsCloud && plan.reconcilesFigures)
    }

    @Test func aRoutineThatCameDownWithoutFiguresGetsThem() {
        // Same date (the list brought the cloud's), no figures here: the date alone would keep it empty.
        let plan = SupabaseSyncManager.openingPlan(cloudUpdatedAt: earlier, localUpdatedAt: earlier, localFigureIds: [], cloudFigureIds: [a, b])
        #expect(plan.adoptsCloud && plan.reconcilesFigures)
    }

    @Test func aFigureAddedOfflineDoesNotKeepTheRestOfTheCloudAway() {
        // This iPhone looks newer (a figure was added offline before the first open), the cloud has two it lacks.
        let plan = SupabaseSyncManager.openingPlan(cloudUpdatedAt: earlier, localUpdatedAt: later, localFigureIds: [c], cloudFigureIds: [a, b, c])
        #expect(!plan.adoptsCloud)
        #expect(plan.reconcilesFigures)
    }

    @Test func nothingChangesWhenBothHoldTheSameFigures() {
        let plan = SupabaseSyncManager.openingPlan(cloudUpdatedAt: earlier, localUpdatedAt: later, localFigureIds: [a, b], cloudFigureIds: [b, a])
        #expect(!plan.adoptsCloud && !plan.reconcilesFigures)
    }

    @Test func anEmptyCloudAnswerTakesNothingFromThisIPhone() {
        let plan = SupabaseSyncManager.openingPlan(cloudUpdatedAt: earlier, localUpdatedAt: later, localFigureIds: [a, b], cloudFigureIds: [])
        #expect(!plan.adoptsCloud && !plan.reconcilesFigures)
    }
}

/// The figures a routine takes from the server, on opening and in the list's pull: a routine that came down without
/// them gets them, and an empty answer takes nothing away.
@MainActor
struct RoutineFigureMergeTests {
    private func makeContext() throws -> (ModelContainer, ModelContext) {
        let schema = Schema([Routine.self, CanvasNode.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        return (container, container.mainContext)
    }

    private func row(_ id: UUID, of routine: Routine, name: String, order: Int) -> DBCanvasNodeRow {
        DBCanvasNodeRow(id: id, routine_id: routine.id, x: 10, y: 20, figure_name: name, rhythm: "SQQ", notes: "",
                        video_path: nil, order_index: order, transition_notes: "")
    }

    @Test func aRoutineThatCameDownEmptyGetsItsFigures() throws {
        let (store, context) = try makeContext()
        defer { withExtendedLifetime(store) {} }
        let routine = Routine(name: "Valčík", danceName: "Waltz", danceCategory: "STT")
        context.insert(routine)
        routine.reconcileNodes(with: [row(UUID(), of: routine, name: "Natural Turn", order: 0),
                                      row(UUID(), of: routine, name: "Whisk", order: 1)], in: context)
        #expect(routine.canvasNodes.count == 2)
        #expect(Set(routine.canvasNodes.map(\.figureName)) == ["Natural Turn", "Whisk"])
    }

    @Test func anEmptyAnswerKeepsTheFiguresHere() throws {
        let (store, context) = try makeContext()
        defer { withExtendedLifetime(store) {} }
        let routine = Routine(name: "Tango", danceName: "Tango", danceCategory: "STT")
        context.insert(routine)
        let node = CanvasNode(x: 0, y: 0, figureName: "Promenade")
        node.routine = routine
        context.insert(node)
        routine.reconcileNodes(with: [], in: context)
        #expect(routine.canvasNodes.map(\.figureName) == ["Promenade"])
    }

    @Test func aFigureGoneFromTheServerLeavesAndAKnownOneIsUpdated() throws {
        let (store, context) = try makeContext()
        defer { withExtendedLifetime(store) {} }
        let routine = Routine(name: "Quickstep", danceName: "Quickstep", danceCategory: "STT")
        context.insert(routine)
        let kept = CanvasNode(x: 0, y: 0, figureName: "Lock")
        let gone = CanvasNode(x: 0, y: 0, figureName: "Chassé")
        for node in [kept, gone] { node.routine = routine; context.insert(node) }
        routine.reconcileNodes(with: [row(kept.id, of: routine, name: "Lock Step", order: 0)], in: context)
        #expect(routine.canvasNodes.map(\.id) == [kept.id])
        #expect(kept.figureName == "Lock Step")
    }
}
