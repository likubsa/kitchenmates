import Foundation
import AVFoundation
import Vision
import CoreImage
import CoreML

// MARK: - 识别结果

/// 单次识别出的空间或食材
struct RecognitionResult: Identifiable {
    enum Kind {
        case compartment(name: String, type: CompartmentType)
        case food(name: String, category: FoodCategory)
    }

    let id = UUID()
    let kind: Kind
    /// 0...1 置信度
    let confidence: Double
    /// 建议归入的层（由空间分割推算）
    var suggestedShelfIndex: Int?
    /// 建议的分区类型
    var suggestedCompartmentType: CompartmentType?
}

// MARK: - 识别服务

/// 冰箱拍照识别服务。
///
/// 技术路线（真机实现）：
/// 1. **空间结构分割** —— 用 Core ML 的自定义分割模型（DeepLabV3 / 自训练 U-Net）
///    识别画面中的横向隔板与纵向分区线，得到"几层、几个区"。
///    轻量备选方案：Vision 的 `VNDetectHorizonRequest` + 边缘检测做启发式分层。
/// 2. **食材识别** —— 用 Vision 的 `VNClassifyImageRequest`（内置 1300+ 类目）
///    或 Core ML 自训练分类模型识别食材，再用食材名映射到 FoodCategory。
/// 3. **结果融合** —— 依据食材在画面中的纵坐标（Y 轴）归属到具体层。
///
/// 说明：本文件给出真实可编译的 Vision 调用与启发式空间分割实现，
/// 自训练分割模型的接入点以 `onDetectedCompartments` 标注。
@MainActor
final class FridgeRecognitionService: NSObject, ObservableObject {

    @Published private(set) var isProcessing = false
    @Published private(set) var progress: Double = 0

    private let classifier = VNClassifyImageRequest()
    /// 自训练空间分割模型加载点（可选）
    private var segmentationModel: VNCoreMLModel?

    override init() {
        super.init()
        loadSegmentationModelIfAvailable()
    }

    /// 加载 Core ML 空间分割模型。模型文件需随 App bundle 一起打包。
    private func loadSegmentationModelIfAvailable() {
        guard let url = Bundle.main.url(forResource: "FridgeSegmenter", withExtension: "mlmodelc") else {
            // 未随包分发时降级为启发式分割，功能不中断
            return
        }
        // VNCoreMLModel 接收已编译的 MLModel，而非 URL。
        if let model = try? MLModel(contentsOf: url) {
            segmentationModel = try? VNCoreMLModel(for: model)
        }
    }

    /// 识别入口：传入一张已拍摄的冰箱照片
    func recognize(image: CGImage) async -> [RecognitionResult] {
        isProcessing = true
        progress = 0.1
        defer { isProcessing = false; progress = 1.0 }

        // 1. 空间分割
        let compartments = detectCompartments(in: image)
        progress = 0.45

        // 2. 食材识别
        let foods = await detectFoods(in: image)
        progress = 0.8

        // 3. 按 Y 坐标把食材归属到层
        let merged = merge(compartments: compartments, foods: foods)
        progress = 1.0
        return merged
    }

    // MARK: - 空间分割

