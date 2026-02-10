import CryptoKit
import DeviceCheck
import Foundation
import UIKit

/// Service for Apple App Attest device authentication.
///
/// Manages the full attestation lifecycle:
/// 1. Key generation via DCAppAttestService
/// 2. Challenge fetch + attestKey registration with backend
/// 3. Per-request assertion generation for API authentication
public actor AppAttestService {
    private let attestService: DCAppAttestService
    private let baseURL: URL
    private let session: URLSession

    private var keyId: String?
    private var isRegistered: Bool = false

    /// Device identifier used as the device_id for backend operations.
    public nonisolated var deviceId: String {
        UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
    }

    public var supported: Bool {
        attestService.isSupported
    }

    public init(
        baseURL: URL = BackendConfig.baseURL,
        session: URLSession = .shared,
        attestService: DCAppAttestService = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
        self.attestService = attestService
    }

    // MARK: - Registration Flow

    /// Generate a new attestation key and register it with the backend.
    /// Call this once on first launch or when re-registration is needed.
    public func registerIfNeeded() async throws {
        guard supported else { return }
        guard !isRegistered else { return }

        // Step 1: Generate key
        let keyId = try await attestService.generateKey()
        self.keyId = keyId

        // Step 2: Fetch challenge from backend
        let challenge = try await fetchChallenge()

        // Step 3: Attest the key with the challenge
        let clientDataHash = Data(SHA256.hash(data: Data(challenge.utf8)))
        let attestation = try await attestService.attestKey(keyId, clientDataHash: clientDataHash)

        // Step 4: Register with backend
        try await registerDevice(attestation: attestation, challenge: challenge)
        isRegistered = true

        // Persist key ID
        UserDefaults.standard.set(keyId, forKey: "app_attest_key_id")
    }

    /// Generate an assertion for signing an API request.
    /// Returns nil if App Attest is not supported or not registered.
    public func generateAssertionHeaders(for request: URLRequest) async throws -> [String: String]? {
        guard supported else { return nil }

        // Load persisted key ID if needed
        if keyId == nil {
            keyId = UserDefaults.standard.string(forKey: "app_attest_key_id")
        }
        guard let keyId else { return nil }

        let challenge = try await fetchChallenge()
        let clientDataHash = Data(SHA256.hash(data: Data(challenge.utf8)))
        let assertion = try await attestService.generateAssertion(keyId, clientDataHash: clientDataHash)

        return [
            "X-Device-ID": deviceId,
            "X-Attest-Assertion": assertion.base64EncodedString(),
            "X-Attest-Challenge": challenge,
        ]
    }

    /// Reset registration state (e.g. after a 401 ATTEST_REQUIRED response).
    public func resetRegistration() {
        isRegistered = false
        keyId = nil
        UserDefaults.standard.removeObject(forKey: "app_attest_key_id")
    }

    // MARK: - Backend Communication

    private func fetchChallenge() async throws -> String {
        let url = baseURL.appendingPathComponent("attest/challenge")
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "device_id", value: deviceId)]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw AppAttestError.challengeFetchFailed
        }

        struct ChallengeResponse: Decodable {
            let challenge: String
        }

        let decoded = try JSONDecoder().decode(ChallengeResponse.self, from: data)
        return decoded.challenge
    }

    private func registerDevice(attestation: Data, challenge: String) async throws {
        let url = baseURL.appendingPathComponent("attest/register")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "device_id": deviceId,
            "attestation_object": attestation.base64EncodedString(),
            "challenge": challenge,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw AppAttestError.registrationFailed
        }
    }
}

/// Errors specific to App Attest operations.
public enum AppAttestError: Error, LocalizedError {
    case notSupported
    case challengeFetchFailed
    case registrationFailed
    case assertionFailed

    public var errorDescription: String? {
        switch self {
        case .notSupported: return "此裝置不支援 App Attest"
        case .challengeFetchFailed: return "無法取得認證挑戰"
        case .registrationFailed: return "裝置註冊失敗"
        case .assertionFailed: return "請求簽署失敗"
        }
    }
}
