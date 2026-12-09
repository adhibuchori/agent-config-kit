// The one error mapper of the APIClient's calls (AGENTS.md Rules 12 and 32): whatever a call of the
// generated client throws reaches the screens as an AppProblem, and a payload failure as the
// problem of its ENVELOPE_* code, the same one a refusal from the server names. The failure's code
// and message go to the app's log first (Rule 26), never to a screen.
import Foundation
import OpenAPIRuntime
import os

extension AppProblem {
    /// The `Payload` log category, under the app's bundle identifier.
    private static let payloadLog = Logger(
        subsystem: payloadLogSubsystem(Bundle.main.bundleIdentifier), category: "Payload")

    /// The log subsystem: the bundle identifier the app's project sets, so this package never writes
    /// one out, or the target's name in a process that has none.
    static func payloadLogSubsystem(_ bundleIdentifier: String?) -> String {
        bundleIdentifier ?? "APIClient"
    }

    /// The problem behind an error a call of the generated client threw. An `AppProblem` stays as it
    /// is. A payload failure, which the client hands over inside a `ClientError`, is logged with its
    /// code and message, both public (a message names an operation, a route pattern or a status),
    /// and becomes the problem of its `ENVELOPE_*` code under this API's base, so `knownCode`
    /// resolves it like a problem the server sent. Anything else, a lost connection say, is the
    /// unknown problem.
    package init(failure: any Error) {
        switch (failure as? ClientError)?.underlyingError ?? failure {
        case let problem as AppProblem:
            self = problem
        case let payload as PayloadError:
            let code = payload.code.rawValue
            Self.payloadLog.error("\(code, privacy: .public): \(payload.message, privacy: .public)")
            self.init(type: Self.typeBase + code, code: code, requestId: payload.requestId)
        default:
            self.init()
        }
    }
}
