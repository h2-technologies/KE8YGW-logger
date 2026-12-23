import Foundation
import KE8YGWCore

/// Talks to the node embedded in the app, using the Node API's JSON-RPC 2.0
/// messages. All logging, scoring and sync rules live behind this in Rust.
enum NodeClient {
    /// The C interface this app was written against.
    static let supportedABI: UInt32 = 1

    static func version() throws -> NodeVersion {
        try call("node.version")
    }

    static func call<Result: Decodable>(
        _ method: String,
        as type: Result.Type = Result.self
    ) throws -> Result {
        let abi = ke8ygw_abi_version()
        guard abi == supportedABI else {
            throw NodeError.unsupportedABI(abi)
        }
        let request = try JSONEncoder().encode(Request(method: method))
        let response = try JSONDecoder().decode(Response<Result>.self, from: send(request))
        if let error = response.error {
            throw NodeError.refused(code: error.code, message: error.message)
        }
        guard let result = response.result else {
            throw NodeError.emptyReply
        }
        return result
    }

    /// Sends raw bytes and returns the raw reply.
    static func send(_ request: Data) -> Data {
        request.withUnsafeBytes { buffer in
            let reply = ke8ygw_call(
                buffer.bindMemory(to: UInt8.self).baseAddress,
                buffer.count
            )
            defer { ke8ygw_free_string(reply) }
            return Data(bytes: reply, count: strlen(reply))
        }
    }

    private struct Request: Encodable {
        let jsonrpc = "2.0"
        let id = 1
        let method: String
    }

    private struct Response<Result: Decodable>: Decodable {
        let result: Result?
        let error: Failure?
    }

    private struct Failure: Decodable {
        let code: Int
        let message: String
    }
}

struct NodeVersion: Decodable, Equatable {
    let version: String
    let abi: UInt32
}

enum NodeError: LocalizedError, Equatable {
    case unsupportedABI(UInt32)
    case refused(code: Int, message: String)
    case emptyReply

    var errorDescription: String? {
        switch self {
        case .unsupportedABI(let abi):
            return "This app does not match its logging core (interface \(abi))."
        case .refused(_, let message):
            return message
        case .emptyReply:
            return "The logging core sent an empty reply."
        }
    }
}
