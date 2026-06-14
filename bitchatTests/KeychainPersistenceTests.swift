import XCTest
@testable import bitchat

final class KeychainPersistenceTests: XCTestCase {
    let channelA = "chan.A"
    let channelB = "chan.B"

    override func tearDown() {
        // Clean up any saved passwords
        _ = KeychainManager.deleteChannelPassword(channel: channelA)
        _ = KeychainManager.deleteChannelPassword(channel: channelB)
        super.tearDown()
    }

    // 28) Save and retrieve a channel password.
    func testSaveAndRetrieveChannelPassword() {
        let pwd = "remember-me"
        XCTAssertTrue(KeychainManager.saveChannelPassword(channel: channelA, password: pwd))
        XCTAssertEqual(KeychainManager.getChannelPassword(channel: channelA), pwd)
    }

    // 29) Delete a channel password.
    func testDeleteChannelPassword() {
        let pwd = "temp"
        XCTAssertTrue(KeychainManager.saveChannelPassword(channel: channelA, password: pwd))
        XCTAssertTrue(KeychainManager.deleteChannelPassword(channel: channelA))
        XCTAssertNil(KeychainManager.getChannelPassword(channel: channelA))
    }

    // 30) Save two distinct passwords and retrieve each.
    func testMultipleChannelPasswordsIsolation() {
        let pwdA = "alpha"
        let pwdB = "beta"
        XCTAssertTrue(KeychainManager.saveChannelPassword(channel: channelA, password: pwdA))
        XCTAssertTrue(KeychainManager.saveChannelPassword(channel: channelB, password: pwdB))
        XCTAssertEqual(KeychainManager.getChannelPassword(channel: channelA), pwdA)
        XCTAssertEqual(KeychainManager.getChannelPassword(channel: channelB), pwdB)
    }
}
