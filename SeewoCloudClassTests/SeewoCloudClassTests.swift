import XCTest
@testable import SeewoCloudClass

@MainActor
final class SeewoCloudClassTests: XCTestCase {
    func testSeedDataIsComplete() {
        let snap = AppStore.seed()
        XCTAssertFalse(snap.students.isEmpty)
        XCTAssertEqual(snap.lessons.count, 30) // 5 天 × 6 节
        XCTAssertFalse(snap.devices.isEmpty)
    }

    func testLeaveApprovalMarksStudentOnLeave() {
        let store = AppStore()
        store.resetDemoData()
        guard let pending = store.pendingLeaves.first else { return XCTFail("seed 应有待审批请假") }
        store.decideLeave(pending, approved: true)
        XCTAssertEqual(store.students.first { $0.name == pending.studentName }?.attendance, .leave)
    }

    func testEvaluationChangesPoints() {
        let store = AppStore()
        store.resetDemoData()
        let student = store.students[0]
        store.evaluate(student, delta: 3, reason: "测试")
        XCTAssertEqual(store.students[0].points, student.points + 3)
    }
}
