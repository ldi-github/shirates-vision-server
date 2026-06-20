//

import Foundation
import Vision
import AppKit

@available(macOS 15.0, *)
struct ScreenClassifier {
    let input: String
    let mlmodel: String

    init(input: String, mlmodel: String?) throws {
        if mlmodel == nil {
            throw ExecutionError("mlmodel is not specified")
        }
        self.input = input
        self.mlmodel = mlmodel!
    }

    func classifyScreen() async throws -> Result {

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
        for o in observations {
            let e = Candidate(identifier: o.identifier, confidence: o.confidence)
            result.candidates.append(e)
        }
        return result
    }
    
    class Result: Codable {
        
        var candidates: [Candidate] = []
    }
    
    class Candidate: Codable {
        
        let identifier: String
        let confidence: VNConfidence
        
        init(identifier: String, confidence: VNConfidence) {
            self.identifier = identifier
            self.confidence = confidence
        }
    }
}
