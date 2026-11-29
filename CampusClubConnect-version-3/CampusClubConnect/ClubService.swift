import Foundation

struct ClubDTO: Codable {
    let name: String
    let category: String
    let iconName: String
}

enum ClubServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unsuccessfulStatus(Int)
    case missingData

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The club service URL is invalid."
        case .invalidResponse:
            return "The club service returned an invalid response."
        case .unsuccessfulStatus(let statusCode):
            return "The club service returned HTTP status \(statusCode)."
        case .missingData:
            return "The club service returned no data."
        }
    }
}

final class ClubService {
    static let clubsJSONURL =
        "https://superjsonblob.com/api/jsonBlob/ada7845a-ebb0-494c-bce3-b7f114cd278b"

    func fetchClubs(completion: @escaping (Result<[ClubDTO], Error>) -> Void) {
        guard let url = URL(string: Self.clubsJSONURL) else {
            completion(.failure(ClubServiceError.invalidURL))
            return
        }

        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error {
                print("Club request failed: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(ClubServiceError.invalidResponse))
                return
            }
            guard (200...299).contains(httpResponse.statusCode) else {
                completion(.failure(ClubServiceError.unsuccessfulStatus(httpResponse.statusCode)))
                return
            }
            guard let data else {
                completion(.failure(ClubServiceError.missingData))
                return
            }

            do {
                let clubs = try JSONDecoder().decode([ClubDTO].self, from: data)
                completion(.success(clubs))
            } catch {
                print("Club JSON decoding failed: \(error.localizedDescription)")
                completion(.failure(error))
            }
        }
        task.resume()
    }
}
