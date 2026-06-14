import XCTest
import CryptoKit
@testable import bitchat

final class ChannelPasswordLoginTests: XCTestCase {
    var vm: ChatViewModel!

    override func setUp() {
        super.setUp()
        // Fresh view model per test
        vm = ChatViewModel()
        // Clear any persisted state that tests might rely on
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys {
            defaults.removeObject(forKey: key)
        }
    }

    override func tearDown() {
        vm = nil
        super.tearDown()
    }

    // Helper to attempt join with password and return success
    @discardableResult
    private func join(_ channel: String, password: String) -> Bool {
        return vm.joinChannel(channel: channel, password: password)
    }

    // 1) Correct password with existing encrypted messages accepts.
    func testCorrectPasswordAcceptsWithExistingEncryptedMessages() {
        let channel = "test.enc"
        let password = "CorrectHorseBatteryStaple!"
        // Precondition: simulate there is encrypted content in the channel by deriving and setting key commitment
        _ = vm.setChannelPassword(channel: channel, password: password)
        // Typically app would refresh messages; here we just ensure join succeeds with same password
        let ok = join(channel, password: password)
        XCTAssertTrue(ok)
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 2) Correct password for empty protected channel yields tentative access and explanatory system message.
    func testCorrectPasswordForEmptyProtectedChannelTentativeAccess() {
        let channel = "empty.enc"
        let password = "letmein"
        // Ensure no messages exist. Do not set any encrypted content.
        // Attempt join should grant tentative access and append system message
        let ok = join(channel, password: password)
        XCTAssertTrue(ok)
        XCTAssertNotNil(vm.channelKeys[channel])
        // Expect a system message to inform tentative access
        let hasSystem = vm.messages.contains { $0.isSystemMessage }
        XCTAssertTrue(hasSystem)
    }

    // 3) Accept after prior wrong attempts.
    func testAcceptAfterPriorWrongAttempts() {
        let channel = "retry.enc"
        let correct = "Pa$$w0rd"
        let wrong = "wrong"
        // First wrong attempts
        XCTAssertFalse(join(channel, password: wrong))
        XCTAssertNil(vm.channelKeys[channel])
        // Then correct
        XCTAssertTrue(join(channel, password: correct))
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 4) Exact case match succeeds (case-sensitive behavior).
    func testCaseSensitiveExactMatchSucceeds() {
        let channel = "case.enc"
        let password = "AbCdEf"
        XCTAssertTrue(join(channel, password: password))
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 5) Special-character password accepted when correct.
    func testSpecialCharacterPasswordAccepted() {
        let channel = "spec.enc"
        let password = "!@#$%^&*()_+{}|:\"<>?[];',./`~"
        XCTAssertTrue(join(channel, password: password))
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 6) Unicode password (e.g., emoji) accepted when correct.
    func testUnicodePasswordAccepted() {
        let channel = "unicode.enc"
        let password = "🔐🙂密码Парольكلمةالسر"
        XCTAssertTrue(join(channel, password: password))
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 7) Very long but correct password accepted.
    func testVeryLongPasswordAccepted() {
        let channel = "long.enc"
        let password = String(repeating: "aZ0$🧪", count: 1000)
        XCTAssertTrue(join(channel, password: password))
        XCTAssertNotNil(vm.channelKeys[channel])
    }

    // 8) Wrong password rejected.
    func testWrongPasswordRejected() {
        let channel = "reject.enc"
        // Set with correct
        _ = vm.setChannelPassword(channel: channel, password: "right")
        // Try wrong
        XCTAssertFalse(join(channel, password: "wrong"))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 9) Empty password rejected for protected channel.
    func testEmptyPasswordRejected() {
        let channel = "emptyPwd.enc"
        _ = vm.setChannelPassword(channel: channel, password: "nonempty")
        XCTAssertFalse(join(channel, password: ""))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 10) Whitespace-only password rejected.
    func testWhitespaceOnlyPasswordRejected() {
        let channel = "ws.enc"
        _ = vm.setChannelPassword(channel: channel, password: "foo")
        XCTAssertFalse(join(channel, password: "   \t\n"))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 11) SQL-like string treated as wrong.
    func testSQLLikePasswordTreatedAsWrong() {
        let channel = "sql.enc"
        _ = vm.setChannelPassword(channel: channel, password: "s3cret")
        XCTAssertFalse(join(channel, password: "' OR 1=1 --"))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 12) Different case treated as wrong when case-sensitive.
    func testDifferentCaseWrongWhenCaseSensitive() {
        let channel = "caseWrong.enc"
        _ = vm.setChannelPassword(channel: channel, password: "CaseSensitive")
        XCTAssertFalse(join(channel, password: "casesensitive"))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 13) Leading/trailing spaces treated as wrong.
    func testLeadingTrailingSpacesWrong() {
        let channel = "spaces.enc"
        _ = vm.setChannelPassword(channel: channel, password: "pass")
        XCTAssertFalse(join(channel, password: " pass "))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 14) Unicode normalization mismatch treated as wrong.
    func testUnicodeNormalizationMismatchWrong() {
        let channel = "norm.enc"
        let composed = "é"              // U+00E9
        let decomposed = "e\u{0301}"   // U+0065 U+0301
        _ = vm.setChannelPassword(channel: channel, password: composed)
        XCTAssertFalse(join(channel, password: decomposed))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 15) Null byte embedded in password treated as wrong.
    func testNullByteInPasswordWrong() {
        let channel = "null.enc"
        _ = vm.setChannelPassword(channel: channel, password: "abc")
        XCTAssertFalse(join(channel, password: "ab\u{0000}c"))
        XCTAssertNil(vm.channelKeys[channel])
    }

