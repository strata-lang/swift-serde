public protocol CodableWrapper {
    associatedtype WrappedCodable
    func unwrap() -> WrappedCodable
    static func wrap(_ wrappedCodable: WrappedCodable) -> Self
}

extension CodableWrapper {
    static func wrap(_ wrappedCodable: WrappedCodable?) -> Self? {
        guard let wrappedCodable = wrappedCodable else {
            return nil
        }
        return .wrap(wrappedCodable)
    }
}

extension Optional: CodableWrapper where Wrapped: CodableWrapper {
    public typealias WrappedCodable = Wrapped.WrappedCodable?
    
    public func unwrap() -> WrappedCodable {
        return self?.unwrap()
    }
    
    public static func wrap(_ wrappedCodable: WrappedCodable) -> Self {
        return wrappedCodable.map(Wrapped.wrap)
    }
}

extension Array: CodableWrapper where Element: CodableWrapper {
    public typealias WrappedCodable = [Element.WrappedCodable]
    
    public func unwrap() -> [Element.WrappedCodable] {
        return map { $0.unwrap() }
    }
    
    public static func wrap(_ wrappedCodable: WrappedCodable) -> Self {
        .init(wrappedCodable.map(Element.wrap))
    }
}

extension Set: CodableWrapper where Element: CodableWrapper, Element.WrappedCodable: Hashable {
    public typealias WrappedCodable = Set<Element.WrappedCodable>
    
    public func unwrap() -> WrappedCodable {
        .init(map { $0.unwrap() })
    }
    
    public static func wrap(_ wrappedCodable: Set<Element.WrappedCodable>) -> Set<Element> {
        .init(wrappedCodable.map(Element.wrap))
    }
}

extension Dictionary: CodableWrapper where Value: CodableWrapper {
    public typealias WrappedCodable = [Key: Value.WrappedCodable]
    
    public func unwrap() -> WrappedCodable {
        mapValues { $0.unwrap() }
    }
    
    public static func wrap(_ wrappedCodable: WrappedCodable) -> Self {
        wrappedCodable.mapValues(Value.wrap)
    }
}
