import Foundation

/// Persistent role independent of editable presentation. Unknown raw values round-trip unchanged.
public struct NodeRole: RawRepresentable, Codable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }

    public static let custom = NodeRole(rawValue: "custom")
    public static let forceRecognizer = NodeRole(rawValue: "forceRecognizer")
    public static let tapTimeout = NodeRole(rawValue: "tapTimeout")
    public static let tapDrift = NodeRole(rawValue: "tapDrift")
    public static let tapGapWithin = NodeRole(rawValue: "tapGapWithin")
    public static let tapGapTimeout = NodeRole(rawValue: "tapGapTimeout")
    public static let tapHold = NodeRole(rawValue: "tapHold")
    public static let forcePressure = NodeRole(rawValue: "forcePressure")
    public static let forceReleasePressure = NodeRole(rawValue: "forceReleasePressure")
    public static let forceHold = NodeRole(rawValue: "forceHold")
    public static let forceLeaveDelay = NodeRole(rawValue: "forceLeaveDelay")
    public static let hapticEnter = NodeRole(rawValue: "hapticEnter")
    public static let hapticTick = NodeRole(rawValue: "hapticTick")
    public static let hapticBoundary = NodeRole(rawValue: "hapticBoundary")
    public static let hapticExit = NodeRole(rawValue: "hapticExit")
    public static let signalTransform = NodeRole(rawValue: "signalTransform")
    public static let signalQuantize = NodeRole(rawValue: "signalQuantize")
    public static let regionBinding = NodeRole(rawValue: "regionBinding")
    public static let eventBinding = NodeRole(rawValue: "eventBinding")
    public static let tapRecognizer = NodeRole(rawValue: "tapRecognizer")

    private static let labels: [NodeRole: (NodeType, String, String)] = [
        .forceRecognizer: (.module, "Force按压识别", "Force Press Recognition"),
        .tapTimeout: (.compare, "按下超时?", "Tap Timed Out?"),
        .tapDrift: (.compare, "漂移过大?", "Drift Too Large?"),
        .tapGapWithin: (.compare, "间隔内?", "Within Tap Gap?"),
        .tapGapTimeout: (.compare, "间隔超时?", "Tap Gap Timed Out?"),
        .tapHold: (.compare, "保持够久?", "Held Long Enough?"),
        .forcePressure: (.compare, "压力足够?", "Enough Pressure?"),
        .forceReleasePressure: (.compare, "压力不足?", "Pressure Too Low?"),
        .forceHold: (.compare, "按够久?", "Pressed Long Enough?"),
        .forceLeaveDelay: (.compare, "离开够久?", "Away Long Enough?"),
        .hapticEnter: (.haptic, "进入震动", "Enter Haptic"),
        .hapticTick: (.haptic, "刻度震动", "Tick Haptic"),
        .hapticBoundary: (.haptic, "边界震动", "Boundary Haptic"),
        .hapticExit: (.haptic, "退出震动", "Exit Haptic"),
        .signalTransform: (.transform, "变换", "Transform"),
        .signalQuantize: (.quantize, "量化", "Quantize"),
        .regionBinding: (.region, "触发区域", "Trigger Region"),
        .eventBinding: (.event, "绑定事件", "Bound Event"),
        .tapRecognizer: (.module, "识别状态机", "Tap Recognition"),
    ]

    /// Only used when decoding pre-role records or creating explicitly generated defaults.
    public static func legacy(type: NodeType, title: String?) -> NodeRole {
        guard let title else { return .custom }
        return labels.first { $0.value.0 == type && ($0.value.1 == title || $0.value.2 == title) }?.key ?? .custom
    }

    public func localizedLabel(_ stored: String, type: NodeType) -> String {
        guard let label = NodeRole.labels[self], label.0 == type,
              stored == label.1 || stored == label.2 else { return stored }
        return L10n.tr(label.1, label.2)
    }
    public func supports(_ type: NodeType) -> Bool { NodeRole.labels[self]?.0 == type }
}

/// Persistent role independent of editable presentation. Unknown raw values round-trip unchanged.
public struct GestureRole: RawRepresentable, Codable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }

    public static let custom = GestureRole(rawValue: "custom")
    public static let leftTap = GestureRole(rawValue: "leftTap")
    public static let rightTap = GestureRole(rawValue: "rightTap")
    public static let topSeek = GestureRole(rawValue: "topSeek")
    public static let bottomSeek = GestureRole(rawValue: "bottomSeek")
    public static let leftForce = GestureRole(rawValue: "leftForce")
    public static let rightForce = GestureRole(rawValue: "rightForce")

    private static let labels: [GestureRole: (String, String)] = [
        .leftTap: ("左侧", "Left Edge"),
        .rightTap: ("右侧", "Right Edge"),
        .topSeek: ("上边缘", "Top Edge"),
        .bottomSeek: ("下边缘", "Bottom Edge"),
        .leftForce: ("左侧Force", "Left Force"),
        .rightForce: ("右侧Force", "Right Force"),
    ]

    /// Only used when decoding pre-role records or creating explicitly generated defaults.
    public static func legacy(name: String) -> GestureRole {
        
        return labels.first { $0.value.0 == name || $0.value.1 == name }?.key ?? .custom
    }

    public func localizedLabel(_ stored: String) -> String {
        guard let label = GestureRole.labels[self],
              stored == label.0 || stored == label.1 else { return stored }
        return L10n.tr(label.0, label.1)
    }
}

/// Persistent role independent of editable presentation. Unknown raw values round-trip unchanged.
public struct RegionRole: RawRepresentable, Codable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }

    public static let custom = RegionRole(rawValue: "custom")
    public static let left = RegionRole(rawValue: "left")
    public static let right = RegionRole(rawValue: "right")
    public static let top = RegionRole(rawValue: "top")
    public static let bottom = RegionRole(rawValue: "bottom")

    private static let labels: [RegionRole: (String, String)] = [
        .left: ("左边缘", "Left Edge"),
        .right: ("右边缘", "Right Edge"),
        .top: ("上边缘", "Top Edge"),
        .bottom: ("下边缘", "Bottom Edge"),
    ]

    /// Only used when decoding pre-role records or creating explicitly generated defaults.
    public static func legacy(name: String) -> RegionRole {
        
        return labels.first { $0.value.0 == name || $0.value.1 == name }?.key ?? .custom
    }

    public func localizedLabel(_ stored: String) -> String {
        guard let label = RegionRole.labels[self],
              stored == label.0 || stored == label.1 else { return stored }
        return L10n.tr(label.0, label.1)
    }
}