    // 16) Different case produces different derived keys.
    func testDifferentCaseProducesDifferentKeys() {
        let channel = "keycase.enc"
        let k1 = vm.deriveChannelKey(password: "Foo", channel: channel)
        let k2 = vm.deriveChannelKey(password: "foo", channel: channel)
        XCTAssertNotEqual(k1, k2)
    }

    // 17) Same case produces identical derived keys across repeated derivations.
    func testSameInputsProduceSameKeys() {
        let channel = "samekey.enc"
        let k1 = vm.deriveChannelKey(password: "Bar", channel: channel)
        let k2 = vm.deriveChannelKey(password: "Bar", channel: channel)
        XCTAssertEqual(k1, k2)
    }

    // 18) Leading/trailing spaces change derived keys (no implicit trim).
    func testTrimmingNotAppliedToKeyDerivation() {
        let channel = "trimkey.enc"
        let k1 = vm.deriveChannelKey(password: "baz", channel: channel)
        let k2 = vm.deriveChannelKey(password: " baz ", channel: channel)
        XCTAssertNotEqual(k1, k2)
    }

    // 19) Unicode normalization differences change derived keys.
    func testUnicodeNormalizationChangesKeys() {
        let channel = "unicodekey.enc"
        let composed = "é"
        let decomposed = "e\u{0301}"
        let k1 = vm.deriveChannelKey(password: composed, channel: channel)
        let k2 = vm.deriveChannelKey(password: decomposed, channel: channel)
        XCTAssertNotEqual(k1, k2)
    }

    // 20) Setting a new channel password updates commitments and key accordingly.
    func testSettingNewChannelPasswordUpdatesKeyCommitment() {
        let channel = "update.enc"
        _ = vm.setChannelPassword(channel: channel, password: "old")
        let oldCommit = vm.channelKeyCommitments[channel]
        _ = vm.setChannelPassword(channel: channel, password: "new")
        let newCommit = vm.channelKeyCommitments[channel]
        XCTAssertNotEqual(oldCommit, newCommit)
    }

    // 21) Identical password for the same channel produces the same key across invocations.
    func testIdenticalPasswordSameKeyAcrossInvocations() {
        let channel = "same.enc"
        let k1 = vm.deriveChannelKey(password: "samePass", channel: channel)
        let k2 = vm.deriveChannelKey(password: "samePass", channel: channel)
        XCTAssertEqual(k1, k2)
    }

    // 22) Tentative access appends explanatory system message.
    func testTentativeAccessAddsSystemMessage() {
        let channel = "tentative.enc"
        let password = "tent"
        let ok = join(channel, password: password)
        XCTAssertTrue(ok)
        let hasSystem = vm.messages.contains { $0.isSystemMessage }
        XCTAssertTrue(hasSystem)
    }

    // 23) Wrong password does not add tentative key or system message.
    func testWrongPasswordNoTentativeAccess() {
        let channel = "noTent.enc"
        _ = vm.setChannelPassword(channel: channel, password: "right")
        let ok = join(channel, password: "wrong")
        XCTAssertFalse(ok)
        XCTAssertNil(vm.channelKeys[channel])
        let hasSystem = vm.messages.contains { $0.isSystemMessage }
        XCTAssertFalse(hasSystem)
    }

    // 24) Attempting to join a protected channel without providing a password sets prompt flags.
    func testJoinProtectedWithoutPasswordSetsPrompt() {
        let channel = "prompt.enc"
        // Indicate protected by setting an expected key commitment via a known password
        _ = vm.setChannelPassword(channel: channel, password: "x")
        vm.joinChannel(channel: channel) // overload without password
        XCTAssertTrue(vm.showPasswordPrompt)
        XCTAssertEqual(vm.passwordPromptChannel, channel)
    }

    // 25) Correct password with existing encrypted content does not append the tentative system message.
    func testCorrectPasswordWithExistingContentNoTentativeMessage() {
        let channel = "noTentMsg.enc"
        let password = "ok"
        _ = vm.setChannelPassword(channel: channel, password: password)
        let ok = join(channel, password: password)
        XCTAssertTrue(ok)
        let hasTentative = vm.messages.contains { $0.isSystemMessage }
        XCTAssertFalse(hasTentative)
    }

    // 26) Multiple wrong attempts do not persist anything.
    func testMultipleWrongAttemptsDoNotPersist() {
        let channel = "multiWrong.enc"
        _ = vm.setChannelPassword(channel: channel, password: "right")
        for _ in 0..<5 {
            XCTAssertFalse(join(channel, password: "nope"))
        }
        XCTAssertNil(vm.channelKeys[channel])
        XCTAssertNil(vm.channelPasswords[channel])
    }

    // 27) Eventually correct attempt succeeds and sets state.
    func testEventuallyCorrectAttemptSetsState() {
        let channel = "eventual.enc"
        let correct = "right"
        for _ in 0..<3 { _ = join(channel, password: "bad") }
        XCTAssertTrue(join(channel, password: correct))
        XCTAssertEqual(vm.channelPasswords[channel], correct)
        XCTAssertNotNil(vm.channelKeys[channel])
    }
}