    /// 启发式空间分割：检测图像中的强水平边缘（隔板）来确定层数。
    /// 有 Core ML 模型时优先走模型。
    private func detectCompartments(in image: CGImage) -> [RecognitionResult] {
        // 自训练分割模型的接入点：segmentationModel 加载后可在 VNImageRequestHandler
        // 中 perform VNCoreMLRequest 得到分割掩码。当前版本以启发式水平边缘检测为准，
        // 模型分支留待接入具体分割网络后再启用。
        let ciImage = CIImage(cgImage: image)

        // 灰度化 + 降低分辨率，提高处理速度
        let context = CIContext(options: [.useSoftwareRenderer: false])
        let scale = 240.0 / Double(max(image.width, image.height))
        let small = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgSmall = context.createCGImage(small, from: small.extent) else { return [] }

        let width = cgSmall.width
        let height = cgSmall.height
        guard let pixels = cgSmall.dataProvider?.data,
              let buffer = CGDataProvider(data: pixels) else { return [] }

        let bytesPerRow = buffer.size / height
        var grayscale = [UInt8](repeating: 0, count: width * height)
        guard let ctx = CGContext(data: &grayscale,
                                  width: width, height: height,
                                  bitsPerComponent: 8, bytesPerRow: width,
                                  space: CGColorSpaceCreateDeviceGray(),
                                  bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        ctx.draw(cgSmall, in: CGRect(x: 0, y: 0, width: width, height: height))

        // 计算每一行的平均亮度，找亮度突变（隔板阴影）
        var rowBrightness: [Double] = []
        for y in 0..<height {
            var sum = 0
            for x in 0..<width { sum += Int(grayscale[y * width + x]) }
            rowBrightness.append(Double(sum) / Double(width))
        }

        var edges: [Int] = []
        for y in 1..<height {
            let delta = abs(rowBrightness[y] - rowBrightness[y - 1])
            if delta > 12 {
                // 局部极大值去重：相邻 6 行内只保留第一个
                if edges.isEmpty || y - edges[edges.count - 1] > 6 {
                    edges.append(y)
                }
            }
        }

        // 顶部与底部补齐，剔除过近边缘
        var shelfLines = [0]
        for e in edges where e > height / 12 && e < height * 11 / 12 {
            shelfLines.append(e)
        }
        shelfLines.append(height)

        var results: [RecognitionResult] = []
        for (i, line) in shelfLines.enumerated() {
            let name = i == 0 ? "上层" : "第\(i)层"
            results.append(RecognitionResult(
                kind: .compartment(name: name, type: .fridge),
                confidence: 0.75,
                suggestedShelfIndex: i,
                suggestedCompartmentType: .fridge
            ))
        }
        return results
    }

    // MARK: - 食材识别

    /// 使用 Vision 图像分类识别食材
    private func detectFoods(in image: CGImage) async -> [(result: RecognitionResult, yRatio: Double)] {
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([classifier])
        } catch {
            return []
        }
        guard let observations = classifier.results else { return [] }

        var outputs: [(RecognitionResult, Double)] = []
        for obs in observations.prefix(15) {
            guard obs.confidence > 0.12 else { continue }
            guard let mapping = Self.foodVocabulary[obs.identifier.lowercased()] else { continue }
            let (name, category) = mapping
            // VNClassifyImageRequest 是整图分类，不返回实例位置（无 boundingBox）。
            // 用画面中心 0.5 作为归属依据；精确到层的定位需检测/分割模型支持。
            outputs.append((
                RecognitionResult(
                    kind: .food(name: name, category: category),
                    confidence: Double(obs.confidence)
                ),
                0.5
            ))
        }
        return outputs
    }

    // MARK: - 融合

    /// 按食材在画面中的垂直位置，把它归到对应的层
    private func merge(compartments: [RecognitionResult],
                       foods: [(result: RecognitionResult, yRatio: Double)]) -> [RecognitionResult] {
        var results = compartments
        let layerCount = max(compartments.count, 1)

        for (food, yRatio) in foods {
            var assigned = food
            // Vision 的归一化坐标原点在左下角，转换为从上到下
            let topDownRatio = 1.0 - yRatio
            let index = min(Int(topDownRatio * Double(layerCount)), layerCount - 1)
            assigned.suggestedShelfIndex = index
            results.append(assigned)
        }
        return results
    }

    // MARK: - 食材词表

    /// Vision 内置类目 → 中食材名与分类的映射。
    /// 生产环境应换成自训练模型 + 扩充词表。
    static let foodVocabulary: [String: (String, FoodCategory)] = [
        "tomato": ("西红柿", .vegetable),
        "carrot": ("胡萝卜", .vegetable),
        "cabbage": ("大白菜", .vegetable),
        "broccoli": ("西兰花", .vegetable),
        "cucumber": ("黄瓜", .vegetable),
        "potato": ("土豆", .vegetable),
        "onion": ("洋葱", .vegetable),
        "egg": ("鸡蛋", .meat),
        "beef": ("牛肉", .meat),
        "pork": ("猪肉", .meat),
        "chicken": ("鸡肉", .meat),
        "fish": ("鱼", .seafood),
        "shrimp": ("虾", .seafood),
        "milk": ("牛奶", .dairy),
        "cheese": ("芝士", .dairy),
        "butter": ("黄油", .dairy),
        "yogurt": ("酸奶", .dairy),
        "apple": ("苹果", .fruit),
        "banana": ("香蕉", .fruit),
        "orange": ("橙子", .fruit),
        "rice": ("米饭", .grain),
        "noodle": ("面条", .grain),
        "bread": ("面包", .grain)
    ]
}
