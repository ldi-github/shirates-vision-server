//

import Foundation
import Vision
import AppKit

@available(macOS 15.0, *)
struct ImageClassifier {
    let input: String
    let mlmodel: String
    let shardID: Int

    init(input: String, mlmodel: String?, shardID: Int = 0) throws {
        if mlmodel == nil {
            throw ExecutionError("mlmodel is not specified")
        }
        self.input = input
        self.mlmodel = mlmodel!
        self.shardID = shardID
    }

    func classifyImage() async throws -> Result {

        if(!FileManager.default.fileExists(atPath: input)){
            throw ExecutionError("File not found. (\(input))")
        }
        if(!FileManager.default.fileExists(atPath: mlmodel)){
            throw ExecutionError("File not found. (\(mlmodel))")
        }

        let compiledUrl = try await MLModel.compileModel(at: URL(fileURLWithPath: mlmodel))
        let mlModel = try MLModel(contentsOf: compiledUrl)
        let modelContainer = try CoreMLModelContainer(model: mlModel)
        let request = CoreMLRequest(model: modelContainer)

        let imageUrl = URL(fileURLWithPath: input)
        let ciImage = CIImage(contentsOf: imageUrl)!
        let cgImage = ciImage.toCGImage()!

        guard let observations = try await request.perform(on: cgImage) as? [ClassificationObservation] else {
            throw ExecutionError("ClassificationObservation not found.")
        }

        let result = Result()
        result.shardID = shardID
        for o in observations {
            let e = Candidate(identifier: o.identifier, confidence: o.confidence, shardID: shardID)
            result.candidates.append(e)
        }
        return result
    }
    
    class Result: Codable {
        
        var shardID: Int = 0
        var candidates: [Candidate] = []
    }
    
    class Candidate: Codable {
        
        let identifier: String
        let confidence: VNConfidence
        let shardID: Int
        
        init(identifier: String, confidence: VNConfidence, shardID: Int = 0) {
            self.identifier = identifier
            self.confidence = confidence
            self.shardID = shardID
        }
    }
}
