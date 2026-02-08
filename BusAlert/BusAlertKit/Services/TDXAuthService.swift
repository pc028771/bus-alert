import Foundation

/// Manages OAuth 2.0 token lifecycle for TDX API access.
public actor TDXAuthService {
    private let clientId: String
    private let clientSecret: String
    private var accessToken: String?
    private var tokenExpiry: Date?

    private static let tokenURL = URL(
        string: "https://tdx.transportdata.tw/auth/realms/TDXConnect/protocol/openid-connect/token"
    )!

    // Buffer before actual expiry to avoid edge-case failures
    private static let expiryBuffer: TimeInterval = 300

    public init(clientId: String, clientSecret: String) {
        self.clientId = clientId
        self.clientSecret = clientSecret
    }

    /// Returns a valid access token, refreshing if necessary.
    public func getValidToken() async throws -> String {
        if let token = accessToken, let expiry = tokenExpiry,
           expiry > Date().addingTimeInterval(Self.expiryBuffer) {
            return token
        }
        return try await refreshToken()
    }

    /// Forces a token refresh.
    @discardableResult
    public func refreshToken() async throws -> String {
        var request = URLRequest(url: Self.tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = "grant_type=client_credentials&client_id=\(clientId)&client_secret=\(clientSecret)"
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw TDXAuthError.tokenRequestFailed
        }

        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        self.accessToken = tokenResponse.accessToken
        self.tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))

        return tokenResponse.accessToken
    }

    /// Clears the stored token.
    public func clearToken() {
        accessToken = nil
        tokenExpiry = nil
    }
}

// MARK: - Supporting Types

public enum TDXAuthError: Error, LocalizedError {
    case tokenRequestFailed
    case missingCredentials

    public var errorDescription: String? {
        switch self {
        case .tokenRequestFailed:
            return "Failed to obtain TDX access token."
        case .missingCredentials:
            return "TDX API credentials are not configured."
        }
    }
}

struct TokenResponse: Decodable {
    let accessToken: String
    let expiresIn: Int
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
    }
}
