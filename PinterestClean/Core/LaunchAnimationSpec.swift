import Foundation

struct LaunchTimingCurve: Equatable {
    let x1: Float
    let y1: Float
    let x2: Float
    let y2: Float
}

struct LaunchAnimationSpec {
    let frameRate: Double
    let frameCount: Double
    let canvasWidth: Double
    let canvasHeight: Double
    let markWidth: Double
    let markHeight: Double
    let scaleValues: [Double]
    let scaleKeyTimes: [Double]
    let timingCurves: [LaunchTimingCurve]

    var duration: TimeInterval { frameCount / frameRate }

    init(data: Data) throws {
        enum Invalid: Error { case format }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let frameRate = root["fr"] as? Double,
              let firstFrame = root["ip"] as? Double,
              let lastFrame = root["op"] as? Double,
              let width = root["w"] as? Double,
              let height = root["h"] as? Double,
              frameRate > 0, lastFrame > firstFrame,
              let layers = root["layers"] as? [[String: Any]],
              let layer = layers.first,
              let markWidth = layer["w"] as? Double,
              let markHeight = layer["h"] as? Double,
              let transforms = layer["ks"] as? [String: Any],
              let scale = transforms["s"] as? [String: Any],
              scale["a"] as? Int == 1,
              let frames = scale["k"] as? [[String: Any]], frames.count >= 2 else { throw Invalid.format }
        let frameCount = lastFrame - firstFrame
        var values: [Double] = []
        var times: [Double] = []
        var curves: [LaunchTimingCurve] = []
        for (index, frame) in frames.enumerated() {
            guard let time = frame["t"] as? Double,
                  let components = frame["s"] as? [Double], let value = components.first else { throw Invalid.format }
            values.append(value / 100)
            times.append((time - firstFrame) / frameCount)
            if index + 1 < frames.count {
                let next = frames[index + 1]
                let outgoing = frame["o"] as? [String: Any]
                let incoming = next["i"] as? [String: Any]
                func first(_ dictionary: [String: Any]?, _ key: String, fallback: Float) -> Float {
                    ((dictionary?[key] as? [Double])?.first).map(Float.init) ?? fallback
                }
                curves.append(LaunchTimingCurve(
                    x1: first(outgoing, "x", fallback: 0), y1: first(outgoing, "y", fallback: 0),
                    x2: first(incoming, "x", fallback: 1), y2: first(incoming, "y", fallback: 1)
                ))
            }
        }
        self.frameRate = frameRate
        self.frameCount = frameCount
        canvasWidth = width
        canvasHeight = height
        self.markWidth = markWidth
        self.markHeight = markHeight
        scaleValues = values
        scaleKeyTimes = times
        timingCurves = curves
    }
}
